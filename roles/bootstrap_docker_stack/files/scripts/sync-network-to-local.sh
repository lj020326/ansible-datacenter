#!/usr/bin/env bash

## ref: https://intoli.com/blog/exit-on-errors-in-bash-scripts/
# exit when any command fails
set -e

SOURCE_DIR="/data/home/container-user/docker"
DEST_DIR="/home/container-user/docker"

## ref: https://stackoverflow.com/questions/53839253/how-can-i-convert-an-array-into-a-comma-separated-string
declare -a EXCLUDES_ARRAY
EXCLUDES_ARRAY+=('archiva')
EXCLUDES_ARRAY+=('awx')
#EXCLUDES_ARRAY+=('gitea')
EXCLUDES_ARRAY+=('gitlab')
EXCLUDES_ARRAY+=('jenkins')
EXCLUDES_ARRAY+=('jenkins_agent')
EXCLUDES_ARRAY+=('save')

printf -v EXCLUDES '%s,' "${EXCLUDES_ARRAY[@]}"
EXCLUDES="${EXCLUDES%,}"

## https://serverfault.com/questions/219013/showing-total-progress-in-rsync-is-it-possible
## https://www.studytonight.com/linux-guide/how-to-exclude-files-and-directory-using-rsync
RSYNC_OPTS_GIT_UPDATE=(
    -a
    --update
    --links
)

for exclude_item in "${EXCLUDES_ARRAY[@]}"; do
    RSYNC_OPTS_GIT_UPDATE+=(--exclude="${exclude_item}")
done

#### LOGGING RELATED
LOG_ERROR=0
LOG_WARN=1
LOG_INFO=2
LOG_TRACE=3
LOG_DEBUG=4

declare -A LOGLEVEL_TO_STR
LOGLEVEL_TO_STR["${LOG_ERROR}"]="ERROR"
LOGLEVEL_TO_STR["${LOG_WARN}"]="WARN"
LOGLEVEL_TO_STR["${LOG_INFO}"]="INFO"
LOGLEVEL_TO_STR["${LOG_TRACE}"]="TRACE"
LOGLEVEL_TO_STR["${LOG_DEBUG}"]="DEBUG"

function reverse_array() {
    local -n ARRAY_SOURCE_REF=$1
    local -n REVERSED_ARRAY_REF=$2
    # Iterate over the keys of the LOGLEVEL_TO_STR array
    for KEY in "${!ARRAY_SOURCE_REF[@]}"; do
        # Get the value associated with the current key
        VALUE="${ARRAY_SOURCE_REF[$KEY]}"
        # Add the reversed key-value pair to the REVERSED_ARRAY_REF array
        # shellcheck disable=SC2034
        REVERSED_ARRAY_REF["$VALUE"]="$KEY"
    done
}

declare -A LOGLEVELSTR_TO_LEVEL
reverse_array LOGLEVEL_TO_STR LOGLEVELSTR_TO_LEVEL

#LOG_LEVEL=${LOG_DEBUG}
LOG_LEVEL=${LOG_INFO}

function log_error() {
    if [ "$LOG_LEVEL" -ge "$LOG_ERROR" ]; then
        logMessage "${LOG_ERROR}" "${1}"
    fi
}
function log_warn() {
    if [ "$LOG_LEVEL" -ge "$LOG_WARN" ]; then
        logMessage "${LOG_WARN}" "${1}"
    fi
}
function log_info() {
    if [ "$LOG_LEVEL" -ge "$LOG_INFO" ]; then
        logMessage "${LOG_INFO}" "${1}"
    fi
}
function log_trace() {
    if [ "$LOG_LEVEL" -ge "$LOG_TRACE" ]; then
        logMessage "${LOG_TRACE}" "${1}"
    fi
}
function log_debug() {
    if [ "$LOG_LEVEL" -ge "$LOG_DEBUG" ]; then
        logMessage "${LOG_DEBUG}" "${1}"
    fi
}
function abort() {
    log_error "$@"
    exit 1
}
function fail() {
    log_error "$@"
    exit 1
}

