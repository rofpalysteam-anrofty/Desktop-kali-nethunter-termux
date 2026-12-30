#!/data/data/com.termux/files/usr/bin/bash
# =====================================================================
#  kali-instan.sh (FINAL PRO EDITION v6.1 - English)
#  Kali NetHunter (FULL) + XFCE (Termux:X11) + Audio + Dual Firefox
#  + VirGL + SDCard/Internal + kali-serve + kali-box + Kali Off
#  + Termux Code OSS remote + Secure Terminal Termux bridge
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
TOTAL=11

KALI_USER="${KALI_USER:-}"
KALI_PASS="${KALI_PASS:-}"
SET_PASS=1
BG_PID=""
WATCH_PID=""
TASK_WATCH_FILE=""
TUX_H=7
THERMAL_PROFILE="${THERMAL_PROFILE:-balanced}"

# ── Modules ─────────────────────────────────────────────────────────────
APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "${APP_DIR}/ui.sh" || exit 1
source "${APP_DIR}/tasks.sh" || exit 1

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

detect_storage() {
    info "${BOLD}Storage Detection:${RST}"
    if [[ -d /sdcard ]]; then
        info "Internal Storage (/sdcard): $(df -h /sdcard 2>/dev/null | awk 'NR==2{print $2 " total, " $4 " free"}')"
    else
        warn "/sdcard not found or not accessible."
    fi
    if [[ -d /storage/emulated/0 ]]; then
        info "Internal (emulated/0): $(df -h /storage/emulated/0 2>/dev/null | awk 'NR==2{print $2 " total, " $4 " free"}')"
    fi
    local ext=""
    if [[ -L "${HOME}/storage/external-1" ]]; then
        ext="$(readlink -f "${HOME}/storage/external-1" 2>/dev/null)"
    fi
    if [[ -z "$ext" || ! -d "$ext" ]]; then
        for p in /storage/[0-9A-Fa-f]*-[0-9A-Fa-f]*; do
            [[ -d "$p" ]] && { ext="$p"; break; }
        done
    fi
    if [[ -n "$ext" && -d "$ext" ]]; then
        info "External SD Card: ${ext} ($(df -h "$ext" 2>/dev/null | awk 'NR==2{print $2 " total, " $4 " free"}'))"
    else
        warn "External SD Card not detected."
    fi
}

finale() {
    local w=$(( COLS - 4 )); (( w > 56 )) && w=56
    local line
    line="$(printf '%*s' "$w" '' | sed 's/ /─/g')"
    confetti 30
    rainbow_anim "KALI NETHUNTER PRO v6.1 IS READY!" 30
    printf '\n'
    tux_draw 0 0 39
    printf '\n'
    printf '%s╭%s╮%s\n' "${FG[39]}" "$line" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "User    : ${KALI_USER}" "${FG[39]}" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "Thermal : ${THERMAL_PROFILE}" "${FG[39]}" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "Audio   : Phone speaker via PulseAudio" "${FG[39]}" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "Firefox : Kali ESR + Standard Clean" "${FG[39]}" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "CodeOSS : Termux Code OSS on Kali desktop" "${FG[39]}" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "Termux  : Live shell bridge (private)" "${FG[39]}" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "Storage : Internal + SD Card + Thunar" "${FG[39]}" "$RST"
    printf '%s│%s %-*s %s│%s\n' "${FG[39]}" "$RST" $(( w - 2 )) "Kali Off: Desktop icon + CLI (trusted)" "${FG[39]}" "$RST"
    printf '%s╰%s╯%s\n\n' "${FG[39]}" "$line" "$RST"
    typewriter "  kali              enter Kali as ${KALI_USER}" 51 0.012
    typewriter "  kali -r           enter as root" 51 0.012
    typewriter "  kali-gui          XFCE desktop (Termux:X11)" 51 0.012
    typewriter "  kali-gui --gpu    XFCE + VirGL hardware acceleration" 51 0.012
    typewriter "  kali-gui --stop   stop GUI + GPU + pulseaudio" 51 0.012
    typewriter "  kali-off          stop desktop + X11 + VirGL + Termux" 51 0.012
    typewriter "  kali-audio --test test phone speaker audio" 51 0.012
    typewriter "  kali-serve        HTTP + Cloudflare Tunnel + Firefox" 51 0.012
    typewriter "  kali-box          post-install menu (Coding/Themes/Thermal/Cyber)" 51 0.012
    typewriter "  vim               text editor" 51 0.012
    printf '\n'
    printf '  %sDesktop Apps & Storage:%s\n' "$BOLD" "$RST"
    printf '  %s- Code OSS (Termux) -> /usr/local/bin/kali-code-oss%s\n' "$DIM" "$RST"
    printf '  %s- Terminal Termux   -> /usr/local/bin/terminal-termux (private socket)%s\n' "$DIM" "$RST"
    printf '  %s- Firefox Kali ESR  -> /usr/local/bin/firefox-kali%s\n' "$DIM" "$RST"
    printf '  %s- Firefox Standard  -> /usr/local/bin/firefox-std%s\n' "$DIM" "$RST"
    printf '  %s- Volume Control (pavucontrol) & Audio Test%s\n' "$DIM" "$RST"
    printf '  %s- Internal Storage: /sdcard or ~/internal%s\n' "$DIM" "$RST"
    printf '  %s- SD Card: /mnt/sdcard_ext or ~/sdcard_ext%s\n' "$DIM" "$RST"
    printf '  %s- Desktop icons: Internal Storage, SD Card, Code OSS, Terminal Termux, Kali Off%s\n' "$DIM" "$RST"
    printf '\n'
}

