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

echo "Synced Triad skills into ${PLUGIN_SKILLS_DIR}:"
ls -1 "${PLUGIN_SKILLS_DIR}"
