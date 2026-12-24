#!/data/data/com.termux/files/usr/bin/bash
# =====================================================================
#  kali-instan.sh
#  Kali NetHunter (FULL) + XFCE desktop via Termux-X11, all-in-one.
#
#  - Uses official Kali NetHunter installer (full image selected automatically)
#  - Custom username & password (prompted at start)
#  - Starts with termux-change-repo, then pkg update && pkg upgrade -y
#  - Inside Kali runs 'apt update' + 'apt full-upgrade' + XFCE install
#  - All proot fixes included:
#      * bwrap/glycin (black screen, missing panel & menu)
#      * DNS (browser "server not found")
#      * Root Terminal Emulator fails to open
#      * ICE/PulseAudio/compositing, noisy autostart entries
#      * policy-rc.d + neutralized postgresql maintainer scripts
#      * auto-switch Kali HTTPS mirror + remove duplicate sources
#  - Animated installation UI with dancing Tux penguin
#
#  Usage:     bash kali-instan.sh
#  Demo only: bash kali-instan.sh --demo
#  No anim:   NO_ANIM=1 bash kali-instan.sh
#  Non-interactive: KALI_USER=kyto KALI_PASS=secret bash kali-instan.sh
# =====================================================================

: "${CHROOT:=${HOME}/kali-arm64}"
: "${STATE_DIR:=${HOME}/.kali-instan}"
: "${LOG_FILE:=${HOME}/kali-instan.log}"
: "${PREFIX:=/data/data/com.termux/files/usr}"

INSTALLER="${HOME}/install-nethunter-termux"
: "${INSTALLER_URL:=https://offs.ec/2MceZWr}"
BASE_URL="https://kali.download/nethunter-images/current/rootfs"
IMG_NAME="kali-nethunter-rootfs-full-arm64.tar.xz"
SHA_NAME="SHA256SUMS"
IMAGE="${HOME}/${IMG_NAME}"
DEFAULT_USER="kyto"
DEFAULT_PASS="123456"
TOTAL=9

KALI_USER="${KALI_USER:-}"
KALI_PASS="${KALI_PASS:-}"
SET_PASS=1
BG_PID=""
WATCH_PID=""
TASK_WATCH_FILE=""
TUX_H=7

# ── Basic UI ────────────────────────────────────────────────────────────
init_ui() {
    COLOR=0; ANIM=0
    [[ -t 1 ]] && COLOR=1
    (( COLOR )) && [[ -z "${NO_ANIM:-}" ]] && ANIM=1

    COLS="$(tput cols 2>/dev/null)"
    [[ "$COLS" =~ ^[0-9]+$ ]] || COLS="${COLUMNS:-46}"
    (( COLS < 34 )) && COLS=34
    (( COLS > 78 )) && COLS=78

    BARW=$(( COLS - 14 )); (( BARW > 28 )) && BARW=28

    FG=(); RST=""; BOLD=""; DIM=""
    local i
    if (( COLOR )); then
        RST=$'\033[0m'; BOLD=$'\033[1m'; DIM=$'\033[2m'
        for i in $(seq 0 255); do FG[i]=$'\033[38;5;'"${i}"m; done
    else
        for i in $(seq 0 255); do FG[i]=""; done
    fi

    SPIN=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
    SPINCOL=(39 45 51 87 123 159 123 87 51 45)
    EQ=(▁ ▂ ▃ ▄ ▅ ▆ ▇ █ ▇ ▆ ▅ ▄ ▃ ▂ ▁ ▁)
    EQCOL=(27 33 39 45 51 87 123 159)
    BARCOL=(27 33 39 45 51 50 49 48 47 46)
    PREV_F=0
}

hide_cursor() { (( ANIM )) && printf '\033[?25l'; return 0; }
show_cursor() { (( ANIM )) && printf '\033[?25h'; return 0; }

info() { printf '  %s•%s %s\n' "${FG[39]}" "$RST" "$*"; }
warn() { printf '  %s!%s %s\n' "${FG[214]}" "$RST" "$*"; echo "[WARN] $*" >> "$LOG_FILE"; }
skip() { printf '  %s↷%s %s %s(skipped)%s\n' "${FG[244]}" "$RST" "$1" "$DIM" "$RST"; }

fmt_time() { printf '%02d:%02d' $(( $1 / 60 )) $(( $1 % 60 )); }

hsize() {
    local b=$1
    if   (( b >= 1073741824 )); then printf '%d.%d GB' $(( b / 1073741824 )) $(( (b * 10 / 1073741824) % 10 ))
    elif (( b >= 1048576 ));    then printf '%d.%d MB' $(( b / 1048576 ))    $(( (b * 10 / 1048576) % 10 ))
    else printf '%d KB' $(( b / 1024 )); fi
}