cleanup() {
    stop_watcher
    if [[ -n "$BG_PID" ]]; then pkill -P "$BG_PID" 2>/dev/null; kill "$BG_PID" 2>/dev/null; fi
    show_cursor
    printf '%s' "$RST"
    return 0
}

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
    TOTAL=11; step_done 11
    finale
}

main() {
    if [[ "${1:-}" == "--demo" ]]; then demo; return 0; fi
    if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then sed -n '2,7p' "${BASH_SOURCE[0]}"; return 0; fi

    init_ui
    mkdir -p "$STATE_DIR"
    repo_setup
    exec 2>>"$LOG_FILE"
    trap cleanup EXIT
    trap 'cleanup; exit 130' INT TERM
    printf '\n=== %s kali-instan ===\n' "$(date '+%F %T')" >> "$LOG_FILE"

    intro
    ask_credentials

    local sdk
    sdk="$(getprop ro.build.version.sdk 2>/dev/null)"
    if [[ "$sdk" =~ ^[0-9]+$ ]] && (( sdk >= 31 )); then
        warn "Android 12+ detected (SDK $sdk). Disable Phantom Process Killer via ADB so GUI does not force close:"
        warn "  adb shell settings put global settings_enable_monitor_phantom_procs false"
        warn "  adb shell device_config put activity_manager max_phantom_processes 2147483647"
    fi

    detect_storage

    printf '\n  %sTakes about 15-40 minutes. Do not close Termux.%s\n' "$DIM" "$RST"

    local installed=0
    [[ -f "${CHROOT}/etc/os-release" ]] && installed=1

    step_header 1 "Checking system"
    must "Checking architecture, storage permission & free space" task_check
    step_done 1

    step_header 2 "Preparing Termux"
    must "Termux: pkg update, upgrade, tools + pulseaudio + virglrenderer + code-oss + socat" task_termux_pkgs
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
    must "Creating kali/kali-gui/kali-off + Code OSS watcher + socat" task_launchers
    must "Setting up user, password, and DNS" task_user
    step_done 5

    step_header 6 "Proot fixes"
    must "Installing bwrap/glycin fixes" task_bwrap
    step_done 6

    step_header 7 "XFCE Desktop + tools + audio + dual Firefox"
    must "Update, upgrade, install XFCE + Thunar + audio + Firefox ESR/Standard + socat" task_desktop
    step_done 7

    step_header 8 "VNC detection & safe removal"
    must "Detect VNC packages and purge safely (keep XFCE)" task_remove_vnc
    step_done 8

    step_header 9 "Thermal optimization + dual Firefox wrappers"
    must "Dynamic taskset profile, compositing off, motd off, Firefox wrappers" task_thermal_optimize
    step_done 9

    step_header 10 "Polishing: storage, audio, Firefox, Code OSS, Terminal Termux, kali-serve, kali-box, Kali Off"
    must "Thunar bookmarks, desktop icons, ownership/trust, audio, Code OSS bridge, Terminal Termux bridge" task_polish
    step_done 10

    step_header 11 "Finishing up"
    must "Cleaning up temporary files" task_finish
    step_done 11

    finale
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi