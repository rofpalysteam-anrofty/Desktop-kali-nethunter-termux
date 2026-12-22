# Kali NetHunter Full for Termux — XFCE Desktop

An automated installer for the **Kali NetHunter Full ARM64 root filesystem** on Android devices running Termux. This project is intentionally limited to the Full edition; Minimal and Nano are not supported by this installer.

## Features

- Installs the official Kali NetHunter **Full** ARM64 root filesystem.
- Prepares Termux packages and downloads the required Kali image.
- Verifies the downloaded image with SHA-256 when a matching entry is available in Kali's checksum file.
- Creates the `kali` command for a regular user and `kali-gui` for the XFCE desktop.
- Configures the Kali user, password, DNS, and common proot compatibility fixes.
- Provides animated terminal progress when run interactively.
- Writes an installation log to `$HOME/kali-instan.log`.

## Requirements

- An Android device with an **ARM64 / aarch64** processor.
- Termux installed from a trusted, maintained distribution source.
- A stable internet connection.
- At least **12 GB of free storage** is recommended.
- The Termux:X11 Android application for the graphical desktop.
- Keep Termux open during installation. If Android stops background tasks, set Termux battery usage to unrestricted.

## Installation

Open Termux and run:

```bash
pkg update -y
pkg install -y curl
curl -fL -o kali-instan.sh https://raw.githubusercontent.com/rofpalysteam-anrofty/Desktop-kali-nethunter-termux/main/kali-instan.sh
chmod +x kali-instan.sh
bash kali-instan.sh
```

The script installs **Kali NetHunter Full only**. It does not offer Minimal or Nano choices.

## Kali account

Follow the prompts to choose a Linux username and password. The default username is `kyto`. The script's built-in default password is `123456`, which is weak; choose a strong password during setup. You can change it later inside Kali:

```bash
passwd
```

Never reuse a password from another account.

## Starting Kali

Start a regular Kali shell:

```bash
kali
```

Start a root shell:

```bash
kali -r
```

Start the XFCE desktop:

1. Install and open the Termux:X11 Android application.
2. In Termux, run:

```bash
kali-gui
```

The desktop session uses display `:0`. If the desktop does not appear, check that Termux:X11 is installed and that Android has not restricted Termux or Termux:X11 in the background.

## Logs and troubleshooting

View the last 40 lines of the installation log:

```bash
tail -n 40 "$HOME/kali-instan.log"
```

Check the device architecture:

```bash
uname -m
```

The installer supports `aarch64` only. If installation fails, review the log before retrying. An interrupted rootfs extraction may leave an incomplete `$HOME/kali-arm64` directory. Back up any files you need before removing an incomplete installation directory.

## Important notes

- This project uses Kali's published NetHunter Full rootfs image. It is not an official Kali Linux or Termux project.
- This installer is **Full edition only**. Minimal and Nano are deliberately excluded.
- Review the script before running it and understand the commands it executes with your Termux permissions.
- Android root access is not provided or required; Kali runs in a proot environment.
- Tools requiring kernel-level features, privileged networking, USB access, or a rooted Android environment may not work in proot.
- Image filenames, package availability, and installation requirements may change upstream.
- Use security tools only on systems and networks you own or are explicitly authorized to test.

## Project files

- `kali-instan.sh` — Kali NetHunter Full installer.
- `README.md` — English installation and usage guide.

## License

No license is specified yet. Unless a license is added, normal copyright restrictions apply.
