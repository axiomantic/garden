-- plugin/mcp/monitor.lua
-- Single atomic snapshot query over Rhizo agents and Vine strands in Redis.
-- ARGV[1]: Redis key prefix (default "rhizo:")

local prefix = ARGV[1]
if not prefix or prefix == "" then
  prefix = "rhizo:"
end

local mock_offset = tonumber(redis.call("GET", prefix .. "mock_time_offset") or 0) or 0
local time_res = redis.call("TIME")
local now = (tonumber(time_res[1]) or 0) + mock_offset

local function hash_to_map(raw)
  local map = {}
  for i = 1, #raw, 2 do
    map[raw[i]] = raw[i + 1]
  end
  return map
end

local function split_tags(raw)
  local tags = {}
  if not raw or raw == "" then
    return tags
  end
  for part in string.gmatch(raw, "([^,]+)") do
    local trimmed = string.match(part, "^%s*(.-)%s*$")
    if trimmed ~= "" then
      table.insert(tags, trimmed)
    end
  end
  return tags
end

local function encode_str_array(arr)
  if #arr == 0 then
    return "[]"
  end
  return cjson.encode(arr)
end

local function encode_json_object_array(items)
  if #items == 0 then
    return "[]"
  end
  return "[" .. table.concat(items, ",") .. "]"
end

local function read_set_members(key)
  local t = redis.call("TYPE", key)
  if t and t.ok == "set" then
    return redis.call("SMEMBERS", key)
  end
  return {}
end

local function scan_keys_bounded(pattern, max_iters, max_keys)
  local keys = {}
  local seen = {}
  local cursor = "0"
  local iters = 0
  repeat
    iters = iters + 1
    local res = redis.call("SCAN", cursor, "MATCH", pattern, "COUNT", 500)
    cursor = res[1]
    local batch = res[2]
    if batch then
      for _, k in ipairs(batch) do
        if not seen[k] then
          seen[k] = true
          table.insert(keys, k)
          if #keys >= max_keys then
            return keys
          end
        end
      end
    end
  until cursor == "0" or iters >= max_iters
  return keys
end

local function strip_hash_braces(s)
  if string.sub(s, 1, 1) == "{" and string.sub(s, -1) == "}" and #s >= 3 then
    return string.sub(s, 2, -2)
  end
  return s
end

local function extract_dlq_preview(raw)
  local task_id = ""
  local preview = raw
  local ok, decoded = pcall(cjson.decode, raw)
  if ok and type(decoded) == "table" then
    local tid = decoded["id"] or decoded["task_id"]
    if tid ~= nil and tid ~= cjson.null then
      task_id = tostring(tid)
    end
    local subj = decoded["subject"]
    local title = decoded["title"]
    local body = decoded["body"]
    local payload = decoded["payload"]
    local task_val = decoded["task"]
    if type(subj) == "string" and subj ~= "" and type(body) == "string" and body ~= "" then
      preview = subj .. " — " .. body
    elseif type(subj) == "string" and subj ~= "" then
      preview = subj
    elseif type(title) == "string" and title ~= "" then
      preview = title
    elseif type(body) == "string" and body ~= "" then
      preview = body
    elseif type(payload) == "string" and payload ~= "" then
      preview = payload
    elseif type(task_val) == "string" and task_val ~= "" then
      preview = task_val
    end
  end
  if #preview > 160 then
    preview = string.sub(preview, 1, 157) .. "..."
  end
  return task_id, preview
end

local seen_agents = {}
local agent_names = {}
for _, key in ipairs({ prefix .. "active_agents", prefix .. "agents" }) do
  local members = read_set_members(key)
  for _, name in ipairs(members) do
    if name and name ~= "" and not seen_agents[name] then
      seen_agents[name] = true
      table.insert(agent_names, name)
    end
  end
end
table.sort(agent_names)

