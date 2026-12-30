#!/data/data/com.termux/files/usr/bin/bash
# ── Credentials ─────────────────────────────────────────────────────────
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
    if ! valid_username "$u"; then printf '  Invalid username: %s\n' "$u"; exit 1; fi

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

# ── Tasks ───────────────────────────────────────────────────────────────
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
    if [[ ! -d "${HOME}/storage" ]]; then
        if command -v termux-setup-storage >/dev/null 2>&1; then
            termux-setup-storage >/dev/null 2>&1 || true
        fi
    fi
    if [[ ! -r /sdcard ]]; then
        echo "WARNING: /sdcard is not readable. Grant Storage permission to Termux."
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
    apt_install termux-x11-nightly pulseaudio socat || return 1
    apt_install virglrenderer-android || echo "virglrenderer: warning"
    apt_install code-oss \
        || { apt_install tur-repo && apt-get update && apt_install code-oss; } \
        || echo "code-oss: warning"
    if [[ ! -d "${HOME}/storage" ]] && command -v termux-setup-storage >/dev/null 2>&1; then
        termux-setup-storage >/dev/null 2>&1 || true
    fi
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
        echo "Entry for ${IMG_NAME} not found in SHA256SUMS, skipping verification"; return 0
    fi
    actual_hash="$(sha256sum "$IMG_NAME" 2>/dev/null | awk '{print $1}')"
    if [[ "$expected_hash" == "$actual_hash" ]]; then
        echo "SHA256 checksum matches for ${IMG_NAME}"; return 0
    else
        rm -f "$IMG_NAME"
        echo "SHA256 checksum MISMATCH. File deleted, please re-run the script."; return 1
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
    # Stop bridge/watcher left over from an older version
    pkill -f "socat TCP-LISTEN:9999" 2>/dev/null || true
    pkill -f "code_oss_watcher.sh" 2>/dev/null || true

    # ── Termux kali-off ─────────────────────────────────────────────────
    cat > "${PREFIX}/bin/kali-off" << 'TERMUX_OFF'
#!/data/data/com.termux/files/usr/bin/bash
# kali-off — stop Kali desktop, Termux:X11, VirGL, PulseAudio and Termux background
echo "[*] Stopping Kali Desktop and all Termux background services..."
echo "[!] Note: This will forcefully close Termux itself as well."

stop_all() {
    local p
    for p in xfce4-session xfwm4 xfdesktop xfce4-panel dbus-launch dbus-daemon \
             termux.x11 termux-x11 com.termux.x11 virgl_test_server pulseaudio \
             "proot.*kali-arm64" "socat UNIX-LISTEN" code_oss_watcher.sh; do
        pkill -9 -f "$p" 2>/dev/null || true
    done
}

