#!/usr/bin/env bash
#
# scan.sh — report the largest folders under a path.
#
# Bash port of win/scan-size.ps1. Read-only: walks the tree, sums file
# sizes and prints the biggest directories. Symlinks are not followed and
# unreadable folders are skipped. While measuring it draws a progress line
# with elapsed time and ETA on stderr (only when stderr is a terminal).
# Needs GNU find (-printf).
#
#   ./scan.sh size [path] [-t top] [-d depth]
#   ./scan.sh size
#   ./scan.sh size ~ -t 10
#   ./scan.sh size / -d 2

set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/Kernel/cli.sh"   # cli_init cli_add cli_run cli_usage, die
source "$ROOT/Kernel/time.sh"  # time_ms time_human

##
# @brief Print the TOP largest folders under a folder, recursing while DEPTH allows.
#
# @param parent Folder relative to the scanned path, empty for the top level.
# @param level Depth of the folders to print, starting at 1.
##
show_largest() {
    local parent=$1 level=$2 size path hundredths
    while IFS=$'\t' read -r size path; do
        hundredths=$(( size / 10737418 ))
        printf '%*s%4d.%02d GB  %s\n' $(( (level - 1) * 2 )) '' "$(( hundredths / 100 ))" "$(( hundredths % 100 ))" "${path##*/}"
        if (( level < DEPTH )); then
            show_largest "$path" $(( level + 1 ))
        fi
    done < <(pre="$parent/" awk -F'\t' -v lv="$level" \
        'BEGIN { pre = ENVIRON["pre"] } { r = substr($0, length($1) + length($2) + 3) } $2 == lv && (lv == 1 || index(r, pre) == 1) { print $1 "\t" r }' "$AGG" | sort -t $'\t' -k1,1nr | head -n "$TOP")
}

##
# @brief Measure every folder under a path and print the largest ones.
#
# @param path Folder to scan (default: current folder).
# @param -t Number of folders to print per level (default: 15).
# @param -d Number of levels to print (default: 1).
##
scan_size() {
    PATH_ARG="."
    TOP=15
    DEPTH=1

    while (($#)); do
        case "$1" in
            -h|--help) cli_usage; return 0 ;;
            -t|--top)   TOP="$2"; shift 2 ;;
            -d|--depth) DEPTH="$2"; shift 2 ;;
            -*)         die "unknown option: $1" ;;
            *)          PATH_ARG="$1"; shift ;;
        esac
    done

    [[ -d $PATH_ARG ]] || die "not a directory: $PATH_ARG"
    [[ $TOP =~ ^[0-9]+$ && $DEPTH =~ ^[0-9]+$ ]] || die "-t and -d must be non-negative integers"

    TTY=0
    [[ -t 2 ]] && TTY=1

    TOTAL_START=$(time_ms)
    AGG=$(mktemp) || die "cannot create a temp file"
    trap 'rm -f "$AGG"' EXIT

    # Awk helpers: whole-second clock (srand() returns the previous seed) and time_human.
    export PATH_ARG  # read through ENVIRON: awk -v would mangle backslashes
    AWK_LIB='
    BEGIN { root = ENVIRON["PATH_ARG"] }
    function now_s(  t) { srand(); t = srand(); return t }
    function human(s,  o) {
        o = ""
        if (s >= 86400) o = o int(s / 86400) "d "
        if (s % 86400 >= 3600) o = o int(s % 86400 / 3600) "h "
        if (s % 3600 >= 60) o = o int(s % 3600 / 60) "m "
        if (s % 60 || o == "") o = o (s % 60) "s "
        return substr(o, 1, length(o) - 1)
    }
    function gb(b,  h) { h = int(b / 10737418); return sprintf("%d.%02d GB", int(h / 100), h % 100) }
    '

    # Pass 1: count files so the ETA has a real denominator. Skipped when no progress is drawn.
    TOTAL=0
    (( TTY )) && TOTAL=$(find "$PATH_ARG" -type f -printf '\n' 2>/dev/null | awk \
        -v start="$(( TOTAL_START / 1000 ))" "$AWK_LIB"'
        NR % 1024 == 0 && (t = now_s()) != last {
            last = t
            printf "\r\033[KCounting files in %s | %d found | elapsed %s", root, NR, human(t - start) > "/dev/stderr"
        }
        END { printf "\r\033[K" > "/dev/stderr"; print NR + 0 }')

    # Pass 2: one walk of the whole tree, summing every file into each ancestor folder up to DEPTH.
    # Writes "bytes<TAB>level<TAB>relative/path" per folder. Empty folders are listed with 0 bytes.
    # shortcut: a newline in a path splits its record and drops that file's size; switch to -printf ...\0 with gawk RS="\0" if that matters.
    find "$PATH_ARG" -mindepth 1 \( -type d -printf 'd\t%P\n' \) -o \( -type f -printf '%s\t%P\n' \) 2>/dev/null |
    awk -v tty="$TTY" -v total="$TOTAL" -v depth="$(( DEPTH > 1 ? DEPTH : 1 ))" "$AWK_LIB"'
        BEGIN { start = now_s() }
        {
            tab = index($0, "\t"); if (!tab) next
            f = substr($0, 1, tab - 1); path = substr($0, tab + 1)
            n = split(path, p, "/")
            if (f == "d") { if (n <= depth) sum[path] += 0; next }
            if (f !~ /^[0-9]+$/) next
            done++; bytes += f
            key = ""
            for (i = 1; i < n && i <= depth; i++) { key = key (i > 1 ? "/" : "") p[i]; sum[key] += f }
            if (tty && done % 1024 == 0 && (t = now_s()) != last) {
                last = t; el = t - start
                printf "\r\033[K%s/%s | %s | %d/%d files | elapsed %s | ETA %s (%d%%)", root, p[1], gb(bytes), done, total,
                    human(el), human(int(el * (total > done ? total - done : 0) / done)), total ? int(100 * done / total) : 100 > "/dev/stderr"
            }
        }
        END {
            if (tty) printf "\r\033[K" > "/dev/stderr"
            for (k in sum) printf "%.0f\t%d\t%s\n", sum[k], split(k, p, "/"), k
        }' > "$AGG"

    printf '== %s ==\n' "$PATH_ARG"
    show_largest "" 1
    printf 'Done in %s\n' "$(time_human $(( ($(time_ms) - TOTAL_START) / 1000 )))"
}

cli_init "scan.sh" "0.1.0" "Report the largest folders under a path."
cli_add size "Print the largest folders: [path] [-t top] [-d depth]" scan_size
cli_run "$@"
