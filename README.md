# Adventure Rojali (Unity 3D, Android)

Platformer 3D dengan 3 peta: Jakarta (Monas), Candi Borobudur, dan Gunung Bromo. Kumpulkan koin (sekaligus checkpoint), hindari palang merah,
naik platform biru yang bergerak, sentuh tiang emas untuk menang.

Kontrol: geser di sisi kiri untuk bergerak, ketuk sisi kanan untuk lompat.

## 1. Ambil lisensi Unity Personal (sekali saja, butuh PC)
1. Buat akun Unity, pasang Unity Hub, lalu login.
2. Preferences > Licenses > Add > "Get a free personal license".
3. Buka file `Unity_lic.ulf`:
   - Windows: `C:\ProgramData\Unity\Unity_lic.ulf`
   - Mac: `/Library/Application Support/Unity/Unity_lic.ulf`
   - Linux: `~/.local/share/unity3d/Unity/Unity_lic.ulf`

## 2. Isi secrets
Settings > Secrets and variables > Actions > New repository secret:

| Nama | Isi |
|---|---|
| `UNITY_LICENSE` | seluruh isi file `.ulf` |
| `UNITY_EMAIL` | email akun Unity |
| `UNITY_PASSWORD` | password akun Unity |

Jangan pernah commit file `.ulf` atau password ke repo.

## 3. Build
Tab Actions > Build APK > Run workflow (branch `main`). Setelah hijau, unduh
`AdventureRojali-APK` di bagian Artifacts, ekstrak, lalu pasang APK di HP.

Catatan: APK ini untuk uji coba (debug signing). Kalau pemasangan versi baru ditolak,
hapus dulu versi lama. Untuk Play Store perlu keystore sendiri.