local active_workers = {}
local agent_jsons = {}
for _, name in ipairs(agent_names) do
  local raw = redis.call("HGETALL", prefix .. "agent:" .. name)
  if #raw > 0 then
    local h = hash_to_map(raw)
    local last_seen = tonumber(h["last_seen"]) or 0
    local hb_ttl = tonumber(h["heartbeat_ttl"]) or 150
    local elapsed = (last_seen > 0) and math.max(0, now - last_seen) or 0
    local updated_at = tonumber(h["updated_at"]) or last_seen

    local cur_task = h["current_task"] or ""
    if cur_task == "" then
      local at = redis.call("GET", prefix .. "agent_task:" .. name)
      if at and at ~= false and at ~= "" then
        cur_task = at
      end
    end

    local state_raw = h["state"]
    if not state_raw or state_raw == "" then
      state_raw = "idle"
    end
    local state_low = string.lower(state_raw)
    if cur_task ~= "" and (state_low == "idle" or state_low == "busy") then
      state_raw = "busy (" .. cur_task .. ")"
    end
    local activity = h["activity"] or ""

    local listener_raw = redis.call("GET", prefix .. "listener:" .. name)
    local is_listening = (listener_raw and listener_raw ~= false and listener_raw ~= "")
    local listener = is_listening and "LISTENING" or "NO_LISTENER"

    local hb_exists = redis.call("EXISTS", prefix .. "heartbeat:" .. name)
    local alive = false
    if is_listening then
      alive = true
    elseif hb_exists == 1 and (last_seen == 0 or elapsed <= hb_ttl) then
      alive = true
    elseif hb_exists == 0 and last_seen > 0 and elapsed <= hb_ttl then
      alive = true
    end

    if cur_task ~= "" then
      local t_meta = redis.call(
        "HMGET",
        prefix .. "task:" .. string.lower(cur_task),
        "state",
        "lease_until",
        "delivery_until",
        "progress"
      )
      local t_state = t_meta[1]
      local t_lease = tonumber(t_meta[2]) or 0
      local t_delivery = tonumber(t_meta[3]) or 0
      local t_progress = t_meta[4] or ""
      if ((t_state == "IN_PROGRESS" or t_state == "CLAIMED") and now < t_lease)
        or (t_state == "DELIVERED" and (now < t_delivery or now < t_lease)) then
        alive = true
        state_raw = "busy (" .. cur_task .. ")"
        if activity == "" and t_progress ~= "" then
          activity = t_progress
        end
      end
    end

    local tags_list = split_tags(h["tags"] or "")
    local caps_list = split_tags(h["capabilities"] or "")
    local tags_json = encode_str_array(tags_list)
    local caps_json = encode_str_array(caps_list)
    local worker_os = h["os"] or ""
    local worker_arch = h["arch"] or ""
    local worker_repo_id = h["repo_id"] or ""
    local worker_host = h["host"] or ""
    local worker_mid = h["machine_id"] or ""
    if alive then
      local tag_set = {}
      for _, t in ipairs(tags_list) do tag_set[string.lower(t)] = true end
      local cap_set = {}
      for _, c in ipairs(caps_list) do cap_set[string.lower(c)] = true end
      table.insert(active_workers, {
        agent = string.lower(name),
        host = string.lower(worker_host),
        machine_id = string.lower(worker_mid),
        os = string.lower(worker_os),
        arch = string.lower(worker_arch),
        repo_id = string.lower(worker_repo_id),
        tags = tag_set,
        capabilities = cap_set
      })
    end
    local obj_json = string.format(
      '{"agent":%s,"project":%s,"role":%s,"state":%s,"status":%s,"listener":%s,"harness":%s,"tags":%s,"capabilities":%s,"activity":%s,"session_id":%s,"agy_conversation_id":%s,"host":%s,"machine_id":%s,"os":%s,"arch":%s,"repo_id":%s,"cwd":%s,"last_seen":%d,"updated_at":%d,"elapsed_seconds":%d}',
      cjson.encode(name),
      cjson.encode(h["project"] or ""),
      cjson.encode(h["role"] or ""),
      cjson.encode(string.upper(state_raw)),
      cjson.encode(alive and "ACTIVE" or "STALE"),
      cjson.encode(listener),
      cjson.encode(h["harness"] or ""),
      tags_json,
      caps_json,
      cjson.encode(activity),
      cjson.encode(h["session_id"] or ""),
      cjson.encode(h["agy_conversation_id"] or ""),
      cjson.encode(worker_host),
      cjson.encode(worker_mid),
      cjson.encode(worker_os),
      cjson.encode(worker_arch),
      cjson.encode(worker_repo_id),
      cjson.encode(h["cwd"] or ""),
      last_seen,
      updated_at,
      elapsed
    )
    table.insert(agent_jsons, obj_json)
  end
