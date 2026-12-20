#!/usr/bin/env bash
# Helpers shared by the tests. Sourced from unittest::setup, so only plain
# assignments are used for variables (no `declare` or `local` here).
#
# The benchmarks must not depend on how fast the machine is, so
# time::stampHr is replaced by a fake clock. Every call to fakeWork adds a
# line to $callLog and the clock advances by $msPerCall milliseconds for
# each line. The command runs in a subshell, which is why a file is used to
# count the calls instead of a variable.

callLog=$(mktemp "${TMPDIR:-/tmp}/bench-test.XXXXXXXX") || return 1
msPerCall=10
stampCalls=0
stampLimit=200

# Set to "seconds" to act like a system whose clock has no fractions.
clockResolution=ms

fakeWork() {
    echo "call" >> "$callLog"
}

fakeCalls() {
    local count

    count=$(wc -l < "$callLog")
    echo $((count))
}

# Keep the real clock so a test can put it back.
eval "realStampHr() $(declare -f time::stampHr | sed 1d)"

useRealClock() {
    eval "time::stampHr() $(declare -f realStampHr | sed 1d)"
}

time::stampHr() {
    local ms

    stampCalls=$((stampCalls + 1))
    ms=$(( $(fakeCalls) * msPerCall ))

    # Stop a runaway benchmark loop by jumping far ahead, further on each
    # call so the measured time is never zero. Tests check stampCalls to
    # detect that this happened.
    if [[ "$stampCalls" -gt "$stampLimit" ]]; then
        ms=$((ms + (stampCalls - stampLimit) * 1000000000))
    fi

    if [[ "$clockResolution" == "seconds" ]]; then
        local "${1-}" && assign::value "$1" "$((ms / 1000))"
    else
        local "${1-}" && assign::value "$1" "$(printf "%d.%03d" "$((ms / 1000))" "$((ms % 1000))")"
    fi
}
