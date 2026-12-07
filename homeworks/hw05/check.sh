#!/bin/sh
set -eu
export LC_ALL=C

model_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
work_dir=$(mktemp -d)
trap 'rm -rf -- "$work_dir"' EXIT

check_property() {
    property=$1
    expected_errors=$2

    if ! ./pan -a -N "$property" -w12 -b -m10000 > "$property.log" 2>&1 ||
        ! grep -Eq "errors: $expected_errors[[:space:]]*$" "$property.log" ||
        grep -qi 'max search depth too small' "$property.log" ||
        { [ "$expected_errors" -eq 0 ] && grep -q 'Warning: Search not completed' "$property.log"; }
    then
        cat "$property.log" >&2
        printf 'Неожиданный результат проверки %s\n' "$property" >&2
        exit 1
    fi
    printf '  %-25s errors: %s\n' "$property" "$expected_errors"
}

check_model() (
    scenario=$1
    shift
    mkdir "$work_dir/$scenario"
    cd "$work_dir/$scenario"
    cp "$model_dir/request_reply.pml" .
    if ! spin "$@" -a request_reply.pml > generate.log 2>&1; then
        cat generate.log >&2
        exit 1
    fi
    cc -O2 -o pan pan.c

    printf '%s\n' "$scenario"
    check_property no_unsolicited_reply 0
    check_property reply_matches_request 0
    check_property no_overlapping_requests 0
    case "$scenario" in
        normal)
            check_property eventual_reply 0
            ;;
        stall)
            check_property eventual_reply 1
            grep -q 'acceptance cycle' eventual_reply.log
            spin "$@" -t -p -g -k request_reply.pml.trail request_reply.pml > replay.log
            grep -q 'START OF CYCLE' replay.log
            printf '\nКонтрпример для eventual_reply\n'
            cat replay.log
            ;;
    esac
)

check_model normal
check_model stall -DALLOW_STALL