end

local strand_prefixes = { prefix }
if prefix == "rhizo:" or prefix == "vine:" then
  strand_prefixes = { "vine:", "rhizo:" }
end

local seen_strands = {}
local strand_entries = {}
for _, spfx in ipairs(strand_prefixes) do
  local ids = read_set_members(spfx .. "strands")
  for _, sid in ipairs(ids) do
    if sid and sid ~= "" and not seen_strands[sid] then
      local raw = redis.call("HGETALL", spfx .. "strand:" .. sid)
      if #raw > 0 then
        seen_strands[sid] = true
        table.insert(strand_entries, { sid = sid, raw = raw })
      end
    end
  end
end
table.sort(strand_entries, function(a, b) return a.sid < b.sid end)

local strand_jsons = {}
for _, entry in ipairs(strand_entries) do
  local sid = entry.sid
  local h = hash_to_map(entry.raw)
    local created_at = tonumber(h["created_at"]) or 0
    local updated_at = tonumber(h["updated_at"]) or math.max(
      created_at,
      tonumber(h["submitted_at"]) or 0,
      tonumber(h["ratified_at"]) or 0,
      tonumber(h["rejected_at"]) or 0,
      tonumber(h["woven_at"]) or 0,
      tonumber(h["verified_at"]) or 0,
      tonumber(h["synced_at"]) or 0
    )
    local id_val = h["id"]
    if not id_val or id_val == "" then
      id_val = sid
    end
    local task_id_val = h["task_id"]
    if not task_id_val or task_id_val == "" then
      task_id_val = id_val
    end
    local state_val = h["state"]
    if not state_val or state_val == "" then
      state_val = h["lifecycle_state"] or "UNKNOWN"
    end
    local author_val = h["author"]
    if not author_val or author_val == "" then
      author_val = h["worker"] or ""
    end
    local parent_val = h["parent_branch"]
    if not parent_val or parent_val == "" then
      parent_val = h["base_branch"] or ""
    end
    local rej_reason = h["last_rejection_reason"]
    if not rej_reason or rej_reason == "" then
      rej_reason = h["rejection_reason"] or ""
    end

    local seen_reps = {}
    local redis_reports = {}
    local report_prefixes = strand_prefixes
    local lower_sid = string.lower(sid)
    for _, rpfx in ipairs(report_prefixes) do
      local rmembers = read_set_members(rpfx .. "strand_reports:" .. sid)
      for _, rname in ipairs(rmembers) do
        if rname and rname ~= "" and not seen_reps[rname] then
          seen_reps[rname] = true
          table.insert(redis_reports, rname)
        end
      end
      if lower_sid ~= sid then
        local rmembers_low = read_set_members(rpfx .. "strand_reports:" .. lower_sid)
        for _, rname in ipairs(rmembers_low) do
          if rname and rname ~= "" and not seen_reps[rname] then
            seen_reps[rname] = true
            table.insert(redis_reports, rname)
          end
        end
      end
    end
    table.sort(redis_reports)

    local obj_json = cjson.encode({
      id = id_val,
      task_id = task_id_val,
      project = h["project"] or "",
      state = string.upper(state_val),
      branch = h["branch"] or "",
      parent_branch = parent_val,
      author = author_val,
      auditor = h["auditor"] or "",
      seed_id = h["seed_id"] or "",
      last_rejected_commit = h["last_rejected_commit"] or "",
      last_rejection_reason = rej_reason,
      strand_path = h["strand_path"] or "",
      canonical_repo = h["canonical_repo"] or "",
      host = h["host"] or "",
      machine_id = h["machine_id"] or "",
      repo_id = h["repo_id"] or "",
      head_commit = h["head_commit"] or "",
      merge_tree_sha = h["merge_tree_sha"] or "",
      remote_name = h["remote_name"] or "",
      remote_ref = h["remote_ref"] or "",
      remote_round_ref = h["remote_round_ref"] or "",
      submit_round = tonumber(h["submit_round"]) or 0,
      audit_round = tonumber(h["audit_round"]) or 0,
      updated_at = updated_at,
      created_at = created_at
    })
    obj_json = string.sub(obj_json, 1, -2) .. ',"redis_reports":' .. encode_str_array(redis_reports) .. '}'
    table.insert(strand_jsons, obj_json)
