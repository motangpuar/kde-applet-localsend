# Sourced by install.sh and uninstall.sh: run commands in the Plasma session the user logs into.
# Inside a container (distrobox, toolbox) that session is on the host, so kpackagetool6 must run
# there: the container's own kpackagetool6 writes into the container's home, which plasmashell
# never reads. A runner counts only if it prints from the host; some containers ship a
# distrobox-host-exec that is a shim, runs nothing and exits 0.

in_container() {
    [ -n "${CONTAINER_ID:-}" ] || [ -f /run/.containerenv ] || [ -f /.dockerenv ]
}

# Prints the first runner that works, e.g. "host-spawn -no-pty"; prints nothing if none does.
find_host_runner() {
    local runner
    for runner in "host-spawn -no-pty" "distrobox-host-exec" "flatpak-spawn --host"; do
        command -v "${runner%% *}" >/dev/null 2>&1 || continue
        # shellcheck disable=SC2086 # the runner carries its own flags
        if [ "$(timeout 20 $runner sh -c 'echo host-ok' 2>/dev/null)" = "host-ok" ]; then
            printf '%s\n' "$runner"
            return 0
        fi
    done
    return 1
}

HOST_RUNNER=""
if in_container; then
    HOST_RUNNER="$(find_host_runner || true)"
fi

# Run a command in the session: through the host runner inside a container, directly otherwise.
on_host() {
    if [ -n "$HOST_RUNNER" ]; then
        # shellcheck disable=SC2086
        $HOST_RUNNER "$@"
    else
        "$@"
    fi
}

# True when kpackagetool6 can reach the session's package directory.
have_kpackagetool() {
    if in_container && [ -z "$HOST_RUNNER" ]; then
        return 1  # only the container's copy is reachable, and it installs into the wrong home
    fi
    on_host sh -c 'command -v kpackagetool6' >/dev/null 2>&1
}

# The command to print for restarting plasmashell.
restart_hint() {
    if [ -n "$HOST_RUNNER" ]; then
        printf '%s %s\n' "$HOST_RUNNER" "$1"
    else
        printf '%s\n' "$1"
    fi
}
