# 🐉 Kali NetHunter • XFCE Desktop for Termux

<p align="center">
  <img src="assets/kali-red-dragon.gif" alt="Animated crimson cyber dragon" width="720">
</p>

<p align="center">
  <b>ARM64 · Kali NetHunter · XFCE · Termux:X11</b><br>
  A guided desktop setup project for Android devices running Termux.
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

- Guided Kali NetHunter rootfs installation for **ARM64**.
- XFCE desktop launched through Termux:X11.
- Termux package preparation and Kali package setup.
- Convenience launch commands: `kali`, `kali -r`, and `kali-gui`.
- Desktop compatibility adjustments for proot environments.
- Installation log at `~/kali-instan.log`.

## ✦ Requirements

- Android device with ARM64 / `aarch64`.
- Termux installed from a trusted, supported distribution source.
- Termux:X11 Android app and its Termux package.
- Stable internet connection and approximately 12 GB free storage (more may be needed).
- Keep Termux running while installation is in progress.

## ✦ Quick start

```bash
pkg update
pkg install -y git
git clone https://github.com/rofpalysteam-anrofty/Desktop-kali-nethunter-termux.git
cd Desktop-kali-nethunter-termux
chmod +x kali-instan.sh
./kali-instan.sh
```

Optional preview mode (does not install Kali):

```bash
./kali-instan.sh --demo
```

## ✦ Start the desktop

After installation, open the Termux:X11 app and run:

```bash
kali-gui
```

Other launch commands:

```bash
kali       # Kali user shell
kali -r    # Kali root shell
```

## ⚠ Security notes

- Use a unique, strong Kali password. Do not publish passwords, tokens, or private keys.
- Review installer scripts before running them; this project downloads components from upstream Kali/Termux sources.
- Only use Kali tools on devices, networks, and systems you own or are explicitly authorized to test.
- This project is community software and is not an official Kali Linux or Termux release.

## ✦ Troubleshooting

Check the latest installer output:

```bash
tail -n 60 ~/kali-instan.log
```

If the desktop does not open, verify that the Termux:X11 Android app is installed, then retry `kali-gui`.

---

<p align="center">
  <b>Forged in the terminal. Powered by Kali. 🐉</b><br>
  <sub>Desktop Kali NetHunter Termux · maintained by Rofpalys Team</sub>
</p>
