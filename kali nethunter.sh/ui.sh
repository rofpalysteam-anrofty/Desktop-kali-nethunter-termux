#!/data/data/com.termux/files/usr/bin/bash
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

# ── Tux & Logo ──────────────────────────────────────────────────────────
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
    if (( ! ANIM )); then tux_draw 0 0 39; return 0; fi
    hide_cursor
    color=39
    tux_draw 0 0 "$color"
    for (( i = 1; i <= frames; i++ )); do
        printf '\033[%dA' "$TUX_H"
        blink=0
        if (( i % 8 == 3 || i % 8 == 6 )); then blink=1; fi
        case $(( i % 6 )) in
            0) shift=0 ;; 1) shift=1 ;; 2) shift=2 ;;
            3) shift=2 ;; 4) shift=1 ;; 5) shift=0 ;; *) shift=0 ;;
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
    printf '\n'; matrix_rain 24
    printf '\n'; tux_dance 24
    printf '\n'; logo_reveal
    printf '\n'
    typewriter "  Kali NetHunter - XFCE - Termux:X11" 51 0.022
    typewriter "  Audio, Dual Firefox, SDCard, VirGL, Kali Off, Code OSS, Terminal Termux" 245 0.016
    show_cursor
}

# ── Task runner ─────────────────────────────────────────────────────────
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

diagnose_and_explain() {
    local excerpt="$1" diag="" fix=""
    if grep -qiE 'Unable to locate package|has no installation candidate' <<<"$excerpt"; then
        diag="Package not found in your Kali mirror."
        fix="Switch mirror or run inside Kali: sudo apt update --fix-missing."
    elif grep -qiE 'Could not resolve|Temporary failure in name resolution|Failed to fetch.*http' <<<"$excerpt"; then
        diag="DNS / network issue inside proot."
        fix="Ensure /etc/resolv.conf contains nameserver 1.1.1.1 and 8.8.8.8. Restart Termux if needed."
    elif grep -qiE 'database is locked|dpkg was interrupted|Sub-process /usr/bin/dpkg returned an error' <<<"$excerpt"; then
        diag="Broken/locked dpkg or apt state."
        fix="Enter 'kali -r' and run: dpkg --configure -a && apt-get -f install -y."
    elif grep -qiE 'No space left on device' <<<"$excerpt"; then
        diag="Storage is full."
        fix="Free at least 12 GB and re-run the script."
    elif grep -qiE 'postgresql.*main must not be owned by root|invoke-rc.d.*failed' <<<"$excerpt"; then
        diag="PostgreSQL maintainer script failed inside proot."
        fix="Run inside Kali: dpkg --purge --force-all postgresql-18 postgresql-18-jit && apt-get -f install -y."
    else
        diag="Specific cause not recognized automatically."
        fix="Check ${LOG_FILE} and look for the last 'E:' or 'Error' line."
    fi
    printf '\n  %s╭─ AUTOMATIC DIAGNOSIS ──────────────────────╮%s\n' "${FG[214]}" "$RST"
    printf '  %s│%s %sCause:%s %s\n' "${FG[214]}" "$RST" "$BOLD" "$RST" "$diag"
    printf '  %s│%s %sFix:%s   %s\n' "${FG[214]}" "$RST" "$BOLD" "$RST" "$fix"
    printf '  %s╰────────────────────────────────────────────╯%s\n' "${FG[214]}" "$RST"
}

die_task() {
    local last excerpt
    show_cursor
    last="$(tail_line)"
    excerpt="$(tail -n 40 "$LOG_FILE" 2>/dev/null | sed 's/\x1b\[[0-9;?]*[A-Za-z]//g' | tr -d '\r')"
    printf '\n  %s✘ FAILED.%s Last message:\n' "${FG[196]}" "$RST"
    printf '    %s\n' "$last" | fold -s -w $(( COLS - 6 ))
    diagnose_and_explain "$excerpt"
    printf '\n  Full log : %s\n' "$LOG_FILE"
    printf '  Re-run   : bash "%s" (completed steps will be skipped)\n' "$0"
    printf '  If still failing, send last 40 log lines: tail -n 40 %s\n\n' "$LOG_FILE"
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