stop_all
command -v termux-wake-unlock >/dev/null 2>&1 && termux-wake-unlock 2>/dev/null || true
rm -rf "${PREFIX:-/data/data/com.termux/files/usr}/tmp/.X11-unix"/* 2>/dev/null || true

# Delayed second pass. A subshell keeps the patterns out of its own command line.
( trap '' HUP; sleep 1; stop_all; sleep 0.5; pkill -9 com.termux ) >/dev/null 2>&1 &

echo "[✔] Cleanup signal sent. Kali Off complete."
exit 0
TERMUX_OFF
    chmod +x "${PREFIX}/bin/kali-off"

    # ── Termux kali CLI ────────────────────────────────────────────────
    cat > "${PREFIX}/bin/kali" << 'LAUNCHER_CLI'
#!/data/data/com.termux/files/usr/bin/bash
CHROOT="${HOME}/kali-arm64"
STATE="${HOME}/.kali-instan"
U="$(cat "${STATE}/user" 2>/dev/null)"
[[ -n "$U" ]] || U=kali
user="$U"; home="/home/$U"
if [[ "${1:-}" == "-r" || "${1:-}" == "-R" ]]; then user=root; home=/root; shift; fi
[[ -d "${CHROOT}${home}" ]] || mkdir -p "${CHROOT}${home}"

EXT_SD=""
if [[ -L "${HOME}/storage/external-1" ]]; then
    EXT_SD="$(readlink -f "${HOME}/storage/external-1" 2>/dev/null)"
fi
if [[ -z "$EXT_SD" || ! -d "$EXT_SD" ]]; then
    for p in /storage/[0-9A-Fa-f]*-[0-9A-Fa-f]*; do
        [[ -d "$p" ]] && { EXT_SD="$p"; break; }
    done
fi
if [[ -z "$EXT_SD" || ! -d "$EXT_SD" ]]; then
    for p in /mnt/media_rw/[0-9A-Fa-f]*-[0-9A-Fa-f]*; do
        [[ -d "$p" ]] && { EXT_SD="$p"; break; }
    done
fi

mkdir -p "${CHROOT}/sdcard" "${CHROOT}/mnt/internal" "${CHROOT}/mnt/sdcard_ext" \
         "${CHROOT}/storage/emulated/0" "${CHROOT}/host-bin" "${CHROOT}/host-state" 2>/dev/null || true

if [[ "$user" == root ]]; then shell=(/bin/bash --login); else shell=(sudo -u "$user" /bin/bash); fi
unset LD_PRELOAD

BINDS=(-b /dev -b /proc -b "${CHROOT}${home}:/dev/shm")
[[ -d /sdcard ]] && BINDS+=(-b /sdcard:/sdcard)
[[ -d /storage/emulated/0 ]] && BINDS+=(-b /storage/emulated/0:/storage/emulated/0 -b /storage/emulated/0:/mnt/internal)
[[ -d /storage ]] && BINDS+=(-b /storage:/storage)
[[ -n "$EXT_SD" && -d "$EXT_SD" ]] && BINDS+=(-b "$EXT_SD:/mnt/sdcard_ext")
[[ -d /mnt/media_rw ]] && BINDS+=(-b /mnt/media_rw:/mnt/media_rw)
[[ -d "${STATE}" ]] && BINDS+=(-b "${STATE}:/host-state")
[[ -d "/data/data/com.termux/files/usr/bin" ]] && BINDS+=(-b /data/data/com.termux/files/usr/bin:/host-bin)

cmd=(proot --link2symlink -0 -r "$CHROOT"
     "${BINDS[@]}"
     -w "$home" /usr/bin/env -i
     HOME="$home"
     PATH=/usr/local/sbin:/usr/local/bin:/bin:/usr/bin:/sbin:/usr/sbin
     TERM="${TERM:-xterm-256color}" LANG=C.UTF-8
     PULSE_SERVER=127.0.0.1
     MOZ_FAKE_NO_SANDBOX=1
     "${shell[@]}")
if (( $# )); then exec "${cmd[@]}" -c "$*"; else exec "${cmd[@]}"; fi
LAUNCHER_CLI

    # ── Termux kali-gui ────────────────────────────────────────────────
    cat > "${PREFIX}/bin/kali-gui" << 'LAUNCHER_GUI'
#!/data/data/com.termux/files/usr/bin/bash
CHROOT="${HOME}/kali-arm64"
STATE="${HOME}/.kali-instan"
U="$(cat "${STATE}/user" 2>/dev/null)"
[[ -n "$U" ]] || U=kali
KHOME="/home/${U}"

case "${1:-}" in
    --stop|-s|--kill|-k)
        exec /data/data/com.termux/files/usr/bin/kali-off
        ;;
esac

[[ -f "${CHROOT}/etc/os-release" ]] || { echo "Kali is not installed"; exit 1; }
[[ -d "${CHROOT}${KHOME}" ]] || { echo "Home folder ${KHOME} does not exist"; exit 1; }

pkill -9 -f "termux.x11" 2>/dev/null || true
pkill -9 -f "virgl_test_server" 2>/dev/null || true

mkdir -p "${PREFIX}/tmp/.ICE-unix" "${PREFIX}/tmp" 2>/dev/null
chmod 1777 "${PREFIX}/tmp/.ICE-unix" "${PREFIX}/tmp" 2>/dev/null || true

# ── Audio: Termux PulseAudio → Android speaker ──────────────────────────
pulseaudio --check 2>/dev/null || pulseaudio --start --exit-idle-time=-1 2>/dev/null || true
sleep 1
pactl load-module module-native-protocol-tcp auth-ip-acl=127.0.0.1 auth-anonymous=1 >/dev/null 2>&1 || true
if ! pactl list short sinks 2>/dev/null | grep -q .; then
    for mod in module-sles-sink module-aaudio-sink module-opensles-sink; do
        pactl load-module "$mod" >/dev/null 2>&1 && break
    done
fi
SINK="$(pactl list short sinks 2>/dev/null | awk 'NR==1{print $2}')"
[[ -n "$SINK" ]] && pactl set-default-sink "$SINK" >/dev/null 2>&1 || true

GPU_ENV=""
if [[ "${1:-}" == "--gpu" ]]; then
    if command -v virgl_test_server_android >/dev/null 2>&1; then
        virgl_test_server_android >/dev/null 2>&1 &
        GPU_ENV="export GALLIUM_DRIVER=virpipe MESA_GL_VERSION_OVERRIDE=4.0"
        echo "[⚡] Hardware Acceleration (VirGL) enabled."
    else
        echo "[!] virglrenderer-android is not installed in Termux."
    fi
fi

termux-x11 :0 -ac >/dev/null 2>&1 &
sleep 2
am start -n com.termux.x11/com.termux.x11.MainActivity >/dev/null 2>&1 || true
sleep 3

# ── Start Termux shell bridge (private Unix socket, owner only) ─────────
if command -v socat >/dev/null 2>&1; then
    if ! pgrep -f "socat UNIX-LISTEN" >/dev/null 2>&1; then
        nohup socat "UNIX-LISTEN:${STATE}/termux.sock,fork,mode=600,unlink-early" \
            EXEC:"${PREFIX}/bin/bash -i",pty,stderr,setsid,ctty,sigint,sane >/dev/null 2>&1 &
    fi
fi

# ── Start command watcher (Code OSS + Kali Off) ─────────────────────────
WATCHER="${STATE}/code_oss_watcher.sh"
cat > "$WATCHER" << 'EOF'
#!/data/data/com.termux/files/usr/bin/bash
STATE_DIR="${HOME}/.kali-instan"
TMPDIR="/data/data/com.termux/files/usr/tmp"
mkdir -p "$TMPDIR" 2>/dev/null || true
rm -f "${STATE_DIR}/code_oss_cmd"
while true; do
    if [ -s "${STATE_DIR}/code_oss_cmd" ]; then
        cmd="$(cat "${STATE_DIR}/code_oss_cmd")"
        rm -f "${STATE_DIR}/code_oss_cmd"
        if [ "$cmd" = "off" ]; then
            exec /data/data/com.termux/files/usr/bin/kali-off
        fi
        if [ "$cmd" = "start" ]; then
            CODE_BIN="$(command -v code-oss 2>/dev/null || true)"
            [ -z "$CODE_BIN" ] && CODE_BIN="/data/data/com.termux/files/usr/bin/code-oss"
            DISPLAY=:0 TMPDIR="/data/data/com.termux/files/usr/tmp" nohup "$CODE_BIN" --no-sandbox >/dev/null 2>&1 &
        fi
    fi
    sleep 1
done
EOF
chmod +x "$WATCHER"
if ! pgrep -f "code_oss_watcher.sh" >/dev/null 2>&1; then
    nohup "$WATCHER" >/dev/null 2>&1 &
fi

EXT_SD=""
if [[ -L "${HOME}/storage/external-1" ]]; then
    EXT_SD="$(readlink -f "${HOME}/storage/external-1" 2>/dev/null)"
fi
if [[ -z "$EXT_SD" || ! -d "$EXT_SD" ]]; then
    for p in /storage/[0-9A-Fa-f]*-[0-9A-Fa-f]*; do
        [[ -d "$p" ]] && { EXT_SD="$p"; break; }
    done
fi
if [[ -z "$EXT_SD" || ! -d "$EXT_SD" ]]; then
    for p in /mnt/media_rw/[0-9A-Fa-f]*-[0-9A-Fa-f]*; do
        [[ -d "$p" ]] && { EXT_SD="$p"; break; }
    done
fi

mkdir -p "${CHROOT}/sdcard" "${CHROOT}/mnt/internal" "${CHROOT}/mnt/sdcard_ext" \
         "${CHROOT}/storage/emulated/0" "${CHROOT}/host-bin" "${CHROOT}/host-state" 2>/dev/null || true

BINDS=(-b /dev -b /proc)
[[ -d /sdcard ]] && BINDS+=(-b /sdcard:/sdcard)
[[ -d /storage/emulated/0 ]] && BINDS+=(-b /storage/emulated/0:/storage/emulated/0 -b /storage/emulated/0:/mnt/internal)
[[ -d /storage ]] && BINDS+=(-b /storage:/storage)
[[ -n "$EXT_SD" && -d "$EXT_SD" ]] && BINDS+=(-b "$EXT_SD:/mnt/sdcard_ext")
[[ -d /mnt/media_rw ]] && BINDS+=(-b /mnt/media_rw:/mnt/media_rw)
[[ -d "${STATE}" ]] && BINDS+=(-b "${STATE}:/host-state")
[[ -d "/data/data/com.termux/files/usr/bin" ]] && BINDS+=(-b /data/data/com.termux/files/usr/bin:/host-bin)

unset LD_PRELOAD
exec proot --link2symlink -0 -r "$CHROOT" \
    "${BINDS[@]}" \
    -b "${CHROOT}${KHOME}:/dev/shm" \
    -b "${PREFIX}/tmp:/tmp" \
    -w "$KHOME" \
    /usr/bin/env -i \
    HOME="$KHOME" \
    PATH=/usr/local/sbin:/usr/local/bin:/bin:/usr/bin:/sbin:/usr/sbin \
    TERM="${TERM:-xterm-256color}" LANG=C.UTF-8 \
    sudo -u "$U" /bin/bash -c "
export DISPLAY=:0 PULSE_SERVER=127.0.0.1 PULSE_LATENCY_MSEC=60
export MOZ_FAKE_NO_SANDBOX=1 MOZ_DISABLE_CONTENT_SANDBOX=1 BROWSER=/usr/local/bin/firefox-kali
${GPU_ENV}
export XDG_RUNTIME_DIR=/tmp/runtime-\$(id -un)
mkdir -p \"\$XDG_RUNTIME_DIR\"; chmod 700 \"\$XDG_RUNTIME_DIR\"
exec dbus-launch --exit-with-session xfce4-session
"
LAUNCHER_GUI

    chmod +x "${PREFIX}/bin/kali" "${PREFIX}/bin/kali-gui"
    [[ -x "${PREFIX}/bin/kali" && -x "${PREFIX}/bin/kali-gui" && -x "${PREFIX}/bin/kali-off" ]]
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
    local url mirror="" f cf_arch

    rm -f "${CHROOT}/etc/resolv.conf"
    printf 'nameserver 1.1.1.1\nnameserver 8.8.8.8\n' > "${CHROOT}/etc/resolv.conf"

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

    in_kali "dpkg --configure -a" || true
    in_kali "dpkg --purge --force-all postgresql-18 postgresql-18-jit >/dev/null 2>&1 || true"
    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get -f install -y --fix-missing -o Dpkg::Options::=--force-confold" || true

    in_kali "apt-get update" || return 1
    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get full-upgrade -y --fix-missing -o Dpkg::Options::=--force-confold" \
        || echo "apt full-upgrade inside Kali: warning"

    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get install -y --fix-missing -o Dpkg::Options::=--force-confold kali-desktop-xfce dbus-x11 vim python3 python3-pip curl wget xfce4-terminal qterminal sudo thunar gvfs gvfs-backends xz-utils pulseaudio-utils alsa-utils libasound2-plugins mpv audacious pavucontrol socat" || return 1

    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get install -y --fix-missing -o Dpkg::Options::=--force-confold firefox-esr" \
        || echo "firefox-esr install: warning"

    in_kali "DEBIAN_FRONTEND=noninteractive APT_LISTCHANGES_FRONTEND=none apt-get install -y --fix-missing -o Dpkg::Options::=--force-confold firefox" \
        || echo "firefox (standard) apt package not available, will try official tarball"

    if ! in_kali "[ -x /usr/bin/firefox ] || [ -x /usr/lib/firefox/firefox ] || [ -x /opt/firefox-std/firefox ]"; then
        in_kali "mkdir -p /opt/firefox-std && (curl -fsSL 'https://download.mozilla.org/?product=firefox-latest-ssl&os=linux64-aarch64&lang=en-US' -o /tmp/firefox.tar.xz || curl -fsSL 'https://download.mozilla.org/?product=firefox-latest-ssl&os=linux-aarch64&lang=en-US' -o /tmp/firefox.tar.xz) && tar -xf /tmp/firefox.tar.xz -C /opt/firefox-std --strip-components=1 && rm -f /tmp/firefox.tar.xz" \
            || echo "firefox standard tarball: warning"
    fi

    cf_arch="arm64"
    case "$(uname -m)" in
        x86_64|amd64) cf_arch="amd64" ;;
        aarch64|arm64) cf_arch="arm64" ;;
        armv7l|armhf) cf_arch="armhf" ;;
    esac
    echo "Installing cloudflared static binary (${cf_arch})..."
    in_kali "curl -fsSL -o /usr/local/bin/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${cf_arch}" \
        || in_kali "wget -qO /usr/local/bin/cloudflared https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${cf_arch}" \
        || echo "cloudflared download: warning"
    in_kali "chmod +x /usr/local/bin/cloudflared && ln -sf /usr/local/bin/cloudflared /usr/bin/cloudflared"
    in_kali "cloudflared --version" || echo "cloudflared: warning (kali-serve will retry)"

    in_kali "command -v xfce4-session" || { echo "xfce4-session not found"; return 1; }
    return 0
}

task_remove_vnc() {
    local tpl="${CHROOT}/root/.pk_novnc.sh"
    cat > "$tpl" << 'NOVNC'
#!/bin/sh
set +e
echo "=== VNC detection & cleanup ==="

pkill -9 -f '[X]vnc' 2>/dev/null
pkill -9 -f 'vncserver' 2>/dev/null
pkill -9 -f 'x11vnc' 2>/dev/null

mkdir -p /usr/sbin
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d
chmod 755 /usr/sbin/policy-rc.d

VNC_PKGS="$(dpkg-query -W -f='${Package}\n' 2>/dev/null \
    | grep -iE '^(kali-tigervnc|tigervnc-|tigervnc$|tightvnc|x11vnc|vnc4server|realvnc|kasmvnc|novnc$|websockify$|nh-vnc|nethunter-vnc)' \
    | sort -u | tr '\n' ' ')"

if [ -z "$VNC_PKGS" ]; then
    echo "No VNC packages installed. Nothing to remove."
else
    echo "Detected VNC packages: $VNC_PKGS"
    apt-mark manual kali-desktop-xfce xfce4-session xfce4-panel xfwm4 xfdesktop4 dbus-x11 2>/dev/null || true

    for p in $VNC_PKGS; do
        for ext in prerm postrm preinst postinst; do
            f="/var/lib/dpkg/info/${p}.${ext}"
            if [ -f "$f" ]; then
                printf '#!/bin/sh\nexit 0\n' > "$f"
                chmod 755 "$f"
            fi
        done
    done

    DEBIAN_FRONTEND=noninteractive apt-get purge -y $VNC_PKGS 2>&1 \
        || dpkg --purge --force-all $VNC_PKGS 2>&1 \
        || true

    rm -f /usr/bin/vncserver /usr/bin/Xvnc /usr/bin/x0vncserver /usr/bin/x11vnc \
          /usr/bin/tightvncserver /usr/bin/kasmvncserver /usr/bin/novnc_proxy \
          /usr/local/bin/vncserver /usr/local/bin/start-vnc /usr/local/bin/nh-vnc 2>/dev/null
    rm -rf /root/.vnc /home/*/.vnc 2>/dev/null
    find /etc/xdg/autostart /home/*/.config/autostart -maxdepth 1 -iname '*vnc*' -delete 2>/dev/null
    rm -f /tmp/.X11-unix/X1 /tmp/.X11-unix/X1-lock \
          /tmp/.X11-unix/X2 /tmp/.X11-unix/X2-lock \
          /tmp/.X11-unix/X3 /tmp/.X11-unix/X3-lock 2>/dev/null
fi

dpkg --configure -a >/dev/null 2>&1 || true
echo "=== VNC cleanup done ==="
NOVNC
    chmod 755 "$tpl"
    in_kali "sh /root/.pk_novnc.sh"
    local rc=$?
    rm -f "$tpl"
    return $rc
}

task_thermal_optimize() {
    local u h as xf
    u="$(cat "${STATE_DIR}/user" 2>/dev/null)"; [[ -n "$u" ]] || u="$KALI_USER"
    h="${CHROOT}/home/${u}"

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
    <property name="workspace_count" type="int" value="1"/>
  </property>
</channel>
XFWM4
    fi

    in_kali "rm -f /etc/update-motd.d/* 2>/dev/null || true"
    in_kali "sed -i '/neofetch/d' /etc/bash.bashrc /etc/zsh/zshrc 2>/dev/null || true"

    mkdir -p "${STATE_DIR}" "${CHROOT}/etc" "${CHROOT}/usr/local/bin"
    printf '%s\n' "$THERMAL_PROFILE" > "${STATE_DIR}/thermal_profile"
    printf '%s\n' "$THERMAL_PROFILE" > "${CHROOT}/etc/kali-thermal-profile"
    chmod 644 "${CHROOT}/etc/kali-thermal-profile"

    cat > "${CHROOT}/usr/local/bin/firefox-launch" << 'FFLAUNCH'
#!/bin/sh
KIND="${1:-esr}"
[ $# -gt 0 ] && shift
export MOZ_FAKE_NO_SANDBOX=1
export MOZ_DISABLE_CONTENT_SANDBOX=1

PROF="$(cat /etc/kali-thermal-profile 2>/dev/null || echo balanced)"
CORES="$(nproc 2>/dev/null || echo 4)"
TASKSET=""
if [ "$PROF" = "powersave" ]; then
    if [ "$CORES" -ge 4 ]; then TASKSET="taskset -c 0-3"; else TASKSET="taskset -c 0-1"; fi
elif [ "$PROF" = "performance" ]; then
    if [ "$CORES" -ge 8 ]; then TASKSET="taskset -c 4-7"
    elif [ "$CORES" -ge 6 ]; then TASKSET="taskset -c 4-5"
    fi
fi

BIN=""
if [ "$KIND" = "std" ]; then
    [ -x /opt/firefox-std/firefox ] && BIN="/opt/firefox-std/firefox"
    [ -z "$BIN" ] && [ -x /usr/lib/firefox/firefox ] && BIN="/usr/lib/firefox/firefox"
    [ -z "$BIN" ] && [ -x /usr/bin/firefox ] && BIN="/usr/bin/firefox"
    PROFILE="$HOME/.mozilla/firefox-std-profile"
else
    [ -x /usr/bin/firefox-esr ] && BIN="/usr/bin/firefox-esr"
    [ -z "$BIN" ] && [ -x /usr/lib/firefox-esr/firefox-esr ] && BIN="/usr/lib/firefox-esr/firefox-esr"
    PROFILE="$HOME/.mozilla/kali-esr-profile"
fi

if [ -z "$BIN" ]; then
    echo "Firefox ($KIND) is not installed." >&2
    exit 1
fi
mkdir -p "$PROFILE"
# Android may forbid CPU pinning; fall back to no pinning
$TASKSET true 2>/dev/null || TASKSET=""
exec $TASKSET "$BIN" --no-sandbox --disable-gpu --no-remote --profile "$PROFILE" "$@"
FFLAUNCH
    chmod 755 "${CHROOT}/usr/local/bin/firefox-launch"

    cat > "${CHROOT}/usr/local/bin/firefox-kali" << 'FFKALI'
#!/bin/sh
exec /usr/local/bin/firefox-launch esr "$@"
FFKALI
    chmod 755 "${CHROOT}/usr/local/bin/firefox-kali"

    cat > "${CHROOT}/usr/local/bin/firefox-std" << 'FFSTD'
#!/bin/sh
exec /usr/local/bin/firefox-launch std "$@"
FFSTD
    chmod 755 "${CHROOT}/usr/local/bin/firefox-std"

    cat > "${CHROOT}/usr/local/bin/firefox" << 'FFDEFAULT'
#!/bin/sh
exec /usr/local/bin/firefox-launch esr "$@"
FFDEFAULT
    chmod 755 "${CHROOT}/usr/local/bin/firefox"

    cat > "${CHROOT}/etc/rc.local.thermal" << 'GOV'
#!/bin/sh
for g in /sys/devices/system/cpu/cpu*/cpufreq/scaling_governor; do
    [ -w "$g" ] && echo schedutil > "$g" 2>/dev/null || true
