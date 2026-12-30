<div align="center">

# Kali NetHunter Full for Termux

### Modular ARM64 Installer · XFCE Desktop · Termux:X11

A modular Bash installer for deploying the **Kali NetHunter Full ARM64 root filesystem** on Android through Termux, then configuring an XFCE desktop, audio, storage access, browser launchers, and optional development tools.

<p>
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20ARM64-2ea44f?style=for-the-badge" alt="Platform: Android ARM64">
  <img src="https://img.shields.io/badge/Desktop-XFCE-4169e1?style=for-the-badge" alt="Desktop: XFCE">
  <img src="https://img.shields.io/badge/Display-Termux%3AX11-8a2be2?style=for-the-badge" alt="Display: Termux X11">
  <img src="https://img.shields.io/badge/Shell-Bash-4EAA25?style=for-the-badge" alt="Shell: Bash">
</p>

[Features](#feature-overview) · [Installation](#installation) · [Commands](#command-reference) · [Troubleshooting](#troubleshooting)

</div>

---

## Project mascot — NAGIRYU

<div align="center">
  <img src="https://raw.githubusercontent.com/rofpalysteam-anrofty/Desktop-kali-nethunter-termux/main/assets/kali-red-dragon.svg?v=nagiryu2" alt="Animated midnight-blue eastern dragon NAGIRYU, with a curling swishing tail and detailed slit-pupil eye" width="92%">
  <br>
  <sub>NAGIRYU — a midnight-black and deep-blue eastern dragon, with a detailed slit-pupil eye and a tail that slowly swishes back toward its coiled body.</sub>
</div>

---

## Desktop showcase

A look at the Kali environment and desktop setup running through Termux:X11.

<table>
  <tr>
    <td align="center" width="50%">
      <a href="https://i.postimg.cc/Ls2GQqq8/Screenshot-20261225-053637-Termux-X11.jpg">
        <img src="https://i.postimg.cc/Ls2GQqq8/Screenshot-20261225-053637-Termux-X11.jpg" alt="Kali NetHunter desktop screenshot 1" width="100%">
      </a>
      <sub><b>Desktop view 01</b></sub>
    </td>
    <td align="center" width="50%">
      <a href="https://i.postimg.cc/s2sbHBBd/Screenshot-20261225-053622-Termux-X11.jpg">
        <img src="https://i.postimg.cc/s2sbHBBd/Screenshot-20261225-053622-Termux-X11.jpg" alt="Kali NetHunter desktop screenshot 2" width="100%">
      </a>
      <sub><b>Desktop view 02</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <a href="https://i.postimg.cc/CxjW4Cx2/Screenshot-20261225-053526-Termux-X11.jpg">
        <img src="https://i.postimg.cc/CxjW4Cx2/Screenshot-20261225-053526-Termux-X11.jpg" alt="Kali NetHunter desktop screenshot 3" width="100%">
      </a>
      <sub><b>Desktop view 03</b></sub>
    </td>
    <td align="center" width="50%">
      <a href="https://i.postimg.cc/bwX7bVpF/Screenshot-20261225-053427-Termux-X11.jpg">
        <img src="https://i.postimg.cc/bwX7bVpF/Screenshot-20261225-053427-Termux-X11.jpg" alt="Kali NetHunter desktop screenshot 4" width="100%">
      </a>
      <sub><b>Desktop view 04</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <a href="https://i.postimg.cc/Njh3TCBR/Screenshot-20261225-053049-Termux-X11.jpg">
        <img src="https://i.postimg.cc/Njh3TCBR/Screenshot-20261225-053049-Termux-X11.jpg" alt="Kali NetHunter desktop screenshot 5" width="100%">
      </a>
      <sub><b>Desktop view 05</b></sub>
    </td>
    <td align="center" width="50%">
      <a href="https://i.postimg.cc/fT04VQn3/Screenshot-20261225-052521-Termux-X11.jpg">
        <img src="https://i.postimg.cc/fT04VQn3/Screenshot-20261225-052521-Termux-X11.jpg" alt="Kali NetHunter desktop screenshot 6" width="100%">
      </a>
      <sub><b>Desktop view 06</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" colspan="2" width="100%">
      <a href="https://i.postimg.cc/d3fL4PnX/Screenshot-20261225-060757-Termux-X11.jpg">
        <img src="https://i.postimg.cc/d3fL4PnX/Screenshot-20261225-060757-Termux-X11.jpg" alt="Kali NetHunter desktop screenshot 7" width="80%">
      </a>
      <br>
      <sub><b>Desktop view 07</b></sub>
    </td>
  </tr>
</table>


---

## Project structure

The installer is split into three Bash modules. **Keep all three files together in the same directory** because the main script loads the other two using paths relative to itself.

```text
Desktop-kali-nethunter-termux/
└── kali nethunter.sh/
    ├── kali-instan.sh   # Main installer and 11-step workflow
    ├── tasks.sh         # Installation tasks, system setup and launchers
    └── ui.sh            # Terminal interface, animation and progress display
```

### Module responsibilities

| File | Responsibility |
|---|---|
| `kali-instan.sh` | Defines installation paths and defaults, loads the modules, coordinates the 11 installation stages, detects storage, handles signals and prints the final command guide. |
| `tasks.sh` | Implements account setup, Termux package preparation, image verification and extraction, Kali configuration, XFCE setup, audio, browsers, storage bridges, utilities and the post-install menu. |
| `ui.sh` | Provides terminal colors, animations, progress bars, download status, task execution, log excerpts and automatic error diagnosis. |

---

## Feature overview

The following descriptions are based on the functions and commands present in the three project files.

### 1. Kali NetHunter Full installation

- Targets Android devices using the **ARM64 / aarch64** architecture.
- Uses the Kali NetHunter Full ARM64 root filesystem image.
- Checks available storage and recommends approximately **12 GB of free space** before a fresh installation.
- Requests Termux storage access when the storage setup command is available.
- Acquires a Termux wake lock during installation to reduce interruptions while the process is running.
- Downloads the image with retry and resume support.
- Downloads Kali's `SHA256SUMS` file and compares the image hash when a matching checksum entry is available.
- Invokes the official NetHunter installer and includes a direct rootfs extraction fallback if the expected rootfs was not created.
- Removes temporary image and checksum files during the finishing stage.

**Checksum behavior:** verification is skipped if the checksum file cannot be downloaded or does not contain an entry matching the expected image filename. A reported checksum mismatch causes the downloaded image to be deleted and the task to fail.

### 2. Account, shell and proot environment

- Prompts for a Linux username and password, with username validation and lowercase normalization.
- Stores the selected username in the installer state directory so later runs can reuse it.
- Creates or renames the regular Kali user when required, and configures its home directory and group membership.
- Provides a normal-user launcher and a root-shell option.
- Writes public DNS resolver entries for the Kali environment.
- Binds available Android internal storage, external SD-card paths, Termux binaries and installer state into the Kali proot environment.
- Clears inherited `LD_PRELOAD` and starts a controlled environment for the Kali shell.

The installer uses **proot**. It does not root Android and does not turn the Kali environment into a privileged Android chroot.

### 3. Termux preparation

The Termux preparation stage updates and upgrades packages, then attempts to install the supporting components used by the project:

- `wget`, `curl`, `proot`, `tar`, `axel` and `xz-utils`
- X11 repository and `termux-x11-nightly`
- `pulseaudio` and `socat`
- `virglrenderer-android` (optional acceleration dependency)
- `code-oss`, with a TUR repository fallback attempt

Some optional packages are treated as warnings rather than hard failures. Their availability depends on the Termux repositories and device environment.

### 4. XFCE desktop and Termux:X11

- Installs `kali-desktop-xfce`, D-Bus support, XFCE terminal tools, Thunar, GVFS and supporting utilities.
- Starts Termux:X11 on display `:0` and launches its Android activity.
- Starts the XFCE session through `dbus-launch`.
- Creates a GUI stop option and a separate Termux-side shutdown command.
- Includes an optional VirGL launch mode through `kali-gui --gpu`.
- Disables XFCE compositing in the generated user configuration to reduce rendering problems in the proot environment.
- Adds a compatibility `bwrap` wrapper intended to work around applications that expect Bubblewrap sandbox options.

VirGL acceleration and desktop compatibility depend on the Android device, GPU driver, Termux:X11 version and installed packages. The presence of the option does not guarantee hardware acceleration on every device.

### 5. Audio and volume tools

- Starts PulseAudio in Termux and configures a loopback TCP audio endpoint for the Kali environment.
- Attempts to load an Android-compatible PulseAudio sink.
- Sets the first available sink as the default when one is detected.
- Installs audio utilities and creates a `kali-audio` command.
- Provides an audio test tone and an audio information mode.
- Adds a PulseAudio Volume Control desktop entry.

### 6. Two Firefox launch profiles

The setup attempts to provide two separate Firefox launch paths:

- **Firefox Kali ESR** — uses the Firefox ESR executable and a dedicated profile directory.
- **Firefox Standard Clean** — uses the standard Firefox package or an ARM64 Mozilla tarball fallback, with a separate profile directory.

The generated launch wrappers set proot-compatible Firefox environment options and attempt CPU affinity according to the selected thermal profile. If Android rejects CPU pinning, the wrapper falls back to launching Firefox without it. Firefox package availability can vary.

### 7. Internal storage and SD card integration

- Detects Android shared storage and checks for an external SD-card path.
- Makes available storage paths visible inside the Kali environment when Android permissions allow it.
- Creates mount points for internal storage and external SD card access.
- Adds Thunar bookmarks for internal storage and SD card locations.
- Creates XFCE desktop shortcuts for the storage locations.

External SD-card detection depends on Android's storage permissions and the path exposed by the device. The SD-card shortcut is not guaranteed to appear when Android does not expose a usable path.

### 8. Termux-to-desktop integrations

**Code OSS bridge**

- Installs or detects the Termux-side Code OSS command.
- Creates a watcher that receives start and stop requests through the installer state directory.
- Adds a desktop shortcut that requests Code OSS to open from Termux.

**Terminal Termux bridge**

- Starts a Termux interactive shell behind a local Unix socket.
- Creates a Kali desktop terminal shortcut that connects to that socket through `socat`.
- Configures the socket with owner-only permissions (`0600`).

These bridges depend on the Termux processes remaining alive while the XFCE desktop is running.

### 9. Kali Off and process cleanup

- Creates a Termux-side `kali-off` command.
- Adds a Kali desktop shortcut that signals the Termux-side watcher.
- Attempts to stop XFCE, D-Bus, Termux:X11, VirGL, PulseAudio, the proot process, the Code OSS watcher and the shell bridge.
- Releases the Termux wake lock and removes stale X11 socket files.

**Important:** the Termux-side shutdown routine contains a delayed force-stop of the Termux application. Running `kali-off` can therefore close Termux itself, not just the Kali desktop. Save your work first.

### 10. kali-serve: local web server and Cloudflare Tunnel

The generated `kali-serve` utility:

1. Accepts a directory path (or uses the current directory).
2. Chooses an available local port.
3. Starts a Python HTTP server, or PHP's built-in server if Python is unavailable.
4. Starts a Cloudflare Quick Tunnel using `cloudflared`.
5. Reads the temporary `trycloudflare.com` URL from the tunnel log.
6. Prints a clickable URL and attempts to open it in a browser.
7. Stops the local server and tunnel when interrupted.

This feature exposes the selected directory through a public tunnel. **Do not run it in a directory containing private files, credentials, backups or other content you do not intend to make publicly reachable.** The script does not configure an authentication layer for the shared URL.

### 11. kali-box: post-install control menu

The generated `kali-box` menu includes:

| Menu item | What it does |
|---|---|
| Coding Pack | Installs build tools, Git, Node.js/npm, Go, Rust/Cargo and Python pip; attempts to install VS Code if a supported editor is not already present. |
| Themes & Fonts | Installs Arc theme, Papirus icons, JetBrains Mono, Zsh and related command-line tools; attempts to select the dark theme and icon theme in XFCE. |
| Cyber Tools | Installs the Kali `kali-tools-top10` metapackage. |
| Thermal Profile | Selects `powersave`, `balanced` or `performance`; Firefox wrappers use the profile to choose a CPU affinity where supported. |
| System Update | Runs Kali package index update and full upgrade. |
| Kali Off | Requests desktop and Termux service shutdown. |

The optional packages can be large and may require additional storage and download time.

### 12. Terminal interface and diagnostics

The `ui.sh` module provides:

- 256-color terminal styling and adaptive terminal width.
- Matrix-style intro animation, Tux animation and animated text logo.
- Rainbow text, confetti, typewriter output and animated progress bars.
- Download progress with size, speed and estimated time when the server reports a content length.
- A task runner that records task output in the installer log.
- A background directory-size watcher during rootfs extraction.
- A non-animated output mode when no interactive terminal is available.
- Automatic diagnosis for common package, DNS, dpkg, storage and PostgreSQL-related errors.
- Cleanup handlers for the cursor, background task and extraction watcher.

---

## Requirements

- Android device with an **ARM64 / aarch64** CPU.
- A maintained Termux installation.
- Internet connection.
- Approximately **12 GB or more free storage** for a fresh Full rootfs installation; more space may be needed for optional packages and updates.
- Termux:X11 Android application for the graphical desktop.
- Android storage permission if you want to access shared storage.
- Keep Termux running during installation and desktop use. Battery restrictions or Android background-process limits may interrupt services.

The installer is designed for ARM64. It is not intended for 32-bit ARM or x86 devices.

## Installation

Clone the repository if it is not already present:

```bash
pkg update
pkg install git
git clone https://github.com/rofpalysteam-anrofty/Desktop-kali-nethunter-termux.git
```

Enter the module directory. The directory name contains spaces, so keep the quotation marks:

```bash
cd "Desktop-kali-nethunter-termux/kali nethunter.sh"
chmod +x kali-instan.sh
bash kali-instan.sh
```

If the repository is already cloned, run the `cd` command from the directory containing `Desktop-kali-nethunter-termux`.

The main script loads `ui.sh` and `tasks.sh` from the same directory. Do not move only `kali-instan.sh` elsewhere.

### Optional modes

Run a UI demonstration without installing Kali:

```bash
bash kali-instan.sh --demo
```

Show the short script header/help text:

```bash
bash kali-instan.sh --help
```

---

## Command reference

| Command | Function |
|---|---|
| `kali` | Open a regular Kali shell. |
| `kali -r` | Open a root shell inside the Kali proot environment. |
| `kali-gui` | Start XFCE through Termux:X11. |
| `kali-gui --gpu` | Attempt to start XFCE with VirGL. |
| `kali-gui --stop` | Stop the GUI using the configured shutdown command. |
| `kali-off` | Stop desktop-related processes and request Termux shutdown. |
| `kali-audio --test` | Play a generated test tone. |
| `kali-audio --info` | Show PulseAudio information and available sinks. |
| `kali-serve [directory]` | Serve a directory locally and create a Cloudflare Quick Tunnel. |
| `kali-box` | Open the post-install menu for coding tools, themes, cyber tools, thermal profile and updates. |

---

## Account and password security

The default username is `kyto`. If no password is entered at the interactive prompt, the script uses the built-in default password **`123456`**. This password is weak.

- Choose a unique, strong password during setup.
- Change the password later from inside Kali with `passwd`.
- Never reuse a password from another account.
- Do not publish your password or put it into a public issue or log.

The script stores its state in `$HOME/.kali-instan` and writes its installation log to `$HOME/kali-instan.log`.

---

## Troubleshooting

### Inspect the installation log

```bash
tail -n 40 "$HOME/kali-instan.log"
```

### Check the architecture

```bash
uname -m
```

The expected output is `aarch64`.

### Check storage permission

```bash
ls -ld /sdcard "$HOME/storage"
df -h "$HOME"
```

Grant Termux shared-storage permission from Android if `/sdcard` is not readable.

### Repair an interrupted Kali package configuration

If the Kali package manager was interrupted, enter the root shell and run:

```bash
kali -r
dpkg --configure -a
apt-get -f install -y
```

### XFCE does not appear

- Confirm that the Termux:X11 Android application is installed.
- Open Termux:X11 and then run `kali-gui` in Termux.
- Check that Android battery restrictions are not stopping Termux or Termux:X11.
- Review the installer log for failed package installation or rootfs setup.

Do not delete `$HOME/kali-arm64` unless you intend to remove the installed Kali environment. Back up important files before attempting a clean reinstall.

---

## Security and compatibility notes

- This repository is an independent community project and is not an official Kali Linux, NetHunter or Termux release.
- The environment runs through proot; Android root access is neither installed nor granted by this script.
- The compatibility `bwrap` wrapper bypasses selected Bubblewrap options, and Firefox launchers include no-sandbox settings. This reduces sandbox isolation. Avoid running untrusted desktop applications or files.
- `kali-serve` creates a publicly reachable Cloudflare tunnel for the selected directory. Use it only for content you are comfortable exposing.
- `kali-off` can force-stop Termux after attempting cleanup. Save files and stop important tasks first.
- VirGL, audio, external SD-card access, CPU affinity and some desktop applications depend on device and repository support. They may not work on every Android device.
- The installer modifies packages, service scripts, desktop launchers and configuration files inside the Kali rootfs. Review the scripts before running them.
- Use penetration-testing tools only on systems and networks you own or have explicit permission to assess.

## Project files

- `kali nethunter.sh/kali-instan.sh` — main installer.
- `kali nethunter.sh/tasks.sh` — installation and feature tasks.
- `kali nethunter.sh/ui.sh` — terminal UI and progress utilities.
- `README.md` — project documentation and feature guide.

## License

The repository includes a `LICENSE` file. Review that file for the applicable license terms.

---

## Detailed architecture and execution flow

This section explains how the modules cooperate from the first command until the desktop is shut down. It describes the current implementation; it is not a promise that every optional component is available on every Android build.

### A. Startup and module loading

When `kali-instan.sh` starts, it establishes three main locations:

- `$HOME/kali-arm64` — the Kali root filesystem directory.
- `$HOME/.kali-instan` — installer state, helper scripts and runtime coordination files.
- `$HOME/kali-instan.log` — task output and diagnostic log.

The main script resolves its own directory and sources `ui.sh` and `tasks.sh` from that same directory. This is why the three files must remain together. The UI module initializes terminal color and animation support; the task module supplies the functions called by the installer.

The main script then selects its execution path. The help option prints usage information, the demo option runs the visual demonstration, and the normal path coordinates the installation stages. The demo is a UI demonstration only: it does not download or install Kali.

### B. Installation stages in practical order

1. **Environment validation:** checks whether the script is running in the expected Termux environment and whether the device architecture is supported.
2. **Termux preparation:** refreshes package metadata, upgrades installed Termux packages, requests storage access where available, obtains a wake lock, and installs required download, archive, proot and desktop-support packages.
3. **Rootfs acquisition:** downloads the Full ARM64 image using retry-capable download logic. The progress UI reports transferred size and, when the server provides a content length, percentage, speed and estimated remaining time.
4. **Image verification:** obtains the checksum list and compares SHA-256 when the matching image entry is present. If a matching entry cannot be obtained, the current script skips this comparison; therefore this is conditional verification, not an unconditional guarantee.
5. **Rootfs installation:** runs the official NetHunter installer path and has a direct archive extraction fallback if the expected rootfs directory is not produced.
6. **Kali account and launchers:** prepares the regular user, root access launcher, shell environment, DNS configuration and the Termux commands used to enter Kali.
7. **Proot compatibility:** applies workarounds for selected programs and service scripts that expect a conventional Linux host. These changes improve compatibility but do not provide Android root privileges.
8. **Desktop and applications:** installs/configures XFCE and supporting tools, Termux:X11 startup, audio components, Firefox launch wrappers and desktop shortcuts.
9. **Storage and integration:** prepares internal-storage and available SD-card access, the Code OSS hand-off and the local terminal bridge.
10. **Utilities and finishing:** creates the web-serving and post-install menu commands, writes final configuration and removes temporary installation artifacts.
11. **Completion and cleanup:** releases the wake lock and prints the available commands. If a mandatory task fails, the UI displays the last log message and a best-effort diagnosis.

Some optional package operations are allowed to fail with a warning. A completed installer run therefore does not mean every optional package, GPU feature, audio device or external storage path was successfully activated.

### C. How the desktop session works

The graphical environment is split across Android and the Kali userspace:

- **Termux** provides the Android-side shell, package manager, process environment and helper services.
- **Termux:X11** provides the X server/display endpoint on Android.
- **proot** runs the Kali userspace filesystem and translates filesystem/process behavior without installing a kernel-level chroot.
- **XFCE** provides the panel, window manager, desktop and settings inside Kali.
- **D-Bus** is started for the XFCE session so desktop components can communicate.
- **PulseAudio** is started on the Termux side and configured for the Kali-side audio clients.

The normal GUI command starts the configured display/session. The GPU option attempts to use VirGL; it is an optional path and depends on the Android GPU, driver, renderer package and Termux:X11 compatibility. If the GUI does not appear, check the Termux:X11 Android app, the session log and Android background-process restrictions first.

### D. How the integration bridges work

**Code OSS hand-off:** the desktop shortcut writes a request for the Termux-side watcher. The watcher then invokes the Termux editor command. This arrangement is used because the editor package and its Android-side dependencies belong to the Termux environment, not necessarily to the Kali rootfs.

**Terminal hand-off:** a Termux shell is exposed locally through a Unix-domain socket. The Kali desktop shortcut uses `socat` to connect to that socket. The socket is configured with owner-only permissions, and the bridge requires the Termux-side process to remain alive.

**Storage access:** Android shared storage is first exposed to Termux through Android's storage permission mechanism. The installer then makes the available paths visible from Kali and adds desktop bookmarks/shortcuts. Android scoped-storage rules still apply; this does not bypass Android permission controls.

### E. What the thermal profiles actually do

The menu offers `powersave`, `balanced` and `performance` profile labels. In the current implementation, Firefox launcher wrappers use the selected profile to choose a CPU-affinity mask where supported. If `taskset` or Android's process policy rejects CPU pinning, the wrapper falls back to starting Firefox without that affinity setting.

This is **not** a guaranteed system-wide CPU governor or temperature controller. Android may prevent an unprivileged Termux process from changing kernel CPU-frequency policy. Do not interpret the profile name as proof that the phone's hardware governor was changed.

### F. Logs, recovery and repeat runs

The main log is `$HOME/kali-instan.log`. When a mandatory task fails, the UI prints a short excerpt and checks for common patterns such as missing packages, DNS failures, interrupted dpkg operations, insufficient storage and PostgreSQL maintainer-script errors.

Useful checks:

```bash
# Read recent installer output
tail -n 80 "$HOME/kali-instan.log"

# Confirm the CPU architecture
uname -m

# Check free space
df -h "$HOME"

# Enter Kali as the regular user
kali

# Enter Kali as root, then repair an interrupted package transaction
kali -r
dpkg --configure -a
apt-get -f install -y
```

The installer is designed to reuse its existing installation directory and state. Before retrying after a failure, inspect the log and correct the underlying problem. Do not delete the rootfs directory unless you intentionally want to remove the Kali installation. Back up important files before any reinstall or cleanup.

---

## Device test report

The installer has been tested on the following device and worked normally:

| Device | Reported configuration |
|---|---|
| Samsung Galaxy A07 | 4 GB RAM |
| Internal storage | 64 GB |
| Reported result | Reported by the project owner as working normally |

**Compatibility note:** this test confirms normal operation on the tested Samsung Galaxy A07 configuration. Results may still vary on devices with different firmware, Android versions, available free storage, Termux builds, Termux:X11 versions, network conditions, thermal conditions or background-app restrictions.

The Full rootfs and optional development packages can consume substantial storage. A phone with 64 GB of internal storage must still have enough *free* space before installation; total storage capacity is not the same as available storage. Keep several gigabytes free for Android, Termux, downloads, extracted files, package caches and updates. The installer itself recommends around 12 GB free for a fresh Full rootfs setup, and optional packages may require more.

With 4 GB RAM, avoid opening many heavy desktop applications simultaneously. Close unused Android apps, keep the phone cool, and allow Termux and Termux:X11 to run without aggressive battery restrictions during installation and desktop use. These are practical operating recommendations, not a guarantee of performance.

