#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
PLUGIN_SKILLS_DIR="${REPO_ROOT}/plugin/skills"

mkdir -p "${PLUGIN_SKILLS_DIR}"

resolve_first_existing_dir() {
  for candidate in "$@"; do
    if [ -d "${candidate}" ]; then
      printf '%s\n' "${candidate}"
      return 0
    fi
  done
  return 1
}

# 1. Sync all Garden skills from repo skills/ (resolved, no symlinks).
for skill_dir in "${REPO_ROOT}/skills/"*; do
  [ -d "${skill_dir}" ] || continue
  skill_name="$(basename "${skill_dir}")"
  target_dir="${PLUGIN_SKILLS_DIR}/${skill_name}"
  rm -rf "${target_dir}"
  cp -RL "${skill_dir}" "${target_dir}"
done

# 2. Sync sibling Rhizo skill (SKILL.md + references/ if present).
if rhizo_src="$(resolve_first_existing_dir \
  "${REPO_ROOT}/../rhizo/skills/rhizo" \
  "${REPO_ROOT}/../../../rhizo/skills/rhizo" \
  "${HOME}/.gemini/config/skills/rhizo")"; then
  rm -rf "${PLUGIN_SKILLS_DIR}/rhizo"
  mkdir -p "${PLUGIN_SKILLS_DIR}/rhizo"
  cp -L "${rhizo_src}/SKILL.md" "${PLUGIN_SKILLS_DIR}/rhizo/SKILL.md"
  if [ -d "${rhizo_src}/references" ]; then
    cp -RL "${rhizo_src}/references" "${PLUGIN_SKILLS_DIR}/rhizo/references"
    if [ -f "${PLUGIN_SKILLS_DIR}/rhizo/references/system_one_setup.md" ]; then
      python3 - "${PLUGIN_SKILLS_DIR}/rhizo/references/system_one_setup.md" <<'PY'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
text = p.read_text(encoding="utf-8")
updated = re.sub(r"laya_live_sec_[A-Za-z0-9_]+", "your_laya_api_key", text)
updated = re.sub(r"jev_live_sec_[A-Za-z0-9_]+", "your_jev_api_key", updated)
if updated != text:
    p.write_text(updated, encoding="utf-8")
PY
    fi
  fi
elif [ ! -f "${PLUGIN_SKILLS_DIR}/rhizo/SKILL.md" ]; then
  echo "Error: Could not resolve sibling rhizo skill directory." >&2
  exit 1
fi

# 3. Sync sibling Vine skill (SKILL.md + references/ if present).
if vine_src="$(resolve_first_existing_dir \
  "${REPO_ROOT}/../vine/skills/vine" \
  "${REPO_ROOT}/../../../vine/skills/vine" \
  "${HOME}/.gemini/config/skills/vine")"; then
  rm -rf "${PLUGIN_SKILLS_DIR}/vine"
  mkdir -p "${PLUGIN_SKILLS_DIR}/vine"
  cp -L "${vine_src}/SKILL.md" "${PLUGIN_SKILLS_DIR}/vine/SKILL.md"
  if [ -d "${vine_src}/references" ]; then
    cp -RL "${vine_src}/references" "${PLUGIN_SKILLS_DIR}/vine/references"
  fi
elif [ ! -f "${PLUGIN_SKILLS_DIR}/vine/SKILL.md" ]; then
  echo "Error: Could not resolve sibling vine skill directory." >&2
  exit 1
fi

# 4. Guard against any symlinks inside plugin/skills/.
dangling_links="$(find "${PLUGIN_SKILLS_DIR}" -type l)"
if [ -n "${dangling_links}" ]; then
  echo "Error: Symlinks detected in ${PLUGIN_SKILLS_DIR}:" >&2
  echo "${dangling_links}" >&2
  exit 1
fi

# 5. Guard against any remaining *_live_sec_* placeholder tokens.
if grep -rn "_live_sec_" "${PLUGIN_SKILLS_DIR}"; then
  echo "Error: Found unsanitized '_live_sec_' token in ${PLUGIN_SKILLS_DIR}." >&2
  exit 1
fi

echo "Synced skills into ${PLUGIN_SKILLS_DIR}:"
ls -1 "${PLUGIN_SKILLS_DIR}"