done
exit 0
GOV
    chmod 755 "${CHROOT}/etc/rc.local.thermal"

    in_kali "apt-get install -y --no-install-recommends mesa-vulkan-drivers vulkan-tools 2>/dev/null || true"
    return 0
}

task_polish() {
    local u h
    u="$(cat "${STATE_DIR}/user" 2>/dev/null)"; [[ -n "$u" ]] || u="$KALI_USER"
    h="${CHROOT}/home/${u}"
    [[ -d "$h" ]] || { echo "Home folder ${h} does not exist"; return 1; }

    mkdir -p "${CHROOT}/usr/local/bin" "${CHROOT}/usr/bin" "${CHROOT}/usr/share/applications" "${h}/.local/share/applications"
    mkdir -p "${CHROOT}/sdcard" "${CHROOT}/mnt/internal" "${CHROOT}/mnt/sdcard_ext" \
             "${CHROOT}/storage/emulated/0" "${CHROOT}/host-bin" "${CHROOT}/host-state" \
             "${h}/Desktop" "${h}/.config/gtk-3.0"

    ln -sfn /sdcard "${h}/sdcard"
    ln -sfn /mnt/internal "${h}/internal"
    ln -sfn /mnt/sdcard_ext "${h}/sdcard_ext"

    cat > "${h}/.config/gtk-3.0/bookmarks" << EOF
file:///sdcard Internal Storage
file:///mnt/internal Internal (emulated/0)
file:///mnt/sdcard_ext SD Card
file:///home/${u} Home
EOF
    cp -f "${h}/.config/gtk-3.0/bookmarks" "${h}/.gtk-bookmarks" 2>/dev/null || true

    cat > "${h}/Desktop/internal-storage.desktop" << 'DSK1'
[Desktop Entry]
Version=1.0
Type=Link
Name=Internal Storage
Comment=Access /sdcard and /storage/emulated/0
Icon=folder
URL=file:///sdcard
DSK1
    chmod 755 "${h}/Desktop/internal-storage.desktop"

    cat > "${h}/Desktop/sdcard-ext.desktop" << 'DSK2'
[Desktop Entry]
Version=1.0
Type=Link
Name=SD Card
Comment=Access external SD card (/mnt/sdcard_ext)
Icon=removable-media
URL=file:///mnt/sdcard_ext
DSK2
    chmod 755 "${h}/Desktop/sdcard-ext.desktop"

    cat > "${CHROOT}/etc/asound.conf" << 'ASOUND'
pcm.!default { type pulse }
ctl.!default { type pulse }
ASOUND
    cp -f "${CHROOT}/etc/asound.conf" "${h}/.asoundrc"

    # ── Kali Code OSS bridge ────────────────────────────────────────────
    cat > "${CHROOT}/usr/local/bin/kali-code-oss" << 'KALICODEOSS'
#!/bin/sh
if [ -d /host-state ]; then
    echo "start" > /host-state/code_oss_cmd
else
    echo "Error: /host-state not mounted" >&2
    exit 1
fi
KALICODEOSS
    chmod 755 "${CHROOT}/usr/local/bin/kali-code-oss"
    ln -sf /usr/local/bin/kali-code-oss "${CHROOT}/usr/bin/kali-code-oss"

    # ── Terminal Termux bridge (raw mode for smooth arrows/Tab/Ctrl+C) ──
    cat > "${CHROOT}/usr/local/bin/terminal-termux" << 'TERMTERMUX'
#!/bin/sh
if command -v socat >/dev/null 2>&1; then
    exec xfce4-terminal -e "socat -,raw,echo=0 UNIX-CONNECT:/host-state/termux.sock"
else
    echo "socat not found in Kali." >&2
    exit 1
fi
TERMTERMUX
    chmod 755 "${CHROOT}/usr/local/bin/terminal-termux"
    ln -sf /usr/local/bin/terminal-termux "${CHROOT}/usr/bin/terminal-termux"

    cat > "${h}/Desktop/code-oss.desktop" << 'DSKCODE'
[Desktop Entry]
Version=1.0
Type=Application
Name=Code OSS (Termux)
Comment=Launch Termux Code OSS on Kali desktop
Exec=/usr/local/bin/kali-code-oss
Icon=code-oss
Terminal=false
Categories=Development;IDE;
StartupNotify=false
DSKCODE
    chmod 755 "${h}/Desktop/code-oss.desktop"
    cp -f "${h}/Desktop/code-oss.desktop" "${CHROOT}/usr/share/applications/code-oss.desktop" 2>/dev/null || true
    chmod 755 "${CHROOT}/usr/share/applications/code-oss.desktop" 2>/dev/null || true
    cp -f "${h}/Desktop/code-oss.desktop" "${h}/.local/share/applications/code-oss.desktop" 2>/dev/null || true

    cat > "${h}/Desktop/terminal-termux.desktop" << 'DSKTERM'
[Desktop Entry]
Version=1.0
Type=Application
Name=Terminal Termux
Comment=Live Termux shell inside Kali desktop
Exec=/usr/local/bin/terminal-termux
Icon=utilities-terminal
Terminal=false
Categories=System;TerminalEmulator;
StartupNotify=false
DSKTERM
    chmod 755 "${h}/Desktop/terminal-termux.desktop"
    cp -f "${h}/Desktop/terminal-termux.desktop" "${CHROOT}/usr/share/applications/terminal-termux.desktop" 2>/dev/null || true
    chmod 755 "${CHROOT}/usr/share/applications/terminal-termux.desktop" 2>/dev/null || true
    cp -f "${h}/Desktop/terminal-termux.desktop" "${h}/.local/share/applications/terminal-termux.desktop" 2>/dev/null || true

    cat > "${CHROOT}/usr/local/bin/kali-off" << 'KALI_OFF_IN'
#!/bin/sh
# The Termux-side watcher runs kali-off (Termux bash cannot run inside proot)
if [ -d /host-state ]; then
    echo "off" > /host-state/code_oss_cmd
    echo "If the desktop stays open, run kali-off in Termux."
    exit 0
fi
pkill -9 -f "xfce4-session" 2>/dev/null || true
pkill -9 -f "xfwm4" 2>/dev/null || true
pkill -9 -f "xfdesktop" 2>/dev/null || true
pkill -9 -f "xfce4-panel" 2>/dev/null || true
pkill -9 -f "dbus-launch" 2>/dev/null || true
pkill -9 -f "termux.x11" 2>/dev/null || true
pkill -9 -f "virgl_test_server" 2>/dev/null || true
pkill -9 -f "pulseaudio" 2>/dev/null || true
exit 0
KALI_OFF_IN
    chmod 755 "${CHROOT}/usr/local/bin/kali-off"
    ln -sf /usr/local/bin/kali-off "${CHROOT}/usr/bin/kali-off"

    cat > "${h}/Desktop/kali-off.desktop" << 'DSKOFF'
[Desktop Entry]
Version=1.0
Type=Application
Name=Kali Off
Comment=Stop Kali desktop, Termux:X11, VirGL, PulseAudio and Termux background
Exec=/usr/local/bin/kali-off
Icon=system-shutdown
Terminal=false
Categories=System;Settings;
StartupNotify=false
DSKOFF
    chmod 755 "${h}/Desktop/kali-off.desktop"
    cp -f "${h}/Desktop/kali-off.desktop" "${CHROOT}/usr/share/applications/kali-off.desktop" 2>/dev/null || true
    chmod 755 "${CHROOT}/usr/share/applications/kali-off.desktop" 2>/dev/null || true

    cat > "${CHROOT}/usr/local/bin/kali-audio" << 'KALIAUDIO'
#!/bin/sh
export PULSE_SERVER="${PULSE_SERVER:-127.0.0.1}"
case "${1:-}" in
    --test|-t)
        python3 - <<'PY'
