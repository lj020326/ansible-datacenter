#!/usr/bin/env bash

# Enable strict mode for better error handling
set -euo pipefail

# Requirements have to be installed prior to running ansible-playbook
# because plugins and requirements are loaded before the task runs
# pip install -r requirements.txt

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SCRIPT_NAME="$(basename "$0")"

REPO_DIR="$(cd "$SCRIPT_DIR/" && git rev-parse --show-toplevel)"

VAULTPASS_FILEPATH="${HOME}/.vault_pass"
if [[ -f "${REPO_DIR}/.vault_pass" ]]; then
    VAULTPASS_FILEPATH="${REPO_DIR}/.vault_pass"
fi
if [[ ! -f "${VAULTPASS_FILEPATH}" ]]; then
    echo "Error: Vault password file ${VAULTPASS_FILEPATH} not found"
    exit 1
fi

VAULT_FILEPATH="./vars/vault.yml"
if [[ ! -f "${VAULT_FILEPATH}" ]]; then
    echo "Error: Vault file ${VAULT_FILEPATH} not found"
    exit 1
fi
VAULT_ID="dcc-vault"

_INSTALL_COLLECTIONS="${INSTALL_COLLECTIONS:-0}"
_UPGRADE_COLLECTIONS="${UPGRADE_COLLECTIONS:-${UPGRADE_GALAXY_COLLECTIONS:-0}}"
_FORCE_COLLECTIONS="${FORCE_COLLECTIONS:-${FORCE_GALAXY_COLLECTIONS:-0}}"
_COLLECTION_MANAGER="${COLLECTION_MANAGER:-alai}"

case "${_COLLECTION_MANAGER}" in
    alai|galaxy) ;;
    *)
        echo "Error: COLLECTION_MANAGER must be 'alai' or 'galaxy' (got '${_COLLECTION_MANAGER}')" >&2
        exit 2
        ;;
esac

echo "SCRIPT_DIR=[${SCRIPT_DIR}]"
echo "SCRIPT_NAME=[${SCRIPT_NAME}]"
echo "REPO_DIR=${REPO_DIR}"

echo "VAULT_FILEPATH=${VAULT_FILEPATH}"
echo "VAULT_ID=${VAULT_ID}"

export ANSIBLE_LOG_PATH="./ansible.log"

#export ANSIBLE_DEBUG=1
export ANSIBLE_KEEP_REMOTE_FILES=1
export OBJC_DISABLE_INITIALIZE_FORK_SAFETY=YES

## ref: https://github.com/ansible/ansible/issues/79557#issuecomment-1344168449
#export ANSIBLE_GALAXY_IGNORE=true
#export GALAXY_IGNORE_CERTS=true

cleanup_tmpdir() {
    test "${KEEP_TEMP_DIR:-0}" = 1 || rm -rf "${TEMP_DIR:-}"
}

# Trap to clean up SSH agent and temporary files on exit
cleanup() {
    if [ -n "${SSH_AGENT_PID:-}" ]; then
        echo "==> Stopping SSH agent (PID: $SSH_AGENT_PID)"
        eval "$(ssh-agent -k)" >/dev/null 2>&1
    fi
    cleanup_tmpdir
    rm -f "${TEMP_VARS:-}" "${TEMP_KEY:-}"
}

