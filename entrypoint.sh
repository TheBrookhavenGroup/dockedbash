#!/bin/bash
set -euo pipefail

if [[ -n ${DOCKEDBASH_USER:-} ]]; then
    if ! getent group "$DOCKEDBASH_GID" >/dev/null; then
        groupadd --gid "$DOCKEDBASH_GID" "dockedbash-$DOCKEDBASH_GID"
    fi
    useradd --uid "$DOCKEDBASH_UID" --gid "$DOCKEDBASH_GID" -K UID_MIN=1 \
        --home-dir /workspace --no-create-home --shell /bin/bash -- "$DOCKEDBASH_USER"

    export HOME=/workspace USER="$DOCKEDBASH_USER" LOGNAME="$DOCKEDBASH_USER"
    export CODEX_HOME=/var/lib/dockedbash/codex
    mkdir -p /opt/venv "$CODEX_HOME"
    chown "$DOCKEDBASH_UID:$DOCKEDBASH_GID" /opt/venv
    if [[ $(stat -c '%u:%g' "$CODEX_HOME") != "$DOCKEDBASH_UID:$DOCKEDBASH_GID" ]]; then
        chown -R "$DOCKEDBASH_UID:$DOCKEDBASH_GID" "$CODEX_HOME"
    fi

    as_mac_user=(setpriv --reuid "$DOCKEDBASH_UID" --regid "$DOCKEDBASH_GID" --init-groups --)
    daemon_dir="$CODEX_HOME/packages/app-server-daemon"
    # Older volumes can still point at the daemon's original absolute path.
    if [[ -L $daemon_dir/current && ! -x $daemon_dir/current/bin/codex ]]; then
        daemon_target=$(readlink "$daemon_dir/current")
        daemon_release=${daemon_target##*/}
        if [[ $daemon_target == "/root/.codex/packages/app-server-daemon/releases/$daemon_release" &&
            -x $daemon_dir/releases/$daemon_release/bin/codex ]]; then
            "${as_mac_user[@]}" ln -sfnT "releases/$daemon_release" "$daemon_dir/current"
        fi
    fi

    # The persisted socket links can outlive their targets in a container's /tmp.
    for socket in "$CODEX_HOME/app-server-control/app-server-control.sock" \
        "$CODEX_HOME/app-server-daemon/daemon-updater.sock"; do
        if [[ -L $socket && ! -e $socket && $(readlink "$socket") == /tmp/codex-daemon-*/* ]]; then
            "${as_mac_user[@]}" rm -- "$socket"
        fi
    done
fi

if [[ -n ${DOCKEDBASH_PROJECT_KEY:-} ]]; then
    export UV_PROJECT_ENVIRONMENT="/opt/venv/${DOCKEDBASH_PROJECT_KEY}-linux-$(uname -m)"
    printf 'uv project environment (outside the repository): %s\n' "$UV_PROJECT_ENVIRONMENT"
fi

if [[ ${DOCKEDBASH_CODEX_CALLBACK:-} == 1 ]]; then
    # Docker publishes these listeners, and Codex listens on container loopback.
    for port in 1455 1457; do
        socat "TCP4-LISTEN:1${port},reuseaddr,fork" "TCP4:127.0.0.1:${port}" &
    done
fi

if [[ -n ${DOCKEDBASH_USER:-} ]]; then
    if [[ -n ${DOCKEDBASH_START_SCRIPT:-} ]]; then
        if [[ ! -f $DOCKEDBASH_START_SCRIPT ]]; then
            echo "dockedbash: startup script not found: $DOCKEDBASH_START_SCRIPT" >&2
            exit 1
        fi
        echo "dockedbash: running project startup script: $DOCKEDBASH_START_SCRIPT"
        "${as_mac_user[@]}" bash "$DOCKEDBASH_START_SCRIPT"
    fi
    exec "${as_mac_user[@]}" "$@"
fi
exec "$@"
