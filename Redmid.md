# Redmid — Panduan Kali NetHunter

Script utama: `kali-instan.sh`

## Pilihan versi Kali

Ketika installer dijalankan, pilih salah satu varian:

- **Full** — sekitar 1,7 GB; berisi lebih banyak tools dan XFCE sudah disertakan.
- **Minimal** — sekitar 120 MB; rootfs inti, kemudian installer memasang XFCE.
- **Nano** — sekitar 170 MB; rootfs paling ringkas, kemudian installer memasang XFCE.

Ukuran hanya perkiraan dan dapat berubah mengikuti rilis Kali. Ketiganya ditujukan untuk Termux pada perangkat **ARM64 (aarch64)**.

## Persiapan

1. Pasang Termux dari sumber resmi yang masih didukung.
2. Pasang aplikasi Termux:X11 yang kompatibel.
3. Siapkan koneksi internet stabil dan ruang kosong sekitar 12 GB.
4. Pastikan perangkat memakai Android ARM64.

## Menjalankan installer

Buka Termux di folder repository, lalu jalankan:

```bash
chmod +x kali-instan.sh
bash kali-instan.sh
```

Menu pilihan akan tampil seperti berikut:

```text
1) Full
2) Minimal
3) Nano
```

Masukkan angka 1, 2, atau 3. Tekan Enter untuk memilih Full (default). Berikutnya masukkan username dan password Kali. Biarkan Termux terbuka selama proses instalasi; proses dapat memakan waktu 15–40 menit atau lebih.

## Perintah setelah instalasi

```bash
kali        # masuk sebagai user biasa
kali -r     # masuk sebagai root
kali-gui    # jalankan desktop XFCE melalui Termux:X11
```

Pastikan Termux:X11 terpasang. Jika Android menghentikan proses di latar belakang, atur baterai Termux ke **Unrestricted** melalui Settings > Apps > Termux > Battery.

## Catatan keamanan

- Installer mengunduh rootfs NetHunter dari server Kali dan memeriksa checksum SHA256SUMS bila entri tersedia.
- Password default di script adalah `123456`; password ini lemah. Ganti dengan password kuat saat instalasi atau segera jalankan `passwd` di Kali.
- Script menyiapkan rootfs di `~/kali-arm64` dan membuat launcher di `$PREFIX/bin`.
- Periksa dan pahami script sebelum menjalankannya. Gunakan hanya pada perangkat milik sendiri.
- Log instalasi berada di `~/kali-instan.log`. Untuk melihat error terakhir:

```bash
tail -n 40 ~/kali-instan.log
```

Installer ini menggunakan proot, bukan dual-boot atau instalasi native Kali. Hasilnya dapat berbeda menurut versi Termux, Termux:X11, repositori paket, dan perangkat.