# SSH agent setup using ANSIBLE_SSH_PRIVATE_KEY environment variable
start_ssh_agent() {
    if [ -z "${ANSIBLE_SSH_PRIVATE_KEY:-}" ]; then
        echo "Error: ANSIBLE_SSH_PRIVATE_KEY environment variable is not set or empty."
        return 1
    fi

    # Check if a user-managed SSH agent is running
    if [ -n "${SSH_AUTH_SOCK:-}" ] && [ -n "${SSH_AGENT_PID:-}" ] && kill -0 "$SSH_AGENT_PID" 2>/dev/null; then
        echo "==> SSH agent already running (PID: $SSH_AGENT_PID, SOCK: $SSH_AUTH_SOCK)"
    else
        # Start a new agent, overriding any system agent
        unset SSH_AUTH_SOCK SSH_AGENT_PID
        echo "==> Starting new SSH agent"
        eval "$(ssh-agent -s)" || {
            echo "Error: Failed to start SSH agent"
            return 1
        }
    fi
    # Verify SSH agent is usable
    ssh-add -l >/dev/null 2>&1 || echo "==> SSH agent is empty"

    # Write private key from environment variable to a secure temp file
    TEMP_KEY=$(mktemp)
    printf "%s\n" "$ANSIBLE_SSH_PRIVATE_KEY" >"$TEMP_KEY"

    # Validate key format via python
    if ! python3 - <<EOF; then
import re
with open('$TEMP_KEY', 'r') as f:
    key_content = f.read()
print("Extracted key length:", len(key_content))
print("Key preview:", key_content[:100])
if re.match(r'^-{5}BEGIN.*PRIVATE KEY-{5}', key_content) and re.search(r'-{5}END.*PRIVATE KEY-{5}\n?$', key_content):
    print("Key format valid")
else:
    print("Invalid key format: does not match BEGIN/END PRIVATE KEY")
    import sys
    sys.exit(1)
EOF

        echo "Warning: Invalid SSH key format in ANSIBLE_SSH_PRIVATE_KEY"
        rm -f "$TEMP_KEY"
        return 1
    fi

    if [ -s "$TEMP_KEY" ]; then
        echo "==> Extracted key preview (first line):"
        head -n 1 "$TEMP_KEY"
        chmod 600 "$TEMP_KEY"
        # Test key validity
        if ssh-keygen -y -P "" -f "$TEMP_KEY" >/dev/null 2>&1; then
            if ssh-add "$TEMP_KEY" 2>/dev/null; then
                echo "==> Successfully added SSH key to agent"
                ssh-add -l
            else
                echo "Warning: Failed to add SSH key to agent (passphrase or format issue?)"
                rm -f "$TEMP_KEY"
                return 1
            fi
        else
            echo "Warning: Invalid SSH key format in ANSIBLE_SSH_PRIVATE_KEY"
            rm -f "$TEMP_KEY"
            return 1
        fi
    else
        echo "Warning: Empty or missing SSH key in ANSIBLE_SSH_PRIVATE_KEY"
        rm -f "$TEMP_KEY"
        return 1
    fi

    trap cleanup EXIT
}

# Sync project-scoped collections from alai.lock before running Ansible.
function sync_alai_collections() {
    if ! command -v alai >/dev/null 2>&1; then
        echo "Error: alai is required. Install it with 'uv tool install alai-sh'." >&2
        return 1
    fi

    local REQUIREMENTS_SYNC_SCRIPT="${REPO_DIR}/sync-alai-requirements.sh"
    if [[ ! -f "${REQUIREMENTS_SYNC_SCRIPT}" ]]; then
        echo "Error: Alai requirements sync script not found: ${REQUIREMENTS_SYNC_SCRIPT}" >&2
        return 1
    fi

    echo "==> Syncing alai requirements from collections/requirements.yml"
    if ! bash "${REQUIREMENTS_SYNC_SCRIPT}"; then
        echo "Error: Failed to sync alai requirements" >&2
        return 1
    fi

    local ALAI_SYNC_CMD=("alai" "sync" "--project" "${REPO_DIR}")
    if [[ "${_UPGRADE_COLLECTIONS}" -eq 1 ]]; then
        ALAI_SYNC_CMD+=("--upgrade")
    else
        ALAI_SYNC_CMD+=("--locked")
    fi
    if [[ "${_FORCE_COLLECTIONS}" -eq 1 ]]; then
        ALAI_SYNC_CMD+=("--reinstall")
    fi

    echo "==> ${ALAI_SYNC_CMD[*]}"
    if ! "${ALAI_SYNC_CMD[@]}"; then
        echo "Error: Failed to sync alai collections" >&2
        return 1
    fi
}