import wave, struct, math, tempfile, os, subprocess
sr=44100; dur=1.5; f=440
path=tempfile.mktemp(suffix='.wav')
with wave.open(path,'w') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
    for i in range(int(sr*dur)):
        v=int(32767*0.5*math.sin(2*math.pi*f*i/sr))
        w.writeframes(struct.pack('<h', v))
subprocess.run(['paplay', path])
os.remove(path)
PY
        ;;
    --info|-i)
        pactl info 2>&1 | head -n 10
        echo "--- sinks ---"
        pactl list short sinks 2>&1
        ;;
    *)
        echo "Usage: kali-audio [--info|-i] [--test|-t]"
        ;;
esac
KALIAUDIO
    chmod 755 "${CHROOT}/usr/local/bin/kali-audio"
    ln -sf /usr/local/bin/kali-audio "${CHROOT}/usr/bin/kali-audio"

    cat > "${CHROOT}/usr/share/applications/kali-audio-test.desktop" << 'AUDTEST'
[Desktop Entry]
Version=1.0
Type=Application
Name=Audio Test (Speaker)
Comment=Play a test tone through the phone speaker
Exec=/usr/local/bin/kali-audio --test
Icon=audio-volume-high
Terminal=false
Categories=AudioVideo;Audio;
AUDTEST
    chmod 755 "${CHROOT}/usr/share/applications/kali-audio-test.desktop"

    cat > "${CHROOT}/usr/share/applications/pavucontrol.desktop" << 'PAV'