end

local seen_queues = {}
local queue_names = {}
local function register_queue(raw_name)
  if not raw_name or raw_name == "" then return end
  local qname = string.lower(strip_hash_braces(raw_name))
  if qname ~= "" and not seen_queues[qname] then
    seen_queues[qname] = true
    table.insert(queue_names, qname)
  end
end

local function worker_matches_req(worker, req)
  if type(req) ~= "table" then
    return true
  end
  for _, field in ipairs({ "host", "machine_id", "os", "arch", "repo_id" }) do
    local want = req[field]
    if type(want) == "string" and want ~= "" then
      if worker[field] ~= string.lower(want) then
        return false
      end
    end
  end
  local req_caps = req["capabilities"] or req["capability"]
  if type(req_caps) == "string" and req_caps ~= "" then
    for _, c in ipairs(split_tags(req_caps)) do
      if not worker.capabilities[string.lower(c)] then
        return false
      end
    end
  elseif type(req_caps) == "table" then
    for _, c in ipairs(req_caps) do
      if type(c) == "string" and c ~= "" and not worker.capabilities[string.lower(c)] then
        return false
      end
    end
  end
  local req_tags = req["tags"]
  if type(req_tags) == "string" and req_tags ~= "" then
    for _, t in ipairs(split_tags(req_tags)) do
      if not worker.tags[string.lower(t)] then
        return false
      end
    end
  elseif type(req_tags) == "table" then
    for _, t in ipairs(req_tags) do
      if type(t) == "string" and t ~= "" and not worker.tags[string.lower(t)] then
        return false
      end
    end
  end
  return true
end

local function item_matches_any_worker(raw_item, workers)
  local ok, decoded = pcall(cjson.decode, raw_item)
  if not ok or type(decoded) ~= "table" then
    return #workers > 0
  end
  local req = decoded["requires"]
  if type(req) == "string" and req ~= "" then
    local req_ok, req_decoded = pcall(cjson.decode, req)
    if req_ok and type(req_decoded) == "table" then
      req = req_decoded
    else
      local parsed = {}
      for part in string.gmatch(req, "([^,]+)") do
        local k, v = string.match(part, "^%s*([^=]+)%s*=%s*(.-)%s*$")
        if k and v then
          k = string.lower(k)
          if k == "cap" or k == "capability" then k = "capabilities" end
          if k == "capabilities" or k == "tags" then
            parsed[k] = parsed[k] or {}
            table.insert(parsed[k], v)
          else
            parsed[k] = v
          end
        end
      end
      req = parsed
    end
  end
  if type(req) ~= "table" then
    return #workers > 0
  end
  for _, w in ipairs(workers) do
    if worker_matches_req(w, req) then
      return true
    end
  end
  return false
end