# Keep the legacy Galaxy installation available for environments that don't use alai.
function sync_galaxy_collections() {
    if ! command -v ansible-galaxy >/dev/null 2>&1; then
        echo "Error: ansible-galaxy is required when COLLECTION_MANAGER=galaxy" >&2
        return 1
    fi

    local GALAXY_INSTALL_CMD=("ansible-galaxy" "collection" "install" "-r" "${REPO_DIR}/collections/requirements.yml" "-p" "${HOME}/.ansible/collections")
    if [[ "${_UPGRADE_COLLECTIONS}" -eq 1 ]]; then
        GALAXY_INSTALL_CMD+=("--upgrade")
        GALAXY_INSTALL_CMD+=("--clear-response-cache")
    fi
    if [[ "${_FORCE_COLLECTIONS}" -eq 1 ]]; then
        GALAXY_INSTALL_CMD+=("--force")
    fi

    mkdir -p "${HOME}/.ansible/collections"
    echo "==> ${GALAXY_INSTALL_CMD[*]}"
    if ! "${GALAXY_INSTALL_CMD[@]}"; then
        echo "Error: Failed to install Galaxy collections" >&2
        return 1
    fi
}

function sync_collections() {
    if [[ "${_COLLECTION_MANAGER}" == "alai" ]]; then
        sync_alai_collections
    else
        sync_galaxy_collections
    fi
}

function run_ansible() {
    if [[ "${_COLLECTION_MANAGER}" == "alai" ]]; then
        alai run --no-sync --project "${REPO_DIR}" "$@"
    else
        "$@"
    fi
}

function main() {
    PLAYBOOK_ARGS=()
    if [ $# -gt 0 ]; then
        PLAYBOOK_ARGS=("$@")
    fi

    rm -f "$ANSIBLE_LOG_PATH"

    # Set SSL certificate paths for Python
    CERT_PATH=$(python3 -m certifi 2>/dev/null || echo "")
    if [ -n "$CERT_PATH" ]; then
        export SSL_CERT_FILE=${CERT_PATH}
        export REQUESTS_CA_BUNDLE=${CERT_PATH}
    else
        echo "==> Warning: certifi module not found, SSL_CERT_FILE not set"
    fi

#    export PYTHONWARNINGS="ignore::cryptography.utils.CryptographyDeprecationWarning"
#    export PYTHONWARNINGS="ignore::DeprecationWarning"
    export PYTHONWARNINGS="ignore:DSA is deprecated:UserWarning"

    if [[ "${_INSTALL_COLLECTIONS}" -eq 1 || "${_UPGRADE_COLLECTIONS}" -eq 1 ]]; then
        sync_collections
    fi

    echo "==> Ansible collection list (${_COLLECTION_MANAGER})"
    run_ansible ansible-galaxy collection list

    echo "==> ansible --version"
    run_ansible ansible --version

    # Start SSH agent and load key from environment variable
    start_ssh_agent

    # Null inline key vars to force agent usage
    TEMP_VARS=$(mktemp)
    cat >"$TEMP_VARS" <<EOF
{
  "ansible_ssh_private_key_file": null,
  "ansible_ssh_private_key": null
}
EOF
    PLAYBOOK_ARGS+=("-e" "@$TEMP_VARS")

    echo "==> Playbook arguments: ${PLAYBOOK_ARGS[*]}"

    # Rely on ansible.cfg [defaults] for extra_vars and vault_password_file
    PLAYBOOK_CMD=("ansible-playbook")
    if [[ "${_COLLECTION_MANAGER}" == "alai" ]]; then
        PLAYBOOK_CMD=("alai" "run" "--no-sync" "--project" "${REPO_DIR}" "${PLAYBOOK_CMD[@]}")
    fi
    PLAYBOOK_CMD+=("--vault-id" "${VAULT_ID}@${VAULTPASS_FILEPATH}")
    #  PLAYBOOK_CMD+=("--vault-password-file" "${VAULTPASS_FILEPATH}")
    PLAYBOOK_CMD+=("-e" "@${VAULT_FILEPATH}")
    if [[ "${#PLAYBOOK_ARGS[@]}" -gt 0 ]]; then
        PLAYBOOK_CMD+=("${PLAYBOOK_ARGS[@]}")
    fi

    echo "==> ${PLAYBOOK_CMD[*]}"
    if ! "${PLAYBOOK_CMD[@]}"; then
        echo "Error: Ansible playbook execution failed"
        exit 1
    fi
}

main "$@"