[Desktop Entry]
Version=1.0
Type=Application
Name=Volume Control
Comment=Adjust PulseAudio volume and devices
Exec=pavucontrol
Icon=multimedia-volume-control
Terminal=false
Categories=AudioVideo;Audio;
PAV
    chmod 755 "${CHROOT}/usr/share/applications/pavucontrol.desktop"

    cat > "${CHROOT}/usr/share/applications/firefox-kali.desktop" << 'FFKALID'
[Desktop Entry]
Version=1.0
Type=Application
Name=Firefox Kali ESR
Comment=Kali/Debian Firefox ESR with dedicated profile
Exec=/usr/local/bin/firefox-kali %u
Icon=firefox-esr
Terminal=false
Categories=Network;WebBrowser;
MimeType=text/html;text/xml;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;
FFKALID
    chmod 755 "${CHROOT}/usr/share/applications/firefox-kali.desktop"

    cat > "${CHROOT}/usr/share/applications/firefox-std.desktop" << 'FFSTDD'
[Desktop Entry]
Version=1.0
Type=Application
Name=Firefox Standard Clean
Comment=Standard Firefox with clean factory profile
Exec=/usr/local/bin/firefox-std %u
Icon=firefox
Terminal=false
Categories=Network;WebBrowser;
MimeType=text/html;text/xml;application/xhtml+xml;x-scheme-handler/http;x-scheme-handler/https;
FFSTDD
    chmod 755 "${CHROOT}/usr/share/applications/firefox-std.desktop"

    cp -f "${CHROOT}/usr/share/applications/firefox-kali.desktop" "${h}/.local/share/applications/" 2>/dev/null || true
    cp -f "${CHROOT}/usr/share/applications/firefox-std.desktop" "${h}/.local/share/applications/" 2>/dev/null || true
    cp -f "${CHROOT}/usr/share/applications/kali-audio-test.desktop" "${h}/Desktop/audio-test.desktop" 2>/dev/null || true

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

    mkdir -p "${h}/.config"
    cat > "${h}/.config/mimeapps.list" << 'MIME'