function logMessage() {
    local LOG_MESSAGE_LEVEL="${1}"
    local LOG_MESSAGE="${2}"
    ## remove first item from FUNCNAME array
    #  local CALLING_FUNCTION_ARRAY=("${FUNCNAME[@]:2}")
    ## Get the length of the array
    local CALLING_FUNCTION_ARRAY_LENGTH=${#FUNCNAME[@]}
    local CALLING_FUNCTION_ARRAY=("${FUNCNAME[@]:2:$((CALLING_FUNCTION_ARRAY_LENGTH - 3))}")
    #  echo "CALLING_FUNCTION_ARRAY[@]=${CALLING_FUNCTION_ARRAY[@]}"

    local CALL_ARRAY_LENGTH=${#CALLING_FUNCTION_ARRAY[@]}
    local REVERSED_CALL_ARRAY=()
    for ((i = CALL_ARRAY_LENGTH - 1; i >= 0; i--)); do
        REVERSED_CALL_ARRAY+=("${CALLING_FUNCTION_ARRAY[i]}")
    done
    #  echo "REVERSED_CALL_ARRAY[@]=${REVERSED_CALL_ARRAY[@]}"

    #  local CALLING_FUNCTION_STR="${CALLING_FUNCTION_ARRAY[*]}"
    ## ref: https://stackoverflow.com/questions/1527049/how-can-i-join-elements-of-a-bash-array-into-a-delimited-string#17841619
    local SEPARATOR=":"
    local CALLING_FUNCTION_STR
    CALLING_FUNCTION_STR=$(printf "${SEPARATOR}%s" "${REVERSED_CALL_ARRAY[@]}")
    CALLING_FUNCTION_STR=${CALLING_FUNCTION_STR:${#SEPARATOR}}

    ## ref: https://stackoverflow.com/a/13221491
    if [ "${LOGLEVEL_TO_STR[${LOG_MESSAGE_LEVEL}]+abc}" ]; then
        LOG_LEVEL_STR="${LOGLEVEL_TO_STR[${LOG_MESSAGE_LEVEL}]}"
    else
        abort "Unknown log level of [${LOG_MESSAGE_LEVEL}]"
    fi

    local LOG_LEVEL_PADDING_LENGTH=5

    local PADDED_LOG_LEVEL
    PADDED_LOG_LEVEL=$(printf "%-${LOG_LEVEL_PADDING_LENGTH}s" "${LOG_LEVEL_STR}")

    local LOG_PREFIX="${CALLING_FUNCTION_STR}():"
    echo -e "[${PADDED_LOG_LEVEL}]: ==> ${LOG_PREFIX} ${LOG_MESSAGE}"
}

function setLogLevel() {
    LOG_LEVEL_STR=$1

    ## ref: https://stackoverflow.com/a/13221491
    if [ "${LOGLEVELSTR_TO_LEVEL[${LOG_LEVEL_STR}]+abc}" ]; then
        LOG_LEVEL="${LOGLEVELSTR_TO_LEVEL[${LOG_LEVEL_STR}]}"
    else
        abort "Unknown log level of [${LOG_LEVEL_STR}]"
    fi

}

function isInstalled() {
    command -v "${1}" >/dev/null 2>&1 || return 1
}

function checkRequiredCommands() {
    missingCommands=""
    for currentCommand in "$@"; do
        isInstalled "${currentCommand}" || missingCommands="${missingCommands} ${currentCommand}"
    done

    if [[ ! -z "${missingCommands}" ]]; then
        fail "checkRequiredCommands(): Please install the following commands required by this script:${missingCommands}"
    fi
}

function sync_network_to_local() {

    log_debug "EXCLUDES=${EXCLUDES}"

    if [ "$LOG_LEVEL" -ge "$LOG_DEBUG" ]; then
        RSYNC_OPTS_GIT_UPDATE+=(--progress)
    else
        RSYNC_OPTS_GIT_UPDATE+=(--info=progress2)
    fi

    log_info "Copy ${SOURCE_DIR} to project dir ${DEST_DIR}"
    RSYNC_CMD="rsync ${RSYNC_OPTS_GIT_UPDATE[*]} ${SOURCE_DIR}/ ${DEST_DIR}/"
    log_info "${RSYNC_CMD}"
    eval "${RSYNC_CMD}"
}

function usage() {
    echo "Usage: ${0} [options]"
    echo ""
    echo "  Options:"
    echo "       -L [ERROR|WARN|INFO|TRACE|DEBUG] : run with specified log level (default INFO)"
    echo "       -v : show script version"
    echo "       -h : help"
    echo "     [TEST_CASES]"
    echo ""
    echo "  Examples:"
    echo "       ${0} "
    echo "       ${0} -L DEBUG"
    echo "       ${0} -v"
    [ -z "$1" ] || exit "$1"
}

function main() {

    checkRequiredCommands rsync

    while getopts "L:vh" opt; do
        case "${opt}" in
        L) setLogLevel "${OPTARG}" ;;
        v) echo "${VERSION}" && exit ;;
        h) usage 1 ;;
        \?) usage 2 ;;
        *) usage ;;
        esac
    done
    shift $((OPTIND - 1))

    log_debug "EXCLUDES=${EXCLUDES}"

    sync_network_to_local

}

main "$@"
