#!/usr/bin/env bash
set -euo pipefail

DEST_PATH="${HOME}/.ansible/collections"
REQ_FILE=""
OFFLINE_REQ_FILE=""
USE_GIT_FALLBACK="false"
ATTEMPTS=3
DELAY=10

usage() {
  cat <<'EOF'
Usage: ensure-ansible-collections.sh [options]
  --requirements <path>          Primary requirements.yml
  --offline-requirements <path>  Fallback git requirements YAML
  --path <dir>                   Target collections path (default: ~/.ansible/collections)
  --allow-git-fallback           Fall back to offline requirements on Galaxy failure
  --attempts <n>                 Retry attempts (default: ${ATTEMPTS})
  --delay <sec>                  Initial backoff seconds (default: ${DELAY})
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --requirements) REQ_FILE="$2"; shift 2 ;;
    --offline-requirements) OFFLINE_REQ_FILE="$2"; shift 2 ;;
    --path) DEST_PATH="$2"; shift 2 ;;
    --allow-git-fallback) USE_GIT_FALLBACK="true"; shift ;;
    --attempts) ATTEMPTS="$2"; shift 2 ;;
    --delay) DELAY="$2"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Unknown option: $1" >&2; usage; exit 2 ;;
  esac
done

mkdir -p "$DEST_PATH"

# Fast path: if collections are already populated (e.g., warm cache or pre-baked), skip network calls.
has_required_collections() {
  [ -d "$DEST_PATH/ansible_collections/ansible/posix" ] &&
    [ -d "$DEST_PATH/ansible_collections/ansible/utils" ] &&
    [ -d "$DEST_PATH/ansible_collections/community/general" ] &&
    [ -d "$DEST_PATH/ansible_collections/community/docker" ] &&
    [ -d "$DEST_PATH/ansible_collections/pfrest/pfsense" ]
}

if has_required_collections && [ "${FORCE_INSTALL:-false}" != "true" ]; then
  echo "Ansible collections already present in $DEST_PATH; skipping install."
  exit 0
fi
#if [ -n "$(find "$DEST_PATH" -mindepth 2 -maxdepth 3 -type d 2>/dev/null | head -n 1)" ] && [ "${FORCE_INSTALL:-false}" != "true" ]; then
#  echo "Ansible collections already present in $DEST_PATH; skipping install."
#  exit 0
#fi

install_with_retry() {
  local file="$1"
  local attempt=1
  local sleep_for="$DELAY"
  while [ "$attempt" -le "$ATTEMPTS" ]; do
    if ansible-galaxy collection install -r "$file" -p "$DEST_PATH"; then
      return 0
    fi
    echo "ansible-galaxy failed for $file (attempt $attempt/$ATTEMPTS)." >&2
    if [ "$attempt" -eq "$ATTEMPTS" ]; then
      return 1
    fi
    sleep "$sleep_for"
    sleep_for=$((sleep_for * 2))
    attempt=$((attempt + 1))
  done
}

if [ -n "$REQ_FILE" ] && [ -f "$REQ_FILE" ]; then
  if install_with_retry "$REQ_FILE"; then
    exit 0
  fi
fi

if [ "$USE_GIT_FALLBACK" = "true" ] && [ -n "$OFFLINE_REQ_FILE" ] && [ -f "$OFFLINE_REQ_FILE" ]; then
  echo "Falling back to offline requirements: $OFFLINE_REQ_FILE" >&2
  ansible-galaxy collection install --no-deps -r "$OFFLINE_REQ_FILE" -p "$DEST_PATH"
  exit 0
fi

echo "Failed to ensure Ansible collections in $DEST_PATH." >&2
exit 1