[Default Applications]
x-scheme-handler/http=firefox-kali.desktop
x-scheme-handler/https=firefox-kali.desktop
text/html=firefox-kali.desktop
inode/directory=thunar.desktop
MIME

    in_kali "chown -R ${u}:${u} /home/${u}/Desktop /home/${u}/.config /home/${u}/.local /home/${u}/.mozilla /home/${u}/.asoundrc 2>/dev/null || true"
    in_kali "sudo -u ${u} bash -c 'for f in /home/${u}/Desktop/*.desktop; do [ -f \"\$f\" ] && chmod 755 \"\$f\" && gio set \"\$f\" metadata::trusted true 2>/dev/null || true; done'"

    cat > "${CHROOT}/usr/local/bin/kali-serve" << 'KALISERVE'
#!/usr/bin/env bash
C='\033[96m'; M='\033[95m'; G='\033[92m'; Y='\033[93m'; R='\033[91m'; B='\033[1m'; RESET='\033[0m'
need() { command -v "$1" >/dev/null 2>&1; }

install_cloudflared() {
    local arch tmp
    arch="$(uname -m)"
    case "$arch" in aarch64|arm64) arch="arm64" ;; x86_64|amd64) arch="amd64" ;; armv7l|armhf) arch="armhf" ;; *) arch="arm64" ;; esac
    tmp="$(mktemp -d)"
    if curl -fsSL -o "$tmp/cloudflared" "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-${arch}"; then
        chmod +x "$tmp/cloudflared"
        sudo mkdir -p /usr/local/bin
        sudo mv "$tmp/cloudflared" /usr/local/bin/cloudflared 2>/dev/null || mv "$tmp/cloudflared" "$HOME/.local/bin/cloudflared" 2>/dev/null
        sudo ln -sf /usr/local/bin/cloudflared /usr/bin/cloudflared 2>/dev/null || true
    fi
    rm -rf "$tmp"
}
if ! need cloudflared; then [[ -x /usr/local/bin/cloudflared ]] && export PATH="/usr/local/bin:$PATH"; fi
if ! need cloudflared; then install_cloudflared; fi
if ! need cloudflared; then echo -e "${R}[!] cloudflared not found.${RESET}"; exit 1; fi