bar_str() {
    local f=$1 w=$2 i s="" n=${#BARCOL[@]}
    for (( i = 0; i < w; i++ )); do
        if (( i < f )); then s+="${FG[${BARCOL[i * n / w]}]}█"
        else s+="${FG[238]}░"; fi
    done
    printf '%s%s' "$s" "$RST"
}

dl_bar() {
    local pct=$1 w=$2 sh=$3 f i s="" n=${#BARCOL[@]}
    f=$(( pct * w / 100 ))
    for (( i = 0; i < w; i++ )); do
        if (( i < f )); then
            if (( f > 0 && i == sh % (f > 0 ? f : 1) )); then s+="${FG[231]}█"
            else s+="${FG[${BARCOL[i * n / w]}]}█"; fi
        else s+="${FG[238]}░"; fi
    done
    printf '%s%s' "$s" "$RST"
}

typewriter() {
    local t="$1" col="$2" d="${3:-0.02}" i
    if (( ! ANIM )); then printf '%s%s%s\n' "${FG[$col]}" "$t" "$RST"; return 0; fi
    printf '%s' "${FG[$col]}"
    for (( i = 0; i < ${#t}; i++ )); do printf '%s' "${t:i:1}"; sleep "$d"; done
    printf '%s\n' "$RST"
}

rainbow_anim() {
    local t="$1" fr="${2:-24}" f i out
    local pal=(196 202 208 214 220 226 190 154 118 82 46 47 48 49 50 51 45 39 33 27 21 57 93 129 165 201 200 199 198 197)
    local n=${#pal[@]}
    if (( ! ANIM )); then printf '  %s\n' "$t"; return 0; fi
    for (( f = 0; f < fr; f++ )); do
        out=""
        for (( i = 0; i < ${#t}; i++ )); do out+="${FG[${pal[(i + f) % n]}]}${t:i:1}"; done
        printf '\r  %s%s' "$out" "$RST"
        sleep 0.05
    done
    printf '\n'
}

matrix_rain() {
    (( ANIM )) || return 0
    local frames=${1:-28} rows=7 cols=$COLS f r c d out
    local chars='abcdefghijklmnopqrstuvwxyz0123456789@#$%&*+=<>?/'
    local trail=(231 121 46 40 34 28 22)
    local -a drop
    for (( c = 0; c < cols; c++ )); do drop[c]=$(( -(RANDOM % (rows + 6)) )); done
    for (( r = 0; r < rows; r++ )); do printf '\n'; done
    for (( f = 0; f < frames; f++ )); do
        printf '\033[%dA' "$rows"
        out=""
        for (( r = 0; r < rows; r++ )); do
            for (( c = 0; c < cols; c++ )); do
                d=$(( r - drop[c] ))
                if (( d >= 0 && d < 7 )); then
                    out+="${FG[${trail[d]}]}${chars:RANDOM % ${#chars}:1}"
                else
                    out+=" "
                fi
            done
            out+="${RST}"$'\n'
        done
        printf '%s' "$out"
        for (( c = 0; c < cols; c++ )); do
            drop[c]=$(( drop[c] + 1 ))
            if (( drop[c] - 7 > rows )); then drop[c]=$(( -(RANDOM % rows) )); fi
        done
        sleep 0.06
    done
    printf '\033[%dA' "$rows"
    for (( r = 0; r < rows; r++ )); do printf '\033[K\n'; done
    printf '\033[%dA' "$rows"
}

confetti() {
    (( ANIM )) || return 0
    local frames=${1:-30} rows=8 cols=$COLS f r c out
    local pal=(196 202 208 220 226 118 46 51 39 201 165)
    local chs='*+o.#~'
    local -a prow pcol pch
    for (( c = 0; c < cols; c++ )); do prow[c]=-1; done
    for (( r = 0; r < rows; r++ )); do printf '\n'; done
    for (( f = 0; f < frames; f++ )); do
        printf '\033[%dA' "$rows"
        out=""
        for (( r = 0; r < rows; r++ )); do
            for (( c = 0; c < cols; c++ )); do
                if (( prow[c] == r )); then out+="${FG[${pcol[c]}]}${pch[c]}"
                else out+=" "; fi
            done
            out+="${RST}"$'\n'
        done
        printf '%s' "$out"
        for (( c = 0; c < cols; c++ )); do
            if (( prow[c] < 0 )); then
                if (( RANDOM % 9 == 0 )); then
                    prow[c]=0; pcol[c]=${pal[RANDOM % ${#pal[@]}]}; pch[c]=${chs:RANDOM % ${#chs}:1}
                fi
            else
                prow[c]=$(( prow[c] + 1 ))
                (( prow[c] >= rows )) && prow[c]=-1
            fi
        done
        sleep 0.07
    done
    printf '\033[%dA' "$rows"
    for (( r = 0; r < rows; r++ )); do printf '\033[K\n'; done
    printf '\033[%dA' "$rows"
}

# ── Animated Tux penguin (dances, blinks, color cycles) ─────────────────
tux_draw() {
    local shift=$1 blink=$2 color=$3 eye pad
    if (( blink )); then eye='-_-'; else eye='o_o'; fi
    pad="$(printf '%*s' "$shift" '')"
    local l1='     .--.'
    local l2="    |${eye} |"
    local l3='    |:_/ |'
    local l4='   //   \ \'
    local l5='  (|     | )'
    local l6=" /'\\_   _/\`\\"
    local l7=' \___)=(___/'
    local l
    for l in "$l1" "$l2" "$l3" "$l4" "$l5" "$l6" "$l7"; do
        printf '\033[K%s%s%s%s\n' "$pad" "${FG[$color]}" "$l" "$RST"
    done
}

tux_dance() {
    local frames="${1:-24}" i blink shift color
    if (( ! ANIM )); then
        tux_draw 0 0 39
        return 0
    fi
    hide_cursor
    color=39
    tux_draw 0 0 "$color"
    for (( i = 1; i <= frames; i++ )); do
        printf '\033[%dA' "$TUX_H"
        blink=0
        if (( i % 8 == 3 || i % 8 == 6 )); then blink=1; fi
        case $(( i % 6 )) in
            0) shift=0 ;;
            1) shift=1 ;;
            2) shift=2 ;;
            3) shift=2 ;;
            4) shift=1 ;;
            5) shift=0 ;;
            *) shift=0 ;;
        esac
        color=$(( 33 + (i % 4) * 4 ))
        tux_draw "$shift" "$blink" "$color"
        sleep 0.14
    done
    printf '\033[%dA' "$TUX_H"
    tux_draw 0 0 39
    show_cursor
}

LOGO=(
'██╗  ██╗ █████╗ ██╗     ██╗'
'██║ ██╔╝██╔══██╗██║     ██║'
'█████╔╝ ███████║██║     ██║'
'██╔═██╗ ██╔══██║██║     ██║'
'██║  ██╗██║  ██║███████╗██║'
'╚═╝  ╚═╝╚═╝  ╚═╝╚══════╝╚═╝'
)
LGRAD=(27 33 39 45 51 87)
logo_row() { printf '%*s%s%s%s\033[K\n' "$LOGO_PAD" '' "${FG[$2]}" "${LOGO[$1]}" "$RST"; }
logo_reveal() {
    LOGO_PAD=$(( (COLS - 28) / 2 )); (( LOGO_PAD < 0 )) && LOGO_PAD=0
    local i h
    for i in 0 1 2 3 4 5; do logo_row "$i" "${LGRAD[i]}"; sleep 0.07; done
    for h in 0 1 2 3 4 5 4 3 2 1 0; do
        printf '\033[6A'
        for i in 0 1 2 3 4 5; do
            if (( i == h )); then logo_row "$i" 231; else logo_row "$i" "${LGRAD[i]}"; fi
        done
        sleep 0.05
    done
}

intro() {
    if (( ! ANIM )); then printf '\nKali NetHunter - automated installation\n\n'; return 0; fi
    hide_cursor
    printf '\n'
    matrix_rain 24
    printf '\n'
    tux_dance 24
    printf '\n'
    logo_reveal
    printf '\n'
    typewriter "  Kali NetHunter - XFCE - Termux-X11" 51 0.022
    typewriter "  Automated installation, all-in-one" 245 0.016
    show_cursor
}

# ── Task runner with spinner ────────────────────────────────────────────
tail_line() {
    tail -c 400 "$LOG_FILE" 2>/dev/null | tr '\r' '\n' \
        | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' | tr -cd '\12\40-\176' \
        | awk 'NF{l=$0} END{print l}'
}

start_watcher() {
    [[ -n "${TASK_WATCH_DIR:-}" ]] || return 0
    TASK_WATCH_FILE="$(mktemp)"
    (
        while :; do
            du -sm "$TASK_WATCH_DIR" 2>/dev/null | awk '{print $1}' > "${TASK_WATCH_FILE}.n"
            mv -f "${TASK_WATCH_FILE}.n" "$TASK_WATCH_FILE" 2>/dev/null
            sleep 8
        done
    ) &
    WATCH_PID=$!
}

stop_watcher() {
    if [[ -n "$WATCH_PID" ]]; then
        kill "$WATCH_PID" 2>/dev/null
        wait "$WATCH_PID" 2>/dev/null
        WATCH_PID=""
    fi
    if [[ -n "$TASK_WATCH_FILE" ]]; then
        rm -f "$TASK_WATCH_FILE" "${TASK_WATCH_FILE}.n"
        TASK_WATCH_FILE=""
    fi
    return 0
}

run_task() {
    local label="$1"; shift
    local t0=$SECONDS rc=0 i=0 el=0 lastel=-1 k wave="" lbl sub="" tstr="00:00" line1 line2 mb
    printf '\n>>> %s\n' "$label" >> "$LOG_FILE"

    if (( ! ANIM )); then
        printf '  ... %s\n' "$label"
        "$@" </dev/null >>"$LOG_FILE" 2>&1; rc=$?
        if (( rc == 0 )); then printf '  [ok] %s\n' "$label"; else printf '  [FAILED] %s\n' "$label"; fi
        return $rc
    fi

    lbl="${label:0:$(( COLS - 24 ))}"
    "$@" </dev/null >>"$LOG_FILE" 2>&1 &
    BG_PID=$!
    start_watcher
    hide_cursor
    printf '\n\033[1A'

    while kill -0 "$BG_PID" 2>/dev/null; do
        el=$(( SECONDS - t0 ))
        if (( el != lastel )); then tstr="$(fmt_time "$el")"; lastel=$el; fi
        if (( i % 5 == 0 )); then
            if [[ -n "$TASK_WATCH_FILE" && -s "$TASK_WATCH_FILE" ]]; then
                mb="$(<"$TASK_WATCH_FILE")"
                [[ "$mb" =~ ^[0-9]+$ ]] && sub="extracted: $(hsize $(( mb * 1048576 )))" || sub=""
            else
                sub="$(tail_line)"
            fi
            sub="${sub:0:$(( COLS - 8 ))}"
        fi
        wave=""
        for (( k = 0; k < 8; k++ )); do wave+="${FG[${EQCOL[k]}]}${EQ[(i + k * 2) % 16]}"; done
        line1="  ${FG[${SPINCOL[i % 10]}]}${SPIN[i % 10]}${RST} ${BOLD}${lbl}${RST} ${wave}${RST} ${DIM}${tstr}${RST}"
        line2="    ${DIM}${sub}${RST}"
        printf '\r\033[K%s\n\033[K%s\033[1A' "$line1" "$line2"
        sleep 0.1
        (( i++ ))
    done

    wait "$BG_PID"; rc=$?
    BG_PID=""
    stop_watcher
    el=$(( SECONDS - t0 ))
    if (( rc == 0 )); then
        printf '\r\033[K  %s✔%s %s %s(%s)%s\n\033[J' "${FG[46]}" "$RST" "$label" "$DIM" "$(fmt_time "$el")" "$RST"
    else
        printf '\r\033[K  %s✘%s %s%s%s\n\033[J' "${FG[196]}" "$RST" "$BOLD" "$label" "$RST"
    fi
    show_cursor
    return $rc
}

run_download() {
    local label="$1" url="$2" dest="$3"
    local total=0 size=0 i=0 t0=$SECONDS rc=0 attempt pct=0 speed=0 prev=0 prev_t=$SECONDS
    local eta="--:--" lbl line1 line2 line3 sh bw dir
    dir="$(dirname "$dest")"
    printf '\n>>> %s\n' "$label" >> "$LOG_FILE"

    total="$(curl -sIL -m 30 "$url" 2>>"$LOG_FILE" | tr -d '\r' \
        | awk 'tolower($1)=="content-length:"{v=$2} END{print v+0}')"
    [[ "$total" =~ ^[0-9]+$ ]] || total=0
    size=$(stat -c %s "$dest" 2>/dev/null || echo 0)
    if (( total > 0 && size == total )); then skip "$label (file already complete)"; return 0; fi

    if (( ! ANIM )); then
        printf '  ... %s\n' "$label"
        for attempt in 1 2 3 4 5 6; do
            ( cd "$dir" && wget -c -nv "$url" ) </dev/null >>"$LOG_FILE" 2>&1 && { rc=0; break; }
            rc=1; sleep 3
        done
        (( rc == 0 )) && printf '  [ok] %s\n' "$label" || printf '  [FAILED] %s\n' "$label"
        return $rc
    fi

    lbl="${label:0:$(( COLS - 14 ))}"
    bw=$(( COLS - 6 )); (( bw > 40 )) && bw=40
    hide_cursor
    printf '\n\n\033[2A'
    for attempt in 1 2 3 4 5 6; do
        ( cd "$dir" && wget -c -nv "$url" ) </dev/null >>"$LOG_FILE" 2>&1 &
        BG_PID=$!
        while kill -0 "$BG_PID" 2>/dev/null; do
            size=$(stat -c %s "$dest" 2>/dev/null || echo 0)
            if (( SECONDS != prev_t )); then
                speed=$(( (size - prev) / (SECONDS - prev_t) ))
                (( speed < 0 )) && speed=0
                prev=$size; prev_t=$SECONDS
            fi
            if (( total > 0 )); then
                pct=$(( size * 100 / total )); (( pct > 100 )) && pct=100
                if (( speed > 0 )); then eta="$(fmt_time $(( (total - size) / speed )))"; else eta="--:--"; fi
                sh=$i
                line2="  ${FG[244]}▕${RST}$(dl_bar "$pct" "$bw" "$sh")${FG[244]}▏${RST}"
                line3="    ${DIM}$(hsize "$size") / $(hsize "$total")  $(hsize "$speed")/s  eta ${eta}${RST}"
            else
                pct=0
                local pos=$(( i % (2 * bw - 2) )); (( pos >= bw )) && pos=$(( 2 * bw - 2 - pos ))
                local s="" j
                for (( j = 0; j < bw; j++ )); do
                    if (( j == pos )); then s+="${FG[231]}█"; elif (( j == pos - 1 || j == pos + 1 )); then s+="${FG[45]}▓"; else s+="${FG[238]}░"; fi
                done
                line2="  ${FG[244]}▕${RST}${s}${RST}${FG[244]}▏${RST}"
                line3="    ${DIM}$(hsize "$size")  $(hsize "$speed")/s${RST}"
            fi
            line1="  ${FG[${SPINCOL[i % 10]}]}${SPIN[i % 10]}${RST} ${BOLD}${lbl}${RST} ${FG[51]}${pct}%${RST}"
            printf '\r\033[K%s\n\033[K%s\n\033[K%s\033[2A' "$line1" "$line2" "$line3"
            sleep 0.1
            (( i++ ))
        done
        wait "$BG_PID"; rc=$?
        BG_PID=""
        size=$(stat -c %s "$dest" 2>/dev/null || echo 0)
        (( total > 0 && size >= total )) && rc=0
        (( rc == 0 )) && break
        sleep 3
    done

    local el=$(( SECONDS - t0 ))
    if (( rc == 0 )); then
        printf '\r\033[K  %s✔%s %s %s(%s, %s)%s\n\033[J' "${FG[46]}" "$RST" "$label" "$DIM" "$(hsize "$size")" "$(fmt_time "$el")" "$RST"
    else
        printf '\r\033[K  %s✘%s %s%s%s\n\033[J' "${FG[196]}" "$RST" "$BOLD" "$label" "$RST"
    fi
    show_cursor
    return $rc
}

die_task() {
    local last
    show_cursor
    last="$(tail_line)"
    printf '\n  %sFailed.%s Last error:\n' "${FG[196]}" "$RST"
    printf '    %s\n' "$last" | fold -s -w $(( COLS - 6 ))
    printf '\n  Log excerpt:\n'
    tail -n 14 "$LOG_FILE" 2>/dev/null | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' | tr -d '\r' \
        | tr -cd '\12\40-\176' | fold -s -w $(( COLS - 6 )) | sed 's/^/    /'
    printf '\n  Full log : %s\n' "$LOG_FILE"
    printf '  Send the last 40 lines of the log if it still fails:\n'
    printf '    tail -n 40 %s\n' "$LOG_FILE"
    printf '  Re-run the script: completed steps will be skipped.\n\n'
    exit 1
}

must() { run_task "$@" || die_task; }

step_header() {
    printf '\n%s❯ Step %d/%d%s  %s%s%s\n' "${FG[39]}" "$1" "$TOTAL" "$RST" "$BOLD" "$2" "$RST"
}

step_done() {
    local n=$1 to k
    to=$(( n * BARW / TOTAL ))
    if (( ANIM )); then
        for (( k = PREV_F; k <= to; k++ )); do
            printf '\r  %s▕%s%s▏%s %3d%%' "${FG[244]}" "$(bar_str "$k" "$BARW")" "${FG[244]}" "$RST" $(( k * 100 / BARW ))
            sleep 0.02
        done
        printf '\n'
    else
        printf '  [%d/%d]\n' "$n" "$TOTAL"
    fi
    PREV_F=$to
}

# ── Credentials prompt ──────────────────────────────────────────────────
valid_username() { [[ "$1" =~ ^[a-z_][a-z0-9_-]{0,30}$ && "$1" != "root" ]]; }

ask_credentials() {
    local cur def u p p2 input=""
    cur="$(cat "${STATE_DIR}/user" 2>/dev/null)"
    def="${cur:-$DEFAULT_USER}"
    if [[ -t 0 ]]; then input=/dev/stdin
    elif [[ -r /dev/tty ]]; then input=/dev/tty
    fi

    printf '\n%s┌─ Kali Account Setup ───────────────%s\n' "${FG[39]}" "$RST"
    u="$KALI_USER"
    if [[ -z "$u" && -n "$input" ]]; then
        printf '%s│%s %sLowercase letters, numbers, _ or -. Example: kyto%s\n' "${FG[39]}" "$RST" "$DIM" "$RST"
        while :; do
            printf '%s│%s Username %s[Enter = %s]%s: ' "${FG[39]}" "$RST" "$DIM" "$def" "$RST"
            read -r u < "$input" 2>/dev/null || u=""
            u="${u:-$def}"
            if [[ "$u" != "${u,,}" ]]; then
                u="${u,,}"
                printf '%s│%s   %sconverted to lowercase: %s%s\n' "${FG[39]}" "$RST" "$DIM" "$u" "$RST"
            fi
            valid_username "$u" && break
            warn "Invalid username, try again."
        done
    fi
    u="${u:-$def}"; u="${u,,}"
    if ! valid_username "$u"; then
        printf '  Invalid username: %s\n' "$u"; exit 1
    fi

    p=""
    if [[ -n "$KALI_PASS" ]]; then
        p="$KALI_PASS"
    elif [[ -f "${STATE_DIR}/pw_done" && "$(cat "${STATE_DIR}/pw_done" 2>/dev/null)" == "$u" ]]; then
        SET_PASS=0
        printf '%s│%s %sPassword for %s already set previously (unchanged)%s\n' "${FG[39]}" "$RST" "$DIM" "$u" "$RST"
    elif [[ -n "$input" ]]; then
        while :; do
            printf '%s│%s Password %s[Enter = %s]%s: ' "${FG[39]}" "$RST" "$DIM" "$DEFAULT_PASS" "$RST"
            read -rs p < "$input" 2>/dev/null || p=""
            printf '\n'
            if [[ -z "$p" ]]; then p="$DEFAULT_PASS"; break; fi
            printf '%s│%s Repeat password: ' "${FG[39]}" "$RST"
            read -rs p2 < "$input" 2>/dev/null || p2=""
            printf '\n'
            [[ "$p" == "$p2" ]] && break
            warn "Passwords do not match, try again."
        done
    else
        p="$DEFAULT_PASS"
    fi
    printf '%s└────────────────────────────────────%s\n' "${FG[39]}" "$RST"

    if (( SET_PASS )) && [[ "$p" == "$DEFAULT_PASS" ]]; then
        warn "Password ${DEFAULT_PASS} is weak. Change it later with 'passwd' inside Kali."
    fi
    KALI_USER="$u"; KALI_PASS="$p"
    info "User: ${BOLD}${KALI_USER}${RST}"
}

# ── Tasks (run in background, output to log) ────────────────────────────
apt_install() { apt-get install -y -o Dpkg::Options::="--force-confold" "$@"; }
in_kali() { "${PREFIX}/bin/kali" -r "$1"; }

task_check() {
    [[ -d /data/data/com.termux ]] || { echo "Not running in Termux"; return 1; }
    [[ "$(uname -m)" == "aarch64" ]] || { echo "This script is only for arm64 (aarch64)"; return 1; }
    if [[ ! -f "${CHROOT}/etc/os-release" ]]; then
        local avail
        avail=$(df "$HOME" | awk 'NR==2 {print $4}')
        (( avail >= 12000000 )) || { echo "Insufficient free space: need ~12GB, have $(( avail / 1024 ))MB"; return 1; }
    fi
    command -v termux-wake-lock >/dev/null 2>&1 && termux-wake-lock
    return 0
}

task_termux_pkgs() {
    export DEBIAN_FRONTEND=noninteractive
    pkg update -y || echo "pkg update: warning (continuing)"
    pkg upgrade -y -o Dpkg::Options::="--force-confold" || echo "pkg upgrade: warning (continuing)"
    apt_install wget curl proot tar axel xz-utils x11-repo || return 1
    apt-get update || echo "apt update (x11-repo): warning"
    apt_install termux-x11-nightly pulseaudio || return 1
    local ok=0 t
    for t in 1 2 3; do
        if curl -sI -m 30 -o /dev/null "${BASE_URL}/${SHA_NAME}"; then ok=1; break; fi
        sleep 2
    done
    (( ok )) || { echo "Cannot reach Kali server (check internet)"; return 1; }
    return 0
}

task_verify() {
    cd "$HOME" || return 1
    rm -f "$SHA_NAME"
    if ! wget -nv -O "$SHA_NAME" "${BASE_URL}/${SHA_NAME}"; then
        echo "Could not download SHA256SUMS, skipping verification"; return 0
    fi
    local expected_hash actual_hash
    expected_hash="$(awk -v f="$IMG_NAME" '$2==f || $2=="*"f {print $1; exit}' "$SHA_NAME" 2>/dev/null)"
    if [[ -z "$expected_hash" ]]; then
        echo "Entry for ${IMG_NAME} not found in SHA256SUMS, skipping verification"
        return 0
    fi
    actual_hash="$(sha256sum "$IMG_NAME" 2>/dev/null | awk '{print $1}')"
    if [[ "$expected_hash" == "$actual_hash" ]]; then
        echo "SHA256 checksum matches for ${IMG_NAME}"
        return 0
    else
        rm -f "$IMG_NAME"
        echo "SHA256 checksum MISMATCH. File deleted, please re-run the script."
        return 1
    fi
}

task_install_kali() {
    cd "$HOME" || return 1
    wget -nv -O "$INSTALLER" "$INSTALLER_URL" || { echo "Failed to download official installer"; return 1; }
    head -1 "$INSTALLER" | grep -q '^#!' || { echo "Invalid installer file"; return 1; }
    sed -i 's/^[[:space:]]*apt upgrade -y[[:space:]]*$/    :/' "$INSTALLER"
    chmod +x "$INSTALLER"
    rm -rf "${CHROOT:?}"
    printf '1\nn\nn\nn\n' | "$INSTALLER"
    echo "Official installer finished (exit code ${PIPESTATUS[1]})"
    if [[ ! -f "${CHROOT}/etc/os-release" && -f "$IMAGE" ]]; then
        echo "Installer did not produce rootfs. Attempting direct tar extraction..."
        rm -rf "${CHROOT:?}"
        proot --link2symlink tar -xf "$IMAGE" -C "$HOME"
        echo "tar finished (exit code $?; hardlink warnings are usually safe)"
    fi
    [[ -f "${CHROOT}/etc/os-release" ]] || { echo "Rootfs extraction failed"; return 1; }
    return 0
}

task_launchers() {
    mkdir -p "${PREFIX}/bin" "$STATE_DIR"

    cat > "${PREFIX}/bin/kali" << 'LAUNCHER_CLI'
#!/data/data/com.termux/files/usr/bin/bash
CHROOT="${HOME}/kali-arm64"
U="$(cat "${HOME}/.kali-instan/user" 2>/dev/null)"
[[ -n "$U" ]] || U=kali
user="$U"; home="/home/$U"
if [[ "${1:-}" == "-r" || "${1:-}" == "-R" ]]; then user=root; home=/root; shift; fi
[[ -d "${CHROOT}${home}" ]] || mkdir -p "${CHROOT}${home}"
if [[ "$user" == root ]]; then shell=(/bin/bash --login); else shell=(sudo -u "$user" /bin/bash); fi
unset LD_PRELOAD
cmd=(proot --link2symlink -0 -r "$CHROOT"
     -b /dev -b /proc -b "${CHROOT}${home}:/dev/shm"
     -w "$home" /usr/bin/env -i
     HOME="$home"
     PATH=/usr/local/sbin:/usr/local/bin:/bin:/usr/bin:/sbin:/usr/sbin
     TERM="${TERM:-xterm-256color}" LANG=C.UTF-8
     "${shell[@]}")
if (( $# )); then exec "${cmd[@]}" -c "$*"; else exec "${cmd[@]}"; fi
LAUNCHER_CLI

    cat > "${PREFIX}/bin/kali-gui" << 'LAUNCHER_GUI'
#!/data/data/com.termux/files/usr/bin/bash
CHROOT="${HOME}/kali-arm64"
U="$(cat "${HOME}/.kali-instan/user" 2>/dev/null)"
[[ -n "$U" ]] || U=kali
KHOME="/home/${U}"

[[ -f "${CHROOT}/etc/os-release" ]] || { echo "Kali is not installed"; exit 1; }
[[ -d "${CHROOT}${KHOME}" ]] || { echo "Home folder ${KHOME} does not exist"; exit 1; }

mkdir -p "${PREFIX}/tmp/.ICE-unix"; chmod 1777 "${PREFIX}/tmp/.ICE-unix" 2>/dev/null

pulseaudio --check 2>/dev/null || pulseaudio --start --exit-idle-time=-1 2>/dev/null
pactl load-module module-native-protocol-tcp \
    auth-ip-acl=127.0.0.1 auth-anonymous=1 >/dev/null 2>&1 || true

termux-x11 :0 >/dev/null 2>&1 &
sleep 2
am start -n com.termux.x11/com.termux.x11.MainActivity >/dev/null 2>&1 || true
sleep 3

unset LD_PRELOAD
exec proot --link2symlink -0 -r "$CHROOT" \
    -b /dev -b /proc \
    -b "${CHROOT}${KHOME}:/dev/shm" \
    -b "${PREFIX}/tmp:/tmp" \
    -w "$KHOME" \
    /usr/bin/env -i \
    HOME="$KHOME" \
    PATH=/usr/local/sbin:/usr/local/bin:/bin:/usr/bin:/sbin:/usr/sbin \
    TERM="${TERM:-xterm-256color}" LANG=C.UTF-8 \
    sudo -u "$U" /bin/bash -c '
export DISPLAY=:0 PULSE_SERVER=127.0.0.1 MOZ_FAKE_NO_SANDBOX=1
export XDG_RUNTIME_DIR=/tmp/runtime-$(id -un)
mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"
exec dbus-launch --exit-with-session xfce4-session
'
LAUNCHER_GUI

    chmod +x "${PREFIX}/bin/kali" "${PREFIX}/bin/kali-gui"
    [[ -x "${PREFIX}/bin/kali" && -x "${PREFIX}/bin/kali-gui" ]]
}

task_user() {
    local cur="" new="$KALI_USER" tpl pwf uid
    mkdir -p "$STATE_DIR"

    rm -f "${CHROOT}/etc/resolv.conf"
    printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "${CHROOT}/etc/resolv.conf"

    cur="$(cat "${STATE_DIR}/user" 2>/dev/null)"
    if [[ -z "$cur" ]] || ! grep -q "^${cur}:" "${CHROOT}/etc/passwd"; then
        cur="$(awk -F: '$3 >= 1000 && $3 < 60000 {print $1; exit}' "${CHROOT}/etc/passwd")"
    fi
    if [[ -n "$cur" && ! "$cur" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
        echo "Unrecognized existing username: ${cur}"; return 1
    fi

    if [[ -z "$cur" ]]; then
        uid="$(id -u)"
        echo "Creating new user ${new} (uid ${uid})"
        in_kali "useradd -m -u ${uid} -U -s /bin/bash -G sudo,audio,video ${new}" || return 1
    elif [[ "$cur" == "$new" ]]; then
        echo "User ${new} already exists"
    elif grep -q "^${new}:" "${CHROOT}/etc/passwd"; then
        echo "User ${new} already exists (using it)"
    else
        echo "Renaming user ${cur} to ${new}"
        tpl="${CHROOT}/root/.pk_rename.sh"
        cat > "$tpl" << 'RENAME'
#!/bin/sh
set -e
OLD='@OLD@'
NEW='@NEW@'
sed -i "s#^${OLD}:\(.*\):/home/${OLD}:#${NEW}:\1:/home/${NEW}:#" /etc/passwd
sed -i "s/^${OLD}:/${NEW}:/" /etc/shadow
sed -i "s/^${OLD}:/${NEW}:/" /etc/group /etc/gshadow
sed -i -E "s/([:,])${OLD}(,|\$)/\1${NEW}\2/g" /etc/group /etc/gshadow
sed -i "s/^${OLD}:/${NEW}:/" /etc/subuid /etc/subgid 2>/dev/null || true
if [ -d "/home/${OLD}" ] && [ ! -e "/home/${NEW}" ]; then mv "/home/${OLD}" "/home/${NEW}"; fi
rm -f "/etc/sudoers.d/${OLD}"
grep -q "^${NEW}:" /etc/passwd
RENAME
        sed -i "s/@OLD@/${cur}/g; s/@NEW@/${new}/g" "$tpl"
        in_kali "sh /root/.pk_rename.sh"; local rc=$?
        rm -f "$tpl"
        (( rc == 0 )) || { echo "Username rename failed (code ${rc})"; return 1; }
    fi

    local huid hgid
    huid="$(id -u)"; hgid="$(id -g)"
    tpl="${CHROOT}/root/.pk_uid.sh"
    cat > "$tpl" << 'ALIGN'
#!/bin/sh
U='@NEW@'; ID='@UID@'; GD='@GID@'
CUR="$(sed -n "s/^${U}:[^:]*:\([0-9]*\):.*/\1/p" /etc/passwd)"
if [ -n "$CUR" ] && [ "$CUR" != "$ID" ]; then
    sed -i "s/^\(${U}:[^:]*:\)[0-9]*:[0-9]*:/\1${ID}:${GD}:/" /etc/passwd
    sed -i "s/^\(${U}:[^:]*:\)[0-9]*:/\1${GD}:/" /etc/group
    echo "uid/gid for ${U} aligned to ${ID}/${GD}"
fi
ALIGN
    sed -i "s/@NEW@/${new}/g; s/@UID@/${huid}/g; s/@GID@/${hgid}/g" "$tpl"
    in_kali "sh /root/.pk_uid.sh" || echo "uid alignment: warning"
    rm -f "$tpl"

    in_kali "echo '${new} ALL=(ALL:ALL) ALL' > /etc/sudoers.d/${new}; chmod 440 /etc/sudoers.d/${new}" || return 1
    in_kali "chmod +s /usr/bin/sudo /usr/bin/su 2>/dev/null; true"

    if (( SET_PASS )); then
        pwf="${CHROOT}/root/.pk_pw"
        ( umask 077; printf '%s:%s\n' "$new" "$KALI_PASS" > "$pwf" )
        in_kali "chpasswd < /root/.pk_pw"; local rc2=$?
        rm -f "$pwf"
        (( rc2 == 0 )) || { echo "Failed to set password"; return 1; }
        printf '%s\n' "$new" > "${STATE_DIR}/pw_done"
    fi

    printf '%s\n' "$new" > "${STATE_DIR}/user"
    touch "${CHROOT}/root/.hushlogin" "${CHROOT}/home/${new}/.hushlogin" 2>/dev/null
    [[ -d "${CHROOT}/home/${new}" ]] || { echo "Home folder /home/${new} does not exist"; return 1; }
    return 0
}

task_bwrap() {
    local bw="${CHROOT}/usr/bin/bwrap"
    if [[ -f "$bw" && ! -f "${bw}.real" ]]; then mv "$bw" "${bw}.real"; fi
    rm -f "$bw"
    cat > "$bw" << 'STUB'
#!/bin/bash
while (( $# )); do
    case "$1" in
        --) shift; break ;;
        --unshare-*|--share-net|--die-with-parent|--new-session|--clearenv|--as-pid-1|--disable-userns|--assert-userns-disabled)
            shift ;;
        --chdir|--seccomp|--dev|--proc|--tmpfs|--dir|--perms|--size|--uid|--gid|--hostname|--userns|--userns2|--pidns|--lock-file|--sync-fd|--info-fd|--json-status-fd|--block-fd|--userns-block-fd|--cap-add|--cap-drop|--exec-label|--file-label|--unsetenv|--add-seccomp-fd|--remount-ro)
            shift 2 ;;
        --setenv|--bind|--bind-try|--ro-bind|--ro-bind-try|--dev-bind|--dev-bind-try|--symlink|--file|--bind-data|--ro-bind-data|--chmod)
            shift 3 ;;
        -*) shift ;;
        *) break ;;
    esac
done
exec "$@"
STUB
    chmod 755 "$bw"
    [[ -x "$bw" ]]
}

task_desktop() {
    local url mirror="" f

    # 1. Pastikan DNS di dalam Kali benar
    rm -f "${CHROOT}/etc/resolv.conf"
    printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "${CHROOT}/etc/resolv.conf"

    # 2. Cegah service gagal/start di proot (policy-rc.d + init + script postgresql)
    mkdir -p "${CHROOT}/usr/sbin" "${CHROOT}/etc/init.d"
    printf '#!/bin/sh\nexit 101\n' > "${CHROOT}/usr/sbin/policy-rc.d"
    chmod 755 "${CHROOT}/usr/sbin/policy-rc.d"

    if [[ -f "${CHROOT}/etc/init.d/postgresql" ]]; then
        printf '#!/bin/sh\nexit 0\n' > "${CHROOT}/etc/init.d/postgresql"
        chmod 755 "${CHROOT}/etc/init.d/postgresql"
    fi

    for f in "${CHROOT}"/var/lib/dpkg/info/postgresql-*.prerm \
             "${CHROOT}"/var/lib/dpkg/info/postgresql-*.postrm \
             "${CHROOT}"/var/lib/dpkg/info/postgresql-*.preinst \
             "${CHROOT}"/var/lib/dpkg/info/postgresql-*.postinst; do
        [[ -f "$f" ]] || continue
        printf '#!/bin/sh\nexit 0\n' > "$f"
        chmod 755 "$f"
    done

    # 3. Bersihkan sumber repo duplikat & pilih mirror HTTPS yang bisa diakses
    rm -f "${CHROOT}/etc/apt/sources.list.d/kali.sources" \
          "${CHROOT}/etc/apt/sources.list.d/kali.list" \
          "${CHROOT}/etc/apt/sources.list.d/http.kali.org.list" 2>/dev/null || true

    for url in \
        "https://kali.download/kali" \
        "https://mirrors.tuna.tsinghua.edu.cn/kali" \
        "https://mirror.accum.se/kali" \
        "http://http.kali.org/kali"; do
        if curl -fsI -m 10 "${url}/dists/kali-rolling/InRelease" >/dev/null 2>&1; then
            mirror="$url"
            break
        fi
    done
    [[ -n "$mirror" ]] || mirror="https://mirrors.tuna.tsinghua.edu.cn/kali"
    echo "Selected Kali mirror: ${mirror}"
    cat > "${CHROOT}/etc/apt/sources.list" << EOF
deb ${mirror} kali-rolling main contrib non-free non-free-firmware
EOF

    # 4. Sembuhkan status dpkg/apt kalau sebelumnya pernah gagal di tengah jalan
    in_kali "dpkg --configure -a" || true
    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get -f install -y --fix-missing -o Dpkg::Options::=--force-confold" || true

    # 5. Update, full-upgrade, lalu install XFCE
    in_kali "apt-get update" || return 1
    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get full-upgrade -y --fix-missing -o Dpkg::Options::=--force-confold" \
        || echo "apt full-upgrade inside Kali: warning"
    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get install -y --fix-missing -o Dpkg::Options::=--force-confold kali-desktop-xfce dbus-x11" || return 1
    in_kali "command -v xfce4-session" || { echo "xfce4-session not found"; return 1; }
    return 0
}

task_polish() {
    local u h xf as f
    u="$(cat "${STATE_DIR}/user" 2>/dev/null)"; [[ -n "$u" ]] || u="$KALI_USER"
    h="${CHROOT}/home/${u}"
    [[ -d "$h" ]] || { echo "Home folder ${h} does not exist"; return 1; }

    as="${h}/.config/autostart"; mkdir -p "$as"
    for f in nm-applet blueman xfce4-power-manager polkit-mate-authentication-agent-1; do
        printf '[Desktop Entry]\nType=Application\nName=%s\nHidden=true\n' "$f" > "${as}/${f}.desktop"
    done
    rm -rf "${h}/.cache/glycin"

    xf="${h}/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml"
    mkdir -p "$(dirname "$xf")"
    if [[ -f "$xf" ]]; then
        sed -i 's/name="use_compositing" type="bool" value="true"/name="use_compositing" type="bool" value="false"/' "$xf"
    else
        cat > "$xf" << 'XFWM4'
<?xml version="1.1" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="use_compositing" type="bool" value="false"/>
  </property>
</channel>
XFWM4
    fi

    mkdir -p "${CHROOT}/usr/local/bin" "${h}/.local/share/applications"
    cat > "${CHROOT}/usr/local/bin/root-terminal" << 'RT'
#!/bin/sh
if command -v qterminal >/dev/null 2>&1; then exec qterminal -e "sudo -s"; fi
exec xfce4-terminal -e "sudo -s"
RT
    chmod 755 "${CHROOT}/usr/local/bin/root-terminal"
    grep -rl '^Name=Root Terminal Emulator' "${CHROOT}/usr/share/applications" 2>/dev/null | while IFS= read -r f; do
        sed 's|^Exec=.*|Exec=/usr/local/bin/root-terminal|; s|^Terminal=.*|Terminal=false|; /^TryExec=/d' \
            "$f" > "${h}/.local/share/applications/$(basename "$f")"
    done

    return 0
}

task_finish() {
    rm -f "$IMAGE" "${IMAGE}.st" "${HOME}/${SHA_NAME}"
    command -v termux-wake-unlock >/dev/null 2>&1 && termux-wake-unlock
    return 0
}

# ── Start: choose Termux repo mirror ────────────────────────────────────
repo_setup() {
    [[ -n "${SKIP_REPO:-}" ]] && return 0
    command -v termux-change-repo >/dev/null 2>&1 || return 0
    [[ -t 0 && -t 1 ]] || return 0
    local ans=""
    printf '\n%s❯ Start:%s choose Termux repo mirror %s(termux-change-repo)%s\n' "${FG[39]}" "$RST" "$DIM" "$RST"
    printf '  Run now? [Y/n]: '
    read -r ans || ans=""
    case "$ans" in n|N|t|T) return 0 ;; esac
    termux-change-repo || true
    clear 2>/dev/null
    return 0
}

# ── Final summary ───────────────────────────────────────────────────────
finale() {
    local w=$(( COLS - 4 )); (( w > 44 )) && w=44
    local line
    line="$(printf '%*s' "$w" '' | sed 's/ /─/g')"
    confetti 30
    rainbow_anim "KALI NETHUNTER IS READY!" 30
    printf '\n'
    tux_draw 0 0 39
    printf '\n'
    printf '%s╭%s╮%s\n' "${FG[39]}" "$line" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "User : ${KALI_USER}" "${FG[39]}" "$RST"
    printf '%s╰%s╯%s\n\n' "${FG[39]}" "$line" "$RST"
    typewriter "  kali        enter Kali as ${KALI_USER}" 51 0.012
    typewriter "  kali -r     enter as root" 51 0.012
    typewriter "  kali-gui    XFCE desktop (Termux-X11)" 51 0.012
    printf '\n'
    printf '  %sMake sure the Termux:X11 APK is installed.%s\n' "$DIM" "$RST"
    printf '  %sSettings > Apps > Termux > Battery > Unrestricted%s\n' "$DIM" "$RST"
    printf '  %sso Android does not kill Termux in the background.%s\n\n' "$DIM" "$RST"
}

cleanup() {
    stop_watcher
    if [[ -n "$BG_PID" ]]; then pkill -P "$BG_PID" 2>/dev/null; kill "$BG_PID" 2>/dev/null; fi
    show_cursor
    printf '%s' "$RST"
    return 0
}

# ── Demo mode: preview animations without installing ────────────────────
demo_task() { local n; for n in 1 2 3 4 5 6 7 8; do echo "demo log line number $n"; sleep 0.5; done; }

demo() {
    init_ui
    intro
    step_header 1 "Sample step"
    must "Running sample task" demo_task
    step_done 3
    step_header 2 "Another sample step"
    must "Second sample task" demo_task
    step_done 6
    TOTAL=9; step_done 9
    finale
}

# ── Main flow ───────────────────────────────────────────────────────────
main() {
    if [[ "${1:-}" == "--demo" ]]; then demo; return 0; fi
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then sed -n '2,22p' "$0"; return 0; fi

    init_ui
    mkdir -p "$STATE_DIR"
    repo_setup
    exec 2>>"$LOG_FILE"
    trap cleanup EXIT
    trap 'cleanup; exit 130' INT TERM
    printf '\n=== %s kali-instan ===\n' "$(date '+%F %T')" >> "$LOG_FILE"

    intro
    ask_credentials
    printf '\n  %sTakes about 15-40 minutes. Do not close Termux.%s\n' "$DIM" "$RST"

    local installed=0
    [[ -f "${CHROOT}/etc/os-release" ]] && installed=1

    step_header 1 "Checking system"
    must "Checking architecture and free space" task_check
    step_done 1

    step_header 2 "Preparing Termux"
    must "Termux: pkg update, upgrade, install tools" task_termux_pkgs
    step_done 2

    step_header 3 "Downloading Kali image (full)"
    if (( installed )); then
        skip "Image (Kali already installed)"
    else
        run_download "Downloading full image" "${BASE_URL}/${IMG_NAME}" "$IMAGE" || die_task
        must "Verifying SHA256 checksum" task_verify
    fi
    step_done 3

    step_header 4 "Installing Kali NetHunter"
    if (( installed )); then
        skip "Rootfs extraction (already exists)"
    else
        TASK_WATCH_DIR="$CHROOT" must "Extracting rootfs (official installer)" task_install_kali
    fi
    step_done 4

    step_header 5 "Launchers and account"
    must "Creating kali and kali-gui commands" task_launchers
    must "Setting up user, password, and DNS" task_user
    step_done 5

    step_header 6 "Proot fixes"
    must "Installing bwrap/glycin fixes" task_bwrap
    step_done 6

    step_header 7 "XFCE Desktop"
    must "Update, upgrade, install XFCE desktop" task_desktop
    step_done 7

    step_header 8 "Polishing desktop"
    must "Autostart, compositing, Root Terminal" task_polish
    step_done 8

    step_header 9 "Finishing up"
    must "Cleaning up temporary files" task_finish
    step_done 9

    finale
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi
