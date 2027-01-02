#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_DIR="$(cd "$SCRIPT_DIR" && git rev-parse --show-toplevel)"
REQUIREMENTS_FILE="${REPO_DIR}/collections/requirements.yml"
ALAI_FILE="${REPO_DIR}/alai.toml"
CHECK_ONLY=0

if [[ "$#" -gt 1 || ( "$#" -eq 1 && "$1" != "--check" ) ]]; then
    echo "Usage: $0 [--check]" >&2
    exit 2
fi
if [[ "$#" -eq 1 ]]; then
    CHECK_ONLY=1
fi

python3 - "${REQUIREMENTS_FILE}" "${ALAI_FILE}" "${CHECK_ONLY}" <<'PY'
import json
import re
import sys
from pathlib import Path

try:
    import yaml
except ImportError as error:
    raise SystemExit("PyYAML is required to read collections/requirements.yml (install ansible-core first).") from error

requirements_path = Path(sys.argv[1])
alai_path = Path(sys.argv[2])
check_only = sys.argv[3] == "1"
requirements = yaml.safe_load(requirements_path.read_text()) or {}
collections = requirements.get("collections") or []
entries = []
seen = set()

for collection in collections:
    if isinstance(collection, str):
        name = collection
        version = None
    elif isinstance(collection, dict):
        unsupported = set(collection) - {"name", "version"}
        if unsupported:
            raise SystemExit(
                f"Unsupported collection requirement fields for {collection.get('name', '<unnamed>')}: "
                f"{', '.join(sorted(unsupported))}. Add equivalent alai source configuration before syncing."
            )
        name = collection.get("name")
        version = collection.get("version")
    else:
        raise SystemExit(f"Unsupported collection requirement entry: {collection!r}")

    if not name:
        raise SystemExit(f"Collection requirement is missing its name: {collection!r}")
    if name in seen:
        raise SystemExit(f"Duplicate collection requirement: {name}")
    seen.add(name)

    requirement = name
    if version:
        version = str(version).strip()
        if not re.match(r"^(===|==|!=|~=|>=|<=|>|<)", version):
            version = f"=={version}"
        requirement += version
    entries.append(requirement)

generated = (
    "# Generated from collections/requirements.yml by sync-alai-requirements.sh.\n"
    "# Edit that file, then run ./sync-alai-requirements.sh; do not edit this list directly.\n"
    "[project]\n"
    "collections = [\n"
    + "".join(f"    {json.dumps(requirement)},\n" for requirement in entries)
    + "]\n"
)

if check_only:
    if not alai_path.exists() or alai_path.read_text() != generated:
        raise SystemExit("alai.toml is out of sync; run ./sync-alai-requirements.sh to regenerate it.")
    print(f"alai.toml matches {requirements_path.relative_to(alai_path.parent)} ({len(entries)} collections).")
else:
    alai_path.write_text(generated)
    print(f"Wrote {alai_path} from {requirements_path} ({len(entries)} collections).")
PY

run_alai() {
    if command -v alai >/dev/null 2>&1; then
        alai "$@"
    elif command -v uvx >/dev/null 2>&1; then
        uvx --from alai-sh alai "$@"
    else
        echo "Error: install alai with 'uv tool install alai-sh' or install uv." >&2
        return 1
    fi
}

if [[ "${CHECK_ONLY}" -eq 1 ]]; then
    run_alai lock --check --project "${REPO_DIR}"
else
    run_alai lock --project "${REPO_DIR}"
    run_alai sync --locked --project "${REPO_DIR}"
fi