DIR="${1:-$PWD}"
if [[ ! -d "$DIR" ]]; then echo -e "${R}[!] Folder not found: $DIR${RESET}"; exit 1; fi
DIR="$(cd "$DIR" && pwd)"
PORT="$(python3 -c 'import socket; s=socket.socket(); s.bind(("",0)); print(s.getsockname()[1]); s.close()' 2>/dev/null)"
[[ -z "$PORT" ]] && PORT=$(( 8000 + RANDOM % 1000 ))

clear 2>/dev/null || true
echo -e "${C}==================================================${RESET}"
echo -e "${M}       █▀▀ ▀▄▀ ▄▀█ █▀▄▀█   █▀▀ ▀▄▀ █▀▀${RESET}"
echo -e "${M}       ██▄ █░█ █▀█ █░▀░█   ██▄ █░█ ██▄${RESET}"
echo -e "${C}==================================================${RESET}"
echo -e "${Y}[*] Folder Location : ${G}${DIR}${RESET}"
echo -e "${Y}[*] Local Server    : ${G}http://localhost:${PORT}${RESET}"
echo -e "${Y}[*] Connecting to Cloudflare Tunnel...${RESET}"

if need python3; then python3 -m http.server "$PORT" --bind 127.0.0.1 --directory "$DIR" >/dev/null 2>&1 & HTTP_PID=$!
elif need php; then ( cd "$DIR" && exec php -S "127.0.0.1:${PORT}" ) >/dev/null 2>&1 & HTTP_PID=$!
else echo -e "${R}[!] Need python3 or php.${RESET}"; exit 1; fi

TUNNEL_LOG="$(mktemp)"
cloudflared tunnel --url "http://127.0.0.1:${PORT}" --no-autoupdate >"$TUNNEL_LOG" 2>&1 & CF_PID=$!
cleanup() { echo; echo -e "${R}[!] Stopping server and tunnel...${RESET}"; kill "$CF_PID" "$HTTP_PID" 2>/dev/null; rm -f "$TUNNEL_LOG"; exit 0; }
trap cleanup INT TERM

URL=""
for _ in $(seq 1 90); do URL="$(grep -oE 'https://[a-zA-Z0-9-]+\.trycloudflare\.com' "$TUNNEL_LOG" | head -n1)"; [[ -n "$URL" ]] && break; sleep 1; done
if [[ -z "$URL" ]]; then echo -e "${R}[!] Failed to get Cloudflare link.${RESET}"; sed -n '1,20p' "$TUNNEL_LOG" | sed 's/^/    /'; cleanup; fi

print_clickable() { printf '\033]8;;%s\033\\%s\033]8;;\033\\\n' "$1" "$1"; }
echo -e "${G}==================================================${RESET}"
echo -e "${C}  🚀 YOUR WEB LINK IS READY:${RESET}"
echo; printf "  ${B}${M}"; print_clickable "$URL"; printf "${RESET}"; echo
echo -e "${G}==================================================${RESET}"
echo -e "${Y}[*] Click link -> Firefox opens. (CTRL+click if needed)${RESET}"

open_browser() {
    local url="$1"
    export MOZ_FAKE_NO_SANDBOX=1 MOZ_DISABLE_CONTENT_SANDBOX=1
    if [[ -n "${DISPLAY:-}" || -n "${WAYLAND_DISPLAY:-}" ]]; then
        for b in /usr/local/bin/firefox-kali firefox-esr firefox x-www-browser; do
            if need "$b" || [[ -x "$b" ]]; then nohup "$b" "$url" >/dev/null 2>&1 & return 0; fi
        done
        if need xdg-open; then nohup xdg-open "$url" >/dev/null 2>&1 & return 0; fi
    fi
    if [[ -x /data/data/com.termux/files/usr/bin/termux-open-url ]]; then nohup /data/data/com.termux/files/usr/bin/termux-open-url "$url" >/dev/null 2>&1 & return 0; fi
    return 1
}
if open_browser "$URL"; then echo -e "${Y}[*] Browser opened automatically.${RESET}"; fi
echo -e "${Y}[*] Press CTRL+C to stop server + tunnel.${RESET}"
wait "$CF_PID"
cleanup
KALISERVE
    chmod 755 "${CHROOT}/usr/local/bin/kali-serve"
    ln -sf /usr/local/bin/kali-serve "${CHROOT}/usr/bin/kali-serve"

    cat > "${CHROOT}/usr/local/bin/kali-box" << 'KALIBOX'
#!/usr/bin/env bash
C='\033[96m'; M='\033[95m'; G='\033[92m'; Y='\033[93m'; R='\033[91m'; B='\033[1m'; RESET='\033[0m'

set_thermal() {
    local prof="$1"
    echo "$prof" | sudo tee /etc/kali-thermal-profile >/dev/null || return 1
    if [ -d /host-state ]; then echo "$prof" > /host-state/thermal_profile 2>/dev/null || true; fi
    echo -e "${G}[✔] Thermal profile set to: ${B}${prof}${RESET}"
    echo -e "${Y}    powersave  : Firefox on efficiency cores (0-3)${RESET}"
    echo -e "${Y}    balanced   : kernel scheduler auto${RESET}"
    echo -e "${Y}    performance: Firefox on big cores (4-7)${RESET}"
}