local q_prefix = prefix .. "queue:"
for _, key in ipairs(scan_keys_bounded(q_prefix .. "*", 50, 500)) do
  local rest = string.sub(key, #q_prefix + 1)
  if string.sub(rest, 1, 4) == "dlq:" then
    rest = string.sub(rest, 5)
  end
  if string.sub(rest, -9) == ":affinity" then
    rest = string.sub(rest, 1, -10)
  end
  register_queue(rest)
end

local l_prefix = prefix .. "leases:"
for _, key in ipairs(scan_keys_bounded(l_prefix .. "*", 50, 500)) do
  register_queue(string.sub(key, #l_prefix + 1))
end

table.sort(queue_names)

local queue_jsons = {}
for _, qname in ipairs(queue_names) do
  local queue_key = prefix .. "queue:{" .. qname .. "}"
  local aff_key = prefix .. "queue:{" .. qname .. "}:affinity"
  local leases_key = prefix .. "leases:{" .. qname .. "}"
  local dlq_key = prefix .. "queue:dlq:{" .. qname .. "}"

  local pending = 0
  local qt = redis.call("TYPE", queue_key)
  if qt and qt.ok == "list" then
    pending = tonumber(redis.call("LLEN", queue_key)) or 0
  end

  local affinity_pending = 0
  local unmatched_affinity = 0
  local at = redis.call("TYPE", aff_key)
  if at and at.ok == "list" then
    affinity_pending = tonumber(redis.call("LLEN", aff_key)) or 0
    if affinity_pending > 0 then
      local aff_items = redis.call("LRANGE", aff_key, 0, 99)
      for _, raw_aff in ipairs(aff_items) do
        if not item_matches_any_worker(raw_aff, active_workers) then
          unmatched_affinity = unmatched_affinity + 1
        end
      end
    end
  end

  local inflight = 0
  local lt = redis.call("TYPE", leases_key)
  if lt and lt.ok == "zset" then
    inflight = tonumber(redis.call("ZCARD", leases_key)) or 0
  end

  local dlq = 0
  local dlq_item_jsons = {}
  local dt = redis.call("TYPE", dlq_key)
  if dt and dt.ok == "list" then
    dlq = tonumber(redis.call("LLEN", dlq_key)) or 0
    if dlq > 0 then
      local raw_items = redis.call("LRANGE", dlq_key, 0, 99)
      for _, raw in ipairs(raw_items) do
        local task_id, preview = extract_dlq_preview(raw)
        table.insert(dlq_item_jsons, cjson.encode({
          task_id = task_id,
          payload_preview = preview,
          raw = raw
        }))
      end
    end
  end

  if pending > 0 or affinity_pending > 0 or inflight > 0 or dlq > 0 then
    table.insert(queue_jsons, string.format(
      '{"queue":%s,"pending":%d,"affinity_pending":%d,"unmatched_affinity":%d,"inflight":%d,"dlq":%d,"dlq_items":%s}',
      cjson.encode(qname),
      pending,
      affinity_pending,
      unmatched_affinity,
      inflight,
      dlq,
      encode_json_object_array(dlq_item_jsons)
    ))
  end
end

local host_agent_prefix = prefix .. "host_agent:"
local host_agent_keys = scan_keys_bounded(host_agent_prefix .. "*", 50, 200)
table.sort(host_agent_keys)
local host_agent_jsons = {}
for _, hk in ipairs(host_agent_keys) do
  local raw = redis.call("HGETALL", hk)
  if #raw > 0 then
    local h = hash_to_map(raw)
    local repos_json = "[]"
    if h["repos"] and h["repos"] ~= "" then
      local rok, rdec = pcall(cjson.decode, h["repos"])
      if rok and type(rdec) == "table" then
        repos_json = encode_str_array(rdec)
      end
    end
    local mid = h["machine_id"] or string.sub(hk, #host_agent_prefix + 1)
    table.insert(host_agent_jsons, string.format(
      '{"host":%s,"machine_id":%s,"os":%s,"arch":%s,"capabilities":%s,"repos":%s,"allow_remote_launch":%s,"agent_name":%s,"updated_at":%d}',
      cjson.encode(h["host"] or ""),
      cjson.encode(mid),
      cjson.encode(h["os"] or ""),
      cjson.encode(h["arch"] or ""),
      encode_str_array(split_tags(h["capabilities"] or "")),
      repos_json,
      (h["allow_remote_launch"] == "true") and "true" or "false",
      cjson.encode(h["agent_name"] or ("host-" .. mid)),
      tonumber(h["updated_at"]) or 0
    ))
  end
end

return string.format(
  '{"now":%d,"agents":%s,"strands":%s,"queues":%s,"host_agents":%s}',
  now,
  encode_json_object_array(agent_jsons),
  encode_json_object_array(strand_jsons),
  encode_json_object_array(queue_jsons),
  encode_json_object_array(host_agent_jsons)
)
