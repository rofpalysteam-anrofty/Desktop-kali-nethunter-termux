# Kali NetHunter for Termux — XFCE Desktop

A guided installer for Kali NetHunter ARM64 on Android devices running Termux. It supports three root filesystem variants and can configure an XFCE desktop through Termux:X11.

## Features

- Kali NetHunter **Full**, **Minimal**, and **Nano** rootfs choices.
- Automated Termux package preparation and rootfs installation.
- SHA-256 checksum verification when the official checksum file contains the selected image.
- Creates the `kali` (regular user) and `kali-gui` (XFCE) commands.
- Configures a Kali user, DNS, and common proot compatibility fixes.
- Animated terminal progress display when running in an interactive terminal.
- Installation log: `$HOME/kali-instan.log`.

## Requirements

- Android device with an **ARM64 / aarch64** processor.
- Termux installed from a trusted, maintained distribution source.
- A stable internet connection.
- At least **12 GB of free storage** is recommended by the installer.
- Termux:X11 app installed for the graphical desktop.
- Keep Termux open during installation. Disable battery restrictions for Termux if Android stops background work.

## Installation

Open Termux and run:

```bash
pkg update -y
pkg install -y curl
curl -fL -o kali-instan.sh https://raw.githubusercontent.com/rofpalysteam-anrofty/Desktop-kali-nethunter-termux/main/kali-instan.sh
chmod +x kali-instan.sh
bash kali-instan.sh
```

The installer presents a variant menu:

| Choice | Variant | Description |
| --- | --- | --- |
| 1 | **Full** | Larger image with a broad set of Kali tools. |
| 2 | **Minimal** | Smaller base image; the installer adds XFCE desktop packages. |
| 3 | **Nano** | Compact base image; the installer adds XFCE desktop packages. |

Image sizes can change when Kali updates its rootfs. The installer downloads the image matching the selected variant.

## First-run account setup

Follow the prompts to select a Linux username and password. The script's built-in default password is `123456`, which is weak. Set a strong password during setup or change it immediately inside Kali:

```bash
passwd
```

Do not reuse passwords from other accounts. The default username is `kyto`.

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

The desktop session uses display `:0`. If the graphical session does not appear, check that Termux:X11 is installed and that Android has not restricted Termux or Termux:X11 in the background.

## Logs and troubleshooting

View the latest installer log:

```bash
tail -n 40 "$HOME/kali-instan.log"
```

If installation fails, review the last error and the log before retrying. The installer is designed to skip some already completed steps, but a failed or interrupted rootfs extraction may require removing the incomplete `$HOME/kali-arm64` directory before running it again. **Back up any files you need before deleting that directory.**

Check the device architecture:

```bash
uname -m
```

The installer supports `aarch64` only.

## Important notes

- This project uses Kali's published NetHunter rootfs images. It is not an official Kali Linux or Termux project.
- Review the script before executing it and understand the commands it runs with your Termux permissions.
- Root access to Android is not provided or required; Kali runs in a proot environment.
- Some Kali tools that require kernel-level features, privileged networking, USB access, or a real Android root environment may not work in proot.
- Package availability, image filenames, and installation requirements may change upstream.
- Use security tools only on systems and networks you own or are explicitly authorized to test.

## Project files

- `kali-instan.sh` — automated installer.
- `README.md` — English documentation and usage guide.

## License

No license is specified yet. Unless a license is added, normal copyright restrictions apply.
