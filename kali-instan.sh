#!/data/data/com.termux/files/usr/bin/bash
# kali-instan.sh — Kali NetHunter Full + XFCE via Termux:X11
# ARM64 only. Review this script before running it.

set -Eeuo pipefail
: "${PREFIX:=/data/data/com.termux/files/usr}"
: "${CHROOT:=${HOME}/kali-arm64}"
: "${STATE_DIR:=${HOME}/.kali-instan}"
: "${LOG_FILE:=${HOME}/kali-instan.log}"
: "${INSTALLER_URL:=https://offs.ec/2MceZWr}"
BASE_URL="https://kali.download/nethunter-images/current/rootfs"
IMG_NAME="kali-nethunter-rootfs-full-arm64.tar.xz"
IMAGE="${HOME}/${IMG_NAME}"
DEFAULT_USER="kyto"

red=$'\033[1;31m'; cyan=$'\033[1;36m'; reset=$'\033[0m'
info(){ printf '%s[+]%s %s\n' "$cyan" "$reset" "$*"; }
fail(){ printf '%s[!]%s %s\n' "$red" "$reset" "$*" >&2; exit 1; }
trap 'printf "\nLog: %s\n" "$LOG_FILE"' EXIT
mkdir -p "$STATE_DIR"
exec > >(tee -a "$LOG_FILE") 2>&1

usage(){ echo "Usage: bash kali-instan.sh [--demo|--help]"; }
[[ "${1:-}" != "--help" ]] || { usage; exit 0; }
if [[ "${1:-}" == "--demo" ]]; then
  printf '%s\n' 'KALI NETHUNTER • XFCE • TERMUX:X11' 'Demo only: no packages or rootfs are installed.'
  exit 0
fi

[[ -d /data/data/com.termux ]] || fail "Run this script inside Termux."
[[ "$(uname -m)" == aarch64 ]] || fail "This installer supports ARM64 (aarch64) only."
command -v curl >/dev/null || fail "curl is required. Run: pkg install curl"
command -v wget >/dev/null || fail "wget is required. Run: pkg install wget"
avail=$(df -Pk "$HOME" | awk 'NR==2{print $4}')
(( avail >= 12000000 )) || fail "At least about 12 GB free storage is recommended."

