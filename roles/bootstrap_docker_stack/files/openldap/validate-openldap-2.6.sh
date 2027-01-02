#!/usr/bin/env bash
#
# validate-openldap-2.6.sh
# Modular preflight validation for migrating osixia/openldap 1.5.0 -> 2.6.15.
#
# Usage:
#   ./validate-openldap-2.6.sh [all|syntax|discover|duplicates|config|schema|bootstrap|compose]

set -euo pipefail

LDAP_IMAGE="${LDAP_IMAGE:-osixia/openldap:2.6.15}"
COMPOSE_BASE_DIR="${COMPOSE_BASE_DIR:-/home/media/docker}"
LDAP_BASE_DIR="${LDAP_BASE_DIR:-${COMPOSE_BASE_DIR}/openldap}"
COMPOSE_FILE="${COMPOSE_FILE:-${COMPOSE_BASE_DIR}/docker-compose.yml}"
ENV_FILE="${ENV_FILE:-${LDAP_BASE_DIR}/openldap.env}"
CERTS_DIR="${CERTS_DIR:-${LDAP_BASE_DIR}/slapd/certs}"
LDAP_SUFFIX="${LDAP_SUFFIX:-dc=johnson,dc=int}"
LDAP_ROOT_DN="${LDAP_ROOT_DN:-cn=admin,${LDAP_SUFFIX}}"
DATA_LDIF="${DATA_LDIF:-${LDAP_BASE_DIR}/ldif/data/custom/900-bootstrap.ldif}"
CONFIG_LDIF_DIR="${CONFIG_LDIF_DIR:-${LDAP_BASE_DIR}/ldif/config/custom}"
SCHEMA_DIR_HOST="${SCHEMA_DIR_HOST:-${LDAP_BASE_DIR}/schema}"
EXTRA_SCHEMAS="${EXTRA_SCHEMAS:-}"
INCLUDE_HOST_SCHEMAS="${INCLUDE_HOST_SCHEMAS:-0}"

MODE="${1:-all}"

log_section() {
    printf '\n=== %s ===\n' "$1"
}

