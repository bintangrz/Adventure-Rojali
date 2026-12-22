# Adventure Rojali — Life-Sim 3D Nusantara

Game **life-sim sandbox open-world 3D** bergaya The Sims dengan peta Nusantara yang menyatu, dibuat memakai **Godot 4.8** (GDScript, 100% prosedural tanpa aset eksternal).

## Dunia & Fitur
- **Satu peta terbuka 512×512 m** berisi 5 distrik yang bisa dijelajahi tanpa loading:
  - Desa Rojali (Jawa) — rumah adat, warung, sumur, taman, kolam
  - Monas Jakarta — monumen, air mancur, kafe, gedung kota
  - Candi Borobudur — candi bertingkat & taman punden
  - Gunung Bromo — kawah & pos pendakian
  - Pantai Bali — pasir, pohon kelapa, gazebo
- **Karakter Sim** dengan 5 kebutuhan: Lapar, Energi, Senang, Sosial, Kebersihan + mood & siklus siang-malam.
- **Interaksi objek & NPC**: tidur, masak/makan, mandi, bersantai, bekerja di warung (dapat Rupiah), ngobrol dengan 6 warga.
- **Mode Bangun [B]**: 16 item katalog (Rumah Jawa, Rumah Modern, Warung, Kasur, Kompor, Sumur, Kolam, Taman, Gazebo, Pohon, dll), pratinjau hijau/merah, putar [R], hapus, saldo Rupiah.
- **Minimap**, peta cepat antar distrik, auto-save ke `user://`.

## Kontrol
| Aksi | PC | Android |
|---|---|---|
| Jalan | Klik tanah / WASD / panah | Ketuk tanah / joystick |
| Putar kamera | Drag / Q, E | Drag |
| Zoom | Scroll | — |
| Interaksi | Klik objek / F | Ketuk objek / tombol Interaksi |
| Mode Bangun | B | Tombol Bangun |
| Putar bangunan | R | Tombol Putar |
| Lompat | Spasi | — |

## Build APK otomatis di GitHub
Tidak perlu lisensi atau secrets tambahan. Setiap push ke `main` (atau tombol **Run workflow** di tab Actions) menjalankan `.github/workflows/build.yml`:
- Mengunduh Godot 4.8-stable Linux + export templates
- Menyiapkan JDK 17, Android SDK, dan debug keystore
- Export `AdventureRojali.apk` (debug signing, untuk uji coba di HP)
- Upload ke **Artifacts → AdventureRojali-APK**

Catatan: APK ditandatangani debug keystore CI yang selalu sama selama workflow ini dipakai, jadi update versi baru tetap bisa dipasang di atas versi lama. Untuk Play Store, ganti ke release keystore milik sendiri.

## Buka di Godot Editor
1. Pasang Godot 4.8 (standard, bukan .NET/Mono).
2. Import folder ini sebagai proyek (`project.godot`).
3. Tekan **F5** untuk bermain, atau **Project → Export → Android** untuk build lokal.
