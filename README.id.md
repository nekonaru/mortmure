<div align="center">
  <img src="assets/brand/mortmure_icon_1024.png" alt="Ikon Mortmure" width="120" />
  <h1>Mortmure: Pertahanan Tembok dari Zombie</h1>
  <p><b>Pertahankan tembok dari gerombolan undead dengan senjata yang menembak otomatis,<br/>
  pertahanan yang bisa di-upgrade, dan siege boss tanpa akhir. Sepenuhnya offline.</b></p>

  <a href="https://github.com/nekonaru/mortmure/releases"><img src="https://img.shields.io/github/v/release/nekonaru/mortmure?style=flat-square&color=blue" alt="Release" /></a>
  <a href="https://github.com/nekonaru/mortmure/actions/workflows/build-apk.yml"><img src="https://github.com/nekonaru/mortmure/actions/workflows/build-apk.yml/badge.svg" alt="CI" /></a>
  <img src="https://img.shields.io/badge/Flutter-3.47-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-3DDC84?style=flat-square&logo=android&logoColor=white" alt="Platform" />
  <img src="https://img.shields.io/badge/Status-Active-brightgreen?style=flat-square" alt="Status" />
</div>

<br />

[English](README.md) | **Bahasa Indonesia**

> [!NOTE]
> Mortmure adalah game single player yang tidak pernah butuh internet. Semua seni, suara dan musik dihasilkan oleh kode, dan progresmu tersimpan di perangkatmu sendiri.

---

## Daftar Isi