read -r -p "Kali username [${DEFAULT_USER}]: " KALI_USER
KALI_USER="${KALI_USER:-$DEFAULT_USER}"
KALI_USER="${KALI_USER,,}"
[[ "$KALI_USER" =~ ^[a-z_][a-z0-9_-]{0,30}$ && "$KALI_USER" != root ]] || fail "Invalid username."
read -r -s -p "New Kali password: " KALI_PASS; echo
[[ ${#KALI_PASS} -ge 10 ]] || fail "Use a password of at least 10 characters."
read -r -s -p "Repeat password: " KALI_PASS2; echo
[[ "$KALI_PASS" == "$KALI_PASS2" ]] || fail "Passwords do not match."

if command -v termux-wake-lock >/dev/null; then termux-wake-lock; fi
cleanup(){ command -v termux-wake-unlock >/dev/null && termux-wake-unlock || true; }
trap cleanup EXIT

if command -v termux-change-repo >/dev/null && [[ -t 0 && -t 1 ]]; then
  read -r -p "Choose a Termux mirror now? [Y/n] " ans
  [[ "${ans:-y}" =~ ^[Yy]$ ]] && termux-change-repo || true
fi

info "Updating Termux packages"
pkg update -y
pkg upgrade -y
pkg install -y wget curl proot tar xz-utils
pkg install -y x11-repo
pkg update -y
pkg install -y termux-x11-nightly pulseaudio

if [[ ! -f "${CHROOT}/etc/os-release" ]]; then
  info "Downloading official Kali full ARM64 rootfs"
  cd "$HOME"
  wget -c -O "$IMAGE" "${BASE_URL}/${IMG_NAME}"
  wget -O SHA256SUMS "${BASE_URL}/SHA256SUMS"
  expected=$(awk -v f="$IMG_NAME" '$2==f || $2=="*"f{print $1;exit}' SHA256SUMS)
  [[ "$expected" =~ ^[[:xdigit:]]{64}$ ]] || fail "Could not find a valid checksum entry."
  actual=$(sha256sum "$IMAGE" | awk '{print $1}')
  [[ "$actual" == "$expected" ]] || { rm -f "$IMAGE"; fail "Rootfs checksum mismatch; download removed."; }
  info "Checksum verified. Downloading official NetHunter installer."
  wget -O "$HOME/install-nethunter-termux" "$INSTALLER_URL"
  head -n 1 "$HOME/install-nethunter-termux" | grep -q '^#!' || fail "Invalid installer file."
  chmod +x "$HOME/install-nethunter-termux"
  # Official installer menu: 1 = full image.
  printf '1\nn\nn\nn\n' | bash "$HOME/install-nethunter-termux"
  [[ -f "${CHROOT}/etc/os-release" ]] || fail "Kali rootfs was not created at $CHROOT."
else
  info "Existing Kali rootfs found; keeping it."
fi

info "Writing Kali launchers"
cat > "$PREFIX/bin/kali" <<'LAUNCHER'
#!/data/data/com.termux/files/usr/bin/bash
ROOTFS="${HOME}/kali-arm64"
U="$(cat "${HOME}/.kali-instan/user" 2>/dev/null || echo kyto)"
WHO="$U"; H="/home/$U"
if [[ "${1:-}" == "-r" ]]; then WHO=root; H=/root; shift; fi
unset LD_PRELOAD
args=(proot --link2symlink -0 -r "$ROOTFS" -b /dev -b /proc -b "${ROOTFS}${H}:/dev/shm" -w "$H" /usr/bin/env -i HOME="$H" PATH=/usr/local/sbin:/usr/local/bin:/bin:/usr/bin:/sbin:/usr/sbin TERM="${TERM:-xterm-256color}" LANG=C.UTF-8)
if [[ "$WHO" == root ]]; then args+=(/bin/bash --login); else args+=(sudo -u "$WHO" /bin/bash); fi
if (($#)); then exec "${args[@]}" -c "$*"; else exec "${args[@]}"; fi
LAUNCHER
cat > "$PREFIX/bin/kali-gui" <<'GUI'
#!/data/data/com.termux/files/usr/bin/bash
ROOTFS="${HOME}/kali-arm64"
U="$(cat "${HOME}/.kali-instan/user" 2>/dev/null || echo kyto)"
KHOME="/home/$U"
[[ -f "${ROOTFS}/etc/os-release" ]] || { echo "Kali is not installed"; exit 1; }
mkdir -p "${PREFIX}/tmp/.ICE-unix"; chmod 1777 "${PREFIX}/tmp/.ICE-unix"
pulseaudio --check 2>/dev/null || pulseaudio --start --exit-idle-time=-1 2>/dev/null || true
pactl load-module module-native-protocol-tcp auth-ip-acl=127.0.0.1 auth-anonymous=1 >/dev/null 2>&1 || true
termux-x11 :0 >/dev/null 2>&1 & sleep 2
am start -n com.termux.x11/com.termux.x11.MainActivity >/dev/null 2>&1 || true
sleep 2
unset LD_PRELOAD
exec proot --link2symlink -0 -r "$ROOTFS" -b /dev -b /proc -b "${ROOTFS}${KHOME}:/dev/shm" -b "${PREFIX}/tmp:/tmp" -w "$KHOME" /usr/bin/env -i HOME="$KHOME" PATH=/usr/local/sbin:/usr/local/bin:/bin:/usr/bin:/sbin:/usr/sbin TERM="${TERM:-xterm-256color}" LANG=C.UTF-8 sudo -u "$U" /bin/bash -lc 'export DISPLAY=:0 PULSE_SERVER=127.0.0.1 MOZ_FAKE_NO_SANDBOX=1; export XDG_RUNTIME_DIR=/tmp/runtime-$(id -un); mkdir -p "$XDG_RUNTIME_DIR"; chmod 700 "$XDG_RUNTIME_DIR"; exec dbus-launch --exit-with-session xfce4-session'
GUI
chmod +x "$PREFIX/bin/kali" "$PREFIX/bin/kali-gui"

info "Configuring Kali account and desktop"
mkdir -p "$STATE_DIR"
printf '%s\n' "$KALI_USER" > "$STATE_DIR/user"
printf '%s:%s\n' "$KALI_USER" "$KALI_PASS" > "$CHROOT/root/.kali-instan-pass"
chmod 600 "$CHROOT/root/.kali-instan-pass"
kali -r "id '$KALI_USER' >/dev/null 2>&1 || useradd -m -s /bin/bash -G sudo,audio,video '$KALI_USER'; chpasswd < /root/.kali-instan-pass; rm -f /root/.kali-instan-pass; printf '%s ALL=(ALL:ALL) ALL\\n' '$KALI_USER' > '/etc/sudoers.d/$KALI_USER'; chmod 440 '/etc/sudoers.d/$KALI_USER'; apt-get update; DEBIAN_FRONTEND=noninteractive apt-get install -y kali-desktop-xfce dbus-x11"
info "Applying proot desktop adjustments"
kali -r "if [ -x /usr/bin/bwrap ] && [ ! -e /usr/bin/bwrap.real ]; then mv /usr/bin/bwrap /usr/bin/bwrap.real; fi"
cat > "$CHROOT/usr/bin/bwrap" <<'BWRAP'
#!/bin/bash
while (($#)); do
 case "$1" in
  --) shift; break;;
  --unshare-*|--share-net|--die-with-parent|--new-session|--clearenv|--as-pid-1|--disable-userns|--assert-userns-disabled) shift;;
  --chdir|--seccomp|--dev|--proc|--tmpfs|--dir|--perms|--size|--uid|--gid|--hostname|--userns|--userns2|--pidns|--lock-file|--sync-fd|--info-fd|--json-status-fd|--block-fd|--userns-block-fd|--cap-add|--cap-drop|--exec-label|--file-label|--unsetenv|--add-seccomp-fd|--remount-ro) shift 2;;
  --setenv|--bind|--bind-try|--ro-bind|--ro-bind-try|--dev-bind|--dev-bind-try|--symlink|--file|--bind-data|--ro-bind-data|--chmod) shift 3;;
  -*) shift;; *) break;;
 esac
done
exec "$@"
BWRAP
chmod 755 "$CHROOT/usr/bin/bwrap"
mkdir -p "$CHROOT/home/$KALI_USER/.config/autostart"
for app in nm-applet blueman xfce4-power-manager polkit-mate-authentication-agent-1; do
 printf '[Desktop Entry]\nType=Application\nName=%s\nHidden=true\n' "$app" > "$CHROOT/home/$KALI_USER/.config/autostart/$app.desktop"
done
rm -rf "$CHROOT/home/$KALI_USER/.cache/glycin"
info "Installation complete."
printf '\nCommands: kali | kali -r | kali-gui\n'
printf 'Open the Termux:X11 Android app, then run: kali-gui\n'
