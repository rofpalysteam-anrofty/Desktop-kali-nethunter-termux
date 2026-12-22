# 🐉 Kali NetHunter • XFCE Desktop for Termux

<p align="center">
  <img src="assets/kali-red-dragon.svg" alt="Animated crimson cyber dragon" width="720">
</p>

<p align="center">
  <b>ARM64 · Kali NetHunter · XFCE · Termux:X11</b><br>
  A guided Kali Linux desktop setup project for Android devices running Termux.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/platform-Android%20ARM64-8b0000?style=for-the-badge">
  <img src="https://img.shields.io/badge/desktop-XFCE-cc2222?style=for-the-badge">
  <img src="https://img.shields.io/badge/terminal-Termux-222222?style=for-the-badge">
  <img src="https://img.shields.io/badge/status-development-orange?style=for-the-badge">
</p>

---

## ✦ Preview

<p align="center">
  <img src="https://i.postimg.cc/JztTy90t/Screenshot-20261222-094802-Termux-X11.jpg" alt="Kali XFCE desktop preview 1" width="48%">
  <img src="https://i.postimg.cc/8zsyFqc8/Screenshot-20261222-094730-Termux-X11.jpg" alt="Kali XFCE desktop preview 2" width="48%">
</p>
<p align="center">
  <img src="https://i.postimg.cc/8PZKz1p8/Screenshot-20261222-094710-Termux-X11.jpg" alt="Kali XFCE desktop preview 3" width="48%">
  <img src="https://i.postimg.cc/44b2j6jR/Screenshot-20261222-094658-Termux-X11.jpg" alt="Kali XFCE desktop preview 4" width="48%">
</p>

## ✦ Features

- Guided Kali NetHunter rootfs installation for ARM64 devices.
- XFCE desktop launched through Termux:X11.
- Termux package preparation and Kali desktop package setup.
- Convenience launch commands: `kali`, `kali -r`, and `kali-gui`.
- Proot compatibility adjustments for desktop startup.
- Installation log saved at `~/kali-instan.log`.

## ✦ Requirements

- An Android device with ARM64 / `aarch64` architecture.
- Termux installed from a trusted, supported distribution source.
- The Termux:X11 Android app and its matching Termux package.
- A stable internet connection.
- At least approximately 12 GB of free storage is recommended.
- Keep Termux open while installation is running.

## ✦ Installation

Clone this repository and start the installer:

```bash
pkg update
pkg install -y git
git clone https://github.com/rofpalysteam-anrofty/Desktop-kali-nethunter-termux.git
cd Desktop-kali-nethunter-termux
chmod +x kali-instan.sh
bash kali-instan.sh
```

The installer checks that it is running inside Termux on an ARM64 device, prepares the required packages, downloads the Kali NetHunter root filesystem, and verifies its SHA-256 checksum when a matching checksum entry is available. It then configures the Kali environment and installs the XFCE desktop.

### Kali rootfs variants

Kali NetHunter rootfs releases commonly provide these variants:

| Variant | Description |
| --- | --- |
| **Full** | The largest image, with a broad collection of Kali tools. |
| **Minimal** | A smaller base image with fewer preinstalled tools. |
| **Nano** | A compact base image intended for a minimal installation. |

**Current installer status:** `kali-instan.sh` currently selects the **Full** ARM64 rootfs automatically. The Minimal and Nano choices are documented here for reference but are not yet selectable in the current script.

## ✦ Launch Kali and XFCE

After installation, open the Termux:X11 Android app and run:

```bash
kali-gui
```

Other available commands:

```bash
kali       # Start a normal Kali user shell
kali -r    # Start a Kali root shell
kali-gui   # Start the XFCE desktop through Termux:X11
```

## ✦ Troubleshooting

View the most recent installer log entries:

```bash
tail -n 60 ~/kali-instan.log
```

If the desktop does not appear:

1. Make sure the Termux:X11 Android app is installed.
2. Open Termux:X11 before starting the desktop.
3. Run `kali-gui` again.
4. Check the installer log for errors.

## ⚠ Security and usage notes

- Choose a strong, unique Kali password when prompted. Never publish passwords, API tokens, or private keys.
- Review the installer before running it. It downloads components from upstream Kali and Termux-related sources.
- Use Kali tools only on devices, networks, and systems you own or have explicit permission to test.
- This project uses a proot-based environment. It is not a native Kali installation, dual boot, or a replacement for a supported Kali device.
- This is a community project and is not an official release of Kali Linux, NetHunter, or Termux.
- Results may vary depending on the Android device, Termux version, available storage, and upstream package repositories.

---

<p align="center">
  <b>Forged in the terminal. Powered by Kali. 🐉</b><br>
  <sub>Desktop Kali NetHunter Termux · maintained by Rofpalys Team</sub>
</p>
