<div align="center">

# Kali NetHunter Full for Termux

### XFCE Desktop • ARM64 • Termux:X11

An automated setup for running the **Kali NetHunter Full ARM64 root filesystem** on Android through Termux, with an XFCE graphical desktop.

<p>
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20ARM64-2ea44f?style=for-the-badge" alt="Platform: Android ARM64">
  <img src="https://img.shields.io/badge/Desktop-XFCE-4169e1?style=for-the-badge" alt="Desktop: XFCE">
  <img src="https://img.shields.io/badge/Display-Termux%3AX11-8a2be2?style=for-the-badge" alt="Display: Termux X11">
</p>

[Installation](#installation) · [Screenshots](#desktop-showcase) · [Troubleshooting](#logs-and-troubleshooting)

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
- `README.md` — English installation, usage, and screenshot guide.

## License

No license is specified yet. Unless a license is added, normal copyright restrictions apply.