check_syntax() {
    log_section "1. LDIF Syntax, Directives & Base64 Check (${DATA_LDIF})"
    if [[ ! -f "${DATA_LDIF}" ]]; then
        printf 'ERROR: Data LDIF not found: %s\n' "${DATA_LDIF}" >&2
        return 1
    fi

    docker run --rm --entrypoint /bin/sh \
        -v "${DATA_LDIF}:/tmp/10-bootstrap.ldif:ro" \
        "${LDAP_IMAGE}" \
        -c '
            set -eu
            awk "BEGIN{RS=\"\"; FS=\"\n\"} {
                dn=\"\"; has_non_comment=0;
                for(i=1;i<=NF;i++){
                    if(\$i !~ /^[[:space:]]*(#|$)/) has_non_comment=1;
                    if(\$i ~ /^dn:[[:space:]]*/) dn=\$i;
                }
                if(has_non_comment && dn==\"\") printf \"ERROR: Missing DN in record %d\\n\", NR;
            }" /tmp/10-bootstrap.ldif
            echo "--- slapadd-incompatible directives (changetype/replace/add/delete) ---"
            grep -nE "^(changetype:|(add|delete|replace):)" /tmp/10-bootstrap.ldif || echo "(none)"
            echo "--- Base64 attributes (:: ) ---"
            grep -nE "^[^[:space:]#][^:]*:: " /tmp/10-bootstrap.ldif || echo "(none)"
            echo "--- CRLF line endings check ---"
            grep -n "$(printf "\r")" /tmp/10-bootstrap.ldif | head -n 5 || echo "(none)"
        '
}

check_discover() {
    log_section "2. Image Entrypoint & Path Discovery (${LDAP_IMAGE})"
    docker run --rm --entrypoint /bin/sh \
        "${LDAP_IMAGE}" \
        -c '
            for d in /container /etc/openldap/schema /container/services/openldap-bootstrap/assets/ldif; do
                echo ">> $d"
                ls -la "$d" 2>&1 || true
            done
            echo "--- Module search (back_mdb) ---"
            find / -name "*back_mdb*" 2>/dev/null | head -n 20 || true
        '
}

check_duplicates() {
    log_section "3. Duplicate DN & Record Summary (${DATA_LDIF})"
    if [[ ! -f "${DATA_LDIF}" ]]; then
        printf 'ERROR: Data LDIF not found: %s\n' "${DATA_LDIF}" >&2
        return 1
    fi

    awk '
        BEGIN { RS = ""; FS = "\n" }
        {
            dn = ""
            for (i = 1; i <= NF; i++) {
                line = $i
                if (line ~ /^#/) continue
                if (line ~ /^dn:[[:space:]]*/) {
                    sub(/^dn:[[:space:]]*/, "", line)
                    dn = line
                    continue
                }
                if (dn != "" && line ~ /^ /) {
                    sub(/^ /, "", line)
                    dn = dn line
                } else if (dn != "") {
                    break
                }
            }
            if (dn != "") {
                key = tolower(dn)
                count[key]++
                label[key] = dn
            }
        }
        END {
            dups = 0; total = 0
            for (k in count) {
                total++
                if (count[k] > 1) {
                    printf "DUPLICATE DN (%d): %s\n", count[k], label[k]
                    dups++
                }
            }
            printf "Unique DNs: %d | Duplicates: %d\n", total, dups
            if (dups > 0) exit 1
        }
    ' "${DATA_LDIF}"
}

check_config_ldifs() {
    log_section "4. Custom Config LDIF Inventory (${CONFIG_LDIF_DIR})"
    if [[ ! -d "${CONFIG_LDIF_DIR}" ]]; then
        printf 'WARN: Config custom LDIF directory not found: %s\n' "${CONFIG_LDIF_DIR}"
        return 0
    fi

    ls -la "${CONFIG_LDIF_DIR}"
    echo "--- slapadd-incompatible directives in config LDIFs ---"
    grep -rnE --exclude='*~' '^(changetype:|(add|delete|replace):)' "${CONFIG_LDIF_DIR}" || echo "(none)"
    echo "--- Unrendered Jinja/template placeholders ---"
    grep -rnE --exclude='*~' '(\{\{[^}]+\}\}|\$\{[^}]+\})' "${CONFIG_LDIF_DIR}" || echo "(none)"
}

check_schema() {
    log_section "5. Ephemeral slaptest -u / slapadd -u Dry-Run"
    if [[ ! -f "${DATA_LDIF}" ]]; then
        printf 'ERROR: Data LDIF not found: %s\n' "${DATA_LDIF}" >&2
        return 1
    fi

    local -a schema_mount=()
    if [[ -d "${SCHEMA_DIR_HOST}" ]]; then
        schema_mount=(-v "${SCHEMA_DIR_HOST}:/tmp/schema:ro")
    fi

    docker run --rm --entrypoint /bin/sh \
        -e "LDAP_SUFFIX=${LDAP_SUFFIX}" \
        -e "LDAP_ROOT_DN=${LDAP_ROOT_DN}" \
        -e "EXTRA_SCHEMAS=${EXTRA_SCHEMAS}" \
        -e "INCLUDE_HOST_SCHEMAS=${INCLUDE_HOST_SCHEMAS}" \
        -v "${DATA_LDIF}:/tmp/10-bootstrap.ldif:ro" \
        "${schema_mount[@]}" \
        "${LDAP_IMAGE}" \
        -c '
            set -eu
            mkdir -p /tmp/slapd.d /tmp/db
            SCHEMA_DIR="/etc/openldap/schema"
            [ -d "$SCHEMA_DIR" ] || SCHEMA_DIR="/etc/ldap/schema"
            MODULE_DIR="/usr/lib/openldap"
            [ -d "$MODULE_DIR" ] || MODULE_DIR=""

            {
                if [ -n "$MODULE_DIR" ]; then
                    echo "modulepath $MODULE_DIR"
                    [ -e "$MODULE_DIR/back_mdb.la" ] || [ -e "$MODULE_DIR/back_mdb.so" ] && echo "moduleload back_mdb"
                fi
                for s in core.schema cosine.schema nis.schema inetorgperson.schema dyngroup.schema openssh-lpk.schema samba.schema sudo.schema; do
                    [ -f "$SCHEMA_DIR/$s" ] && echo "include $SCHEMA_DIR/$s"
                done
                if [ "$INCLUDE_HOST_SCHEMAS" = "1" ] && [ -d /tmp/schema ]; then
                    for hs in /tmp/schema/*.schema; do
                        [ -f "$hs" ] || continue
                        base=$(basename "$hs")
                        case "$base" in
                            dyngroup.schema|samba.schema|sudo.schema) ;;
                            *) echo "include $hs" ;;
                        esac
                    done
                fi
                for s in $EXTRA_SCHEMAS; do
                    if [ -f "/tmp/schema/$s" ]; then echo "include /tmp/schema/$s"
                    elif [ -f "$SCHEMA_DIR/$s" ]; then echo "include $SCHEMA_DIR/$s"
                    else echo "ERROR: Extra schema not found: $s" >&2; exit 1; fi
                done
                cat <<EOF
pidfile /tmp/slapd.pid
argsfile /tmp/slapd.args
database mdb
suffix "${LDAP_SUFFIX}"
rootdn "${LDAP_ROOT_DN}"
directory /tmp/db
EOF
            } >/tmp/slapd.conf

            slaptest -u -f /tmp/slapd.conf -F /tmp/slapd.d
            echo "slaptest -u PASSED"
            slapadd -u -F /tmp/slapd.d -l /tmp/10-bootstrap.ldif
            echo "slapadd -u PASSED"
        '
}

check_bootstrap_and_compose() {
    log_section "6. v2 Bootstrap Contract, Env, Certs & Compose Checks"

    for d in "${LDAP_BASE_DIR}/ldif/config/custom" "${LDAP_BASE_DIR}/ldif/data/custom"; do
        [[ -d "$d" ]] || printf 'WARN: Missing v2 custom mount dir: %s\n' "$d"
    done

    if [[ -f "${ENV_FILE}" ]]; then
        grep -qE '^OPENLDAP_BOOTSTRAP_SUFFIX=dc=' "${ENV_FILE}" \
            || printf 'WARN: OPENLDAP_BOOTSTRAP_SUFFIX (dc=...) missing in %s\n' "${ENV_FILE}"
        grep -E '^LDAP_(BASE_DN|DOMAIN|ORGANISATION|TLS|RFC2307BIS_SCHEMA)=' "${ENV_FILE}" \
            | awk -F= '{print "WARN: Legacy v1 env key ignored by v2 bootstrap: " $1}' || true
    else
        printf 'WARN: Env file not found: %s\n' "${ENV_FILE}"
    fi

    [[ -e "${CERTS_DIR}/ca.crt" ]] || printf 'WARN: Missing TLS CA cert in %s: ca.crt\n' "${CERTS_DIR}"
    if [[ ! -e "${CERTS_DIR}/tls.crt" && ! -e "${CERTS_DIR}/ldap.crt" ]]; then
        printf 'WARN: Missing TLS cert in %s (expected tls.crt or ldap.crt)\n' "${CERTS_DIR}"
    fi
    if [[ ! -e "${CERTS_DIR}/tls.key" && ! -e "${CERTS_DIR}/ldap.key" ]]; then
        printf 'WARN: Missing TLS key in %s (expected tls.key or ldap.key)\n' "${CERTS_DIR}"
    fi

    for d in "${LDAP_BASE_DIR}/slapd/config" "${LDAP_BASE_DIR}/slapd/database"; do
        if [[ -d "$d" ]] && [[ -n "$(ls -A "$d" 2>/dev/null)" ]]; then
            printf 'WARN: Non-empty state dir (v2 bootstrap skips if not empty): %s\n' "$d"
        fi
    done

    if [[ -f "${COMPOSE_FILE}" ]]; then
        grep -qE 'assets/ldif/(config|data)([[:space:]]|:|$)' "${COMPOSE_FILE}" \
            && printf 'WARN: Compose mounts parent assets/ldif/{config,data}; mount /custom subdirs instead\n' || true
        grep -qE '389:389([^0-9]|$)|636:636([^0-9]|$)' "${COMPOSE_FILE}" \
            && printf 'WARN: Compose maps 389:389 or 636:636; v2 defaults to 3890/6360 unless OPENLDAP_URLS is set\n' || true
    else
        printf 'WARN: Compose file not found: %s\n' "${COMPOSE_FILE}"
    fi
}

main() {
    case "${MODE}" in
        all)
            check_syntax
            check_discover
            check_duplicates
            check_config_ldifs
            check_schema
            check_bootstrap_and_compose
            ;;
        syntax)    check_syntax ;;
        discover)  check_discover ;;
        duplicates)check_duplicates ;;
        config)    check_config_ldifs ;;
        schema)    check_schema ;;
        bootstrap|compose) check_bootstrap_and_compose ;;
        *)
            printf 'Usage: %s [all|syntax|discover|duplicates|config|schema|bootstrap|compose]\n' "$0" >&2
            exit 2
            ;;
    esac
}

main