install_coding() {
    echo -e "${Y}[*] Installing Coding Pack (Git, Node.js, Go, Rust, Build Tools, VS Code)...${RESET}"
    sudo apt-get update -y
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y build-essential git curl wget nodejs npm golang rustc cargo python3-pip

    if ! command -v code >/dev/null 2>&1 && ! command -v code-oss >/dev/null 2>&1 && [ ! -x /usr/share/code/code ]; then
        local tmp
        tmp="$(mktemp -d)"
        echo -e "${Y}[*] Downloading VS Code ARM64 (.deb from Microsoft)...${RESET}"
        if curl -fsSL -o "$tmp/vscode.deb" "https://update.code.visualstudio.com/latest/linux-deb-arm64/stable"; then
            sudo dpkg -i "$tmp/vscode.deb" || sudo apt-get -f install -y
        else
            echo -e "${R}[!] Failed to download VS Code. Try: sudo apt install code-oss${RESET}"
        fi
        rm -rf "$tmp"
    fi

    if [ -x /usr/bin/code ] || [ -x /usr/share/code/code ] || [ -x /usr/bin/code-oss ]; then
        sudo tee /usr/local/bin/code >/dev/null << 'CODEWRAP'
#!/bin/sh
BIN=""
if [ -x /usr/bin/code ]; then BIN="/usr/bin/code"
elif [ -x /usr/share/code/code ]; then BIN="/usr/share/code/code"
elif [ -x /usr/bin/code-oss ]; then BIN="/usr/bin/code-oss"
elif [ -x /usr/bin/codium ]; then BIN="/usr/bin/codium"
fi
if [ -z "$BIN" ]; then
    echo "VS Code is not installed." >&2
    exit 1
fi
exec "$BIN" --no-sandbox --disable-gpu --user-data-dir="$HOME/.vscode-root" "$@"
CODEWRAP
        sudo chmod 755 /usr/local/bin/code

        for df in /usr/share/applications/code*.desktop /usr/share/applications/code-oss*.desktop /usr/share/applications/vscode*.desktop; do
            [ -f "$df" ] || continue
            # Do not overwrite the Termux Code OSS launcher
            grep -q 'kali-code-oss' "$df" && continue
            sudo sed -i 's|^Exec=.*|Exec=/usr/local/bin/code %F|; s|^Terminal=.*|Terminal=false|' "$df"
        done
    fi

    echo -e "${G}[✔] Coding Pack done.${RESET}"
    echo -e "${Y}    VS Code can be launched from XFCE menu or by typing: code${RESET}"
}

install_themes() {
    echo -e "${Y}[*] Installing Themes, Icons & Fonts (Dark/Papirus/JetBrainsMono/Zsh)...${RESET}"
    sudo apt-get update -y
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y papirus-icon-theme arc-theme fonts-jetbrains-mono zsh git curl wget
    if command -v xfconf-query >/dev/null 2>&1; then
        xfconf-query -c xsettings -p /Net/ThemeName -s "Arc-Dark" 2>/dev/null || true
        xfconf-query -c xsettings -p /Net/IconThemeName -s "Papirus-Dark" 2>/dev/null || true
        xfconf-query -c xfce4-terminal -p /font-use-system -s true 2>/dev/null || true
    fi
    echo -e "${G}[✔] Themes & Fonts installed.${RESET}"
}

install_cyber() {
    echo -e "${Y}[*] Installing Cyber Tools Pack (kali-tools-top10)...${RESET}"
    sudo apt-get update -y
    sudo DEBIAN_FRONTEND=noninteractive apt-get install -y kali-tools-top10
    echo -e "${G}[✔] Cyber Tools Pack done.${RESET}"
}

update_system() {
    echo -e "${Y}[*] Updating & Full-Upgrading Kali...${RESET}"
    sudo apt-get update -y && sudo DEBIAN_FRONTEND=noninteractive apt-get full-upgrade -y -o Dpkg::Options::=--force-confold
    echo -e "${G}[✔] System updated.${RESET}"
}

while true; do
    clear 2>/dev/null || true
    echo -e "${C}==================================================${RESET}"
    echo -e "${M}              KALI-BOX MENU                       ${RESET}"
    echo -e "${C}==================================================${RESET}"
    echo -e "  ${B}1)${RESET} Coding Pack   (VS Code + wrapper, Node, Go, Rust, Git)"
    echo -e "  ${B}2)${RESET} Themes & Fonts (Arc-Dark, Papirus, JetBrainsMono, Zsh)"
    echo -e "  ${B}3)${RESET} Cyber Tools    (kali-tools-top10)"
    echo -e "  ${B}4)${RESET} Switch Thermal (powersave / balanced / performance)"
    echo -e "  ${B}5)${RESET} System Update  (apt update + full-upgrade)"
    echo -e "  ${B}6)${RESET} Kali Off       (stop desktop, X11, VirGL, Termux)"
    echo -e "  ${B}0)${RESET} Exit"
    echo -e "${C}==================================================${RESET}"
    read -rp "Choose [0-6]: " ch
    case "$ch" in
        1) install_coding ;;
        2) install_themes ;;
        3) install_cyber ;;
        4)
            echo "1) powersave  2) balanced  3) performance"
            read -rp "Profile [1-3]: " tp
            case "$tp" in
                1) set_thermal powersave ;;
                2) set_thermal balanced ;;
                3) set_thermal performance ;;
                *) echo "Cancelled." ;;
            esac
            ;;
        5) update_system ;;
        6) /usr/local/bin/kali-off; exit 0 ;;
        0) echo "Bye."; exit 0 ;;
        *) echo -e "${R}Invalid choice.${RESET}" ;;
    esac
    echo
    read -rp "Press Enter to return to menu..." _
done
KALIBOX
    chmod 755 "${CHROOT}/usr/local/bin/kali-box"
    ln -sf /usr/local/bin/kali-box "${CHROOT}/usr/bin/kali-box"

    for pf in "${CHROOT}/etc/profile" "${CHROOT}/etc/zsh/zshenv" "${CHROOT}/root/.bashrc" "${CHROOT}/root/.zshrc" "${h}/.bashrc" "${h}/.zshrc"; do
        mkdir -p "$(dirname "$pf")" 2>/dev/null || true
        touch "$pf" 2>/dev/null || true
        grep -q '/usr/local/bin' "$pf" 2>/dev/null || echo 'export PATH="/usr/local/bin:$PATH"' >> "$pf" 2>/dev/null || true
    done
    return 0
}

task_finish() {
    rm -f "$IMAGE" "${IMAGE}.st" "${HOME}/${SHA_NAME}"
    command -v termux-wake-unlock >/dev/null 2>&1 && termux-wake-unlock
    return 0
}