- [Tentang](#tentang)
- [Fitur](#fitur)
- [Kebutuhan](#kebutuhan)
- [Instalasi](#instalasi)
- [Penggunaan](#penggunaan)
- [Struktur Proyek](#struktur-proyek)
- [Pengembangan](#pengembangan)
- [Pengujian](#pengujian)
- [Integrasi Berkelanjutan](#integrasi-berkelanjutan)
- [FAQ](#faq)
- [Penulis](#penulis)

---

## Tentang

**Mortmure** adalah shooter wave-defense portrait untuk mobile. Kamu berdiri di belakang tembok sementara yang undead muncul dari kabut dan berjalan ke arahmu. Geser jempol untuk membidik: senjatanya menembak sendiri, dan setiap zombie yang mencapai tembok menggerusnya. Di antara level kamu membelanjakan koin untuk tiga jalur upgrade (senjata, tembok, turret), membuka senjata baru di setiap area, dan masuk makin dalam ke siege tanpa akhir dengan boss yang berganti kemampuan. Cocok untuk sesi singkat: satu level hanya beberapa menit, dan semuanya berjalan offline di ponselmu.

> _"Pertahankan garis. Beri makan temboknya."_

---

## Fitur

### Pertarungan

| Fitur | Deskripsi |
|-------|-----------|
| **Pertahankan tembok** | Zombie berbaris dari horizon; apa pun yang mencapai tembok menggerusnya, dan tembok yang runtuh mengakhiri run |
| **Geser untuk membidik** | Geser di mana saja untuk memindahkan prajuritmu; senjata menembak otomatis dengan spread-nya sendiri, jadi membidik berarti memposisikan diri |
| **Turret** | Dua turret samping menembak sendiri dengan membidik zombie terdekat, di-upgrade lewat jalurnya sendiri |
| **Panel kaca** | Tembak panel kaca untuk memecahkannya dan mendapat heal tembok, sekantong koin, nuke, buff koin atau freeze |
| **Horde director** | Percobaan pertama yang terlalu mudah memanggil horde bonus zombie yang lebih kuat dan bernilai koin ganda |
| **Combo dan critical hit** | Kill beruntun menaikkan multiplier combo dengan pengumuman milestone, dan 1 dari 8 tembakan adalah crit dengan damage ganda |
| **Revive** | Satu revive gratis per pertarungan, dan satu lagi seharga 15 gem |
| **Siege boss** | Setiap level ke-10 memunculkan boss dengan gerakan bergilir: charge, ludah, summon, cangkang, rage, gempa, dash, regen |

### Persenjataan

| Fitur | Deskripsi |
|-------|-----------|
| **41 senjata** | Satu senjata baru terbuka di setiap area, dari katapel berkarat sampai senjata event horizon |
| **15 jenis proyektil** | Tembakan lurus, bumerang yang kembali, tombak dan rail yang menembus, api, roket, granat, gravity well, beam dan petir berantai |
| **Kelas berbeda** | Senjata lempar, tali, senapan, launcher, api dan energi masing-masing menembak dan berbunyi berbeda |

### Musuh

| Fitur | Deskripsi |
|-------|-----------|
| **40 tipe zombie** | Runner, brute, spitter, bershield, berarmor, bomber, flyer, wraith yang memudar dan lainnya |
| **Perilaku nyata** | Spitter meludah ke tembok, bomber meledak saat mati, flyer dan wraith berkedip, yang berarmor menahan damage |
| **40 desain boss** | Setiap boss membawa set gerakan berbeda dari 13 kemampuan, dan setelah 40 area pertama mereka kembali lebih kuat |
| **Koleksi boss** | Semua 40 boss dengan potret, status terkunci atau terkalahkan, dan tip untuk setiap gerakan |

### Progresi

| Fitur | Deskripsi |
|-------|-----------|
| **Area tanpa akhir** | 10 level per area tanpa level terakhir; kesulitan terus naik selamanya |
| **8 tema pemandangan** | Dead orchard, graveyard, hollow town, ash ridge, frostfen, rot meadow, sunken ruins, obsidian spire |
| **12 tier tembok** | Dari pagar kayu sampai medan energi, tiap tier digambar dengan gayanya sendiri |
| **Tiga jalur upgrade** | Senjata, tembok dan turret, masing-masing dengan harga yang naik mengikuti pemasukan levelmu |
| **Pola level** | Pola spawn steady, waves, rush, flank, swarm dan finale menjaga level tetap bervariasi |
| **Bintang tersimpan** | Setiap level yang selesai menyimpan rating satu sampai tiga bintang terbaiknya; ketuk nodenya untuk replay dan meningkatkannya |

### Ekonomi dan Meta

| Fitur | Deskripsi |
|-------|-----------|
| **Koin dan gem** | Koin dari kill dan level selesai, gem dari roda, hadiah harian dan pencapaian |
| **Hadiah harian 7 hari** | Streak yang membayar koin sesuai pemasukan dan gem |
| **Roda keberuntungan** | Spin gratis setiap 4 jam, atau 5 gem untuk spin tambahan |
| **Penghasilan offline** | Koin terkumpul saat kamu pergi, hingga 2 jam |
| **Notifikasi pengingat** | Pengingat OS opsional untuk hadiah harian, spin roda gratis dan comeback, mati secara default |
| **VIP pass** | Tujuh hari dengan gem: +50% koin dari setiap zombie, dan roda bisa memberi satu hari VIP |
| **7 skin prajurit** | Skin kosmetik dengan gem atau koin, dua di antaranya punya aura menyala |

### Kreasi

| Fitur | Deskripsi |
|-------|-----------|
| **Seni prosedural** | Setiap zombie, boss, tembok, elemen pemandangan dan prajurit digambar dengan kode vektor, tanpa aset gambar |
| **Audio tersintesis** | Efek suara dan dua trek musik berulang dihasilkan sebagai data WAV saat runtime |
| **Haptics** | Umpan balik getar pada pukulan besar, memakai mesin haptic platform |
| **Cuaca** | Setiap tema punya lapisan cuacanya sendiri: hujan, salju, bara, kabut, spora dan lainnya |
| **Build native** | Flutter dan Dart dikompilasi AOT ke kode mesin native di Android dan iOS, bukan web view |
| **Performa HP kelas bawah** | Latar statis direkam sekali, paint dan layout teks dipakai ulang, dan efek turun otomatis saat frame time panjang |

---

## Kebutuhan

| Dependency | Versi Minimum | Catatan |
|------------|---------------|---------|
| **Flutter** | 3.47 | Channel stable, hanya diperlukan untuk build dari source |
| **JDK** | 17 | Hanya diperlukan untuk build dari source |
| **Android SDK** | Platform stable terbaru | Hanya diperlukan untuk build dari source |
| **Perangkat Android atau emulator** | Android 7.0 (API 24) | Diperlukan untuk menjalankan aplikasinya |

> [!TIP]
> Kalau kamu hanya ingin bermain, kamu tidak perlu Flutter, JDK, atau Android SDK. Unduh APK dari halaman [Releases](https://github.com/nekonaru/mortmure/releases) saja.

### Belum pernah pakai terminal? Mulai di sini

<details>
<summary><b>Cara membuka terminal di Windows</b></summary>

1. Tekan tombol **Windows**, ketik `PowerShell`, lalu tekan **Enter**
2. Jendela biru terbuka. Di sanalah kamu mengetik perintah
3. Setiap perintah `flutter ...` atau `git ...` di panduan ini diketik di jendela itu, lalu tekan **Enter**

</details>

---

## Instalasi

### Opsi A: Unduh APK (paling mudah)

1. Buka halaman [Releases](https://github.com/nekonaru/mortmure/releases)
2. Unduh `app-release.apk`
3. Buka di ponselmu, izinkan instalasi dari sumber tidak dikenal jika diminta
4. Jalankan **Mortmure** dari home screen

> [!IMPORTANT]
> Mortmure tidak butuh izin apa pun selain bawaan, tidak butuh internet dan tidak butuh akun. Di Android 13 ke atas kamu mungkin ditanya soal notifikasi, dan itu opsional.

### Opsi B: Build dari source (untuk development / membaca atau mengubah kode)

#### 1. Ambil kode proyek

<details>
<summary><b>Aku sudah punya Git</b></summary>

```bash
git clone https://github.com/nekonaru/mortmure.git
cd mortmure
```

</details>

<details>
<summary><b>Aku tidak punya Git</b></summary>

1. Buka halaman repository di GitHub
2. Klik tombol hijau **`Code`**, pilih **`Download ZIP`**
3. Ekstrak ZIP ke folder pilihanmu
4. Di terminal, masuk ke folder hasil ekstrak, misalnya:

```bash
cd Downloads/mortmure-main
```

</details>

#### 2. Pasang dependency dan verifikasi

```bash
flutter pub get
flutter analyze
```

> [!IMPORTANT]
> `flutter analyze` harus melaporkan **No issues found**.

#### 3. Build APK

```bash
flutter build apk --release
```

Hasilnya ada di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Penggunaan

### Pertama kali dibuka

1. Buka aplikasinya. Splash singkat langsung menuju peta
2. Ketuk **PLAY** pada level yang disorot
3. Geser di mana saja di medan tempur untuk membidik. Prajuritmu mengikuti jempolmu dan senjatanya menembak sendiri
4. Habisi semua zombie untuk menyelesaikan level, lalu belanjakan koin untuk upgrade sebelum level berikutnya

> [!NOTE]
> Kalau tembok jebol kamu bisa revive sekali gratis dan sekali lagi dengan gem. Koin hasil kill tetap kamu dapat meskipun kalah.

### Pemakaian sehari-hari

- **Upgrade** senjata, tembok dan turret dari tiga kartu di bawah jalur level
- **Belanjakan gem** di store untuk bundel koin, atau untuk skin dan spin roda tambahan
- Buka **roda keberuntungan** tiap 4 jam untuk spin gratis
- Ambil **hadiah harian** sekali sehari agar streak tetap jalan
- Pecahkan **panel kaca** selama pertarungan untuk heal, koin, nuke dan buff

---

## Struktur Proyek

```
mortmure/
├── lib/
│   ├── main.dart                 # entry aplikasi, theme, splash
│   ├── core.dart                 # konstanta ruang desain, RNG, formatting
│   ├── audio/
│   │   └── sound.dart            # efek suara dan musik WAV tersintesis
│   ├── data/                     # konten game statis (tanpa UI)
│   │   ├── levels.dart           # formula level spec dan rencana spawn
│   │   ├── weapons.dart          # 41 senjata dan 15 jenis proyektil
│   │   ├── world.dart            # tema area, tier tembok, skin
│   │   └── zombies.dart          # 40 tipe zombie, 40 desain boss dan 13 gerakan boss
│   ├── game/
│   │   ├── battle.dart           # simulasi pertarungan (logika murni)
│   │   ├── battle_view.dart      # game loop, input, HUD, painter
│   │   ├── art.dart              # gambar prosedural semuanya
│   │   └── fx.dart              # partikel, pop text, gibs, coin flyer
│   ├── meta/
│   │   ├── profile.dart          # save data, upgrade, mata uang, persistence
│   │   ├── reminders.dart        # aturan penjadwalan pengingat (logika murni)
│   │   └── notifications.dart    # layanan penjadwalan notifikasi OS
│   └── ui/
│       ├── screens.dart          # layar peta
│       ├── sheets.dart           # store, roda, harian, skin, koleksi boss, lore, pengaturan
│       └── widgets.dart          # komponen UI bersama dan palet
├── test/                         # test unit, battle dan widget
├── tools/
│   └── generate_icon.ps1         # membuat ulang ikon launcher
├── assets/
│   ├── brand/                    # ikon aplikasi master
│   └── fonts/                    # font display dan notice-nya
├── android/                      # runner Android
├── ios/                          # runner iOS
├── .github/workflows/            # CI
├── pubspec.yaml
├── CHANGELOG.md                  # riwayat rilis (English)
├── CHANGELOG.id.md               # riwayat rilis (Bahasa Indonesia)
├── README.md                     # dokumentasi utama (English)
└── README.id.md                  # dokumentasi (Bahasa Indonesia)
```

---

## Pengembangan

### Menambah senjata

1. Tambahkan entri `Weapon(...)` ke `kWeapons` di `lib/data/weapons.dart`
2. Pilih `kind` dari `kKinds`, atau tambah `WeaponKind` baru dengan `ShotBehavior`-nya
3. Kalau kamu menambah behavior baru, tangani di `_shots()` pada `lib/game/battle.dart`

### Menambah tipe zombie

1. Tambahkan entri `ZombieType(...)` ke `kZombies` di `lib/data/zombies.dart`
2. Isi `from` dengan area pertama kemunculannya, dan flag yang diinginkan (`spit`, `fly`, `phase`, `shield`, `armor`, `blast`)
3. Rupanya digambar oleh `drawZombie()` di `lib/game/art.dart` dari field data itu

### Menyetel kesulitan

Kurvanya ada di `levelSpec()` pada `lib/data/levels.dart`: HP zombie, jumlah, kecepatan tanjakan dan modifier per pola. Harga upgrade diturunkan dari pemasukan level di `lib/meta/profile.dart`, jadi satu kemenangan selalu membeli jumlah upgrade yang kurang lebih sama.

### Membuat ulang ikon aplikasi

```powershell
powershell -ExecutionPolicy Bypass -File tools/generate_icon.ps1
```

> [!WARNING]
> Ikon launcher di `android/app/src/main/res/mipmap-*/` dan `ios/Runner/Assets.xcassets/AppIcon.appiconset/` adalah hasil generate. Jangan edit manual, ubah `tools/generate_icon.ps1` lalu jalankan ulang.

---

## Pengujian

Verifikasi sebelum setiap push, keduanya harus bersih:

```bash
flutter analyze
flutter test
```

| Pemeriksaan | Syarat |
|-------------|--------|
| `flutter analyze` | Harus melaporkan **No issues found** (nol error, nol warning) |
| `flutter test` | Seluruh suite harus lulus |

Suite mencakup invarian kurva level, matematika ekonomi, simulasi pertarungan headless, penyimpanan save dan widget test alur splash ke peta. Lint ditegakkan lewat `analysis_options.yaml` (flutter_lints).

---

## Integrasi Berkelanjutan

| Workflow | Tujuan |
|----------|--------|
| `build-apk.yml` | Analyze, test dan build APK release pada setiap push ke main, pull request dan tag `v*` |

---

## FAQ

<details>
<summary><b>Apakah Mortmure butuh internet?</b></summary>

Tidak. Sepenuhnya offline: tanpa akun, tanpa iklan, tanpa server. Semuanya, termasuk seni, suara dan save, tetap di perangkatmu.

</details>

<details>
<summary><b>Aku tidak bisa menang. Apa yang membantu?</b></summary>

Ulangi level sebelumnya untuk koin lalu upgrade ketiga jalurnya. Upgrade tembok paling penting saat zombie mencapai tembok, dan upgrade turret adalah damage tambahan termurah.

</details>

<details>
<summary><b>Kenapa progres ku hilang?</b></summary>

Progres disimpan di perangkat setelah setiap perubahan. Menghapus data aplikasi, atau install ulang, menghapus save-nya juga.

</details>

<details>
<summary><b>Apakah ada akhirnya?</b></summary>

Tidak. Area berulang dengan tema, boss dan senjata yang bergilir sementara kesulitan terus naik, jadi kamu mendorong sejauh mungkin.

</details>

---

## Penulis

<div align="center">

| [![Nicolas Dwi Dharma](https://github.com/nekonaru.png?size=100)](https://github.com/nekonaru) |
|:---:|
| **Nicolas Dwi Dharma** |
| [github.com/nekonaru](https://github.com/nekonaru) |

</div>
