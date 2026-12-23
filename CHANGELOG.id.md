## v1.6.0

Clear terbaikmu kini tersimpan, level demi level.

### Fitur baru

- **Bintang level tersimpan.** Menang mencatat satu sampai tiga bintang dari sisa HP tembok, dan replay yang lebih baik hanya bisa meningkatkannya. Level yang sudah selesai menampilkan bintangnya di peta dan bisa dimainkan ulang dengan mengetuk nodenya, tanpa mengubah level aktifmu. Save progres kini memakai skema versi 2, dengan migrasi aman untuk save lama.

## v1.5.11

Batch optimasi: alokasi lebih sedikit, kerja startup lebih ringan, rasa sama di frame rate berapa pun.

### Peningkatan

- **Level spec di-cache.** `levelSpec()` murni, jadi hasilnya di-memoize di cache terbatas alih-alih dihitung puluhan kali per build peta.
- **Startup lebih ringan.** Database time zone penuh tidak lagi diinisialisasi (hanya UTC yang dipakai), dan setup notifikasi berjalan setelah frame pertama alih-alih memblokir `runApp`.
- **Gerak bebas frame rate.** Drag partikel dan coin flyer memakai easing berbasis delta time, jadi perangkat 60 Hz dan 120 Hz terasa sama.
- **Kilatan tembok di-cache.** Gradient radial di balik pukulan tembok hanya dibuat ulang saat alpha terkuantisasi atau tinggi layar berubah.

## v1.5.10

Separuh sisa backlog audit: data, penjaga penyalahgunaan, proyektil dan kepercayaan CI.

### Peningkatan

- **Doubler per percobaan.** Satu charge doubler dipakai per percobaan yang menghasilkan sesuatu (menang, kalah atau quit), bukan sekali per kemenangan, jadi run yang gagal tidak lagi memegang x2 gratis. Durasi x2 tetap sepanjang percobaan.
- **Save yang bisa dipulihkan.** Save korup disalin ke `mortmure_save_v1_corrupt` sebelum app jatuh ke default, dan setiap save valid disimpan sebagai `mortmure_save_v1_bak`.
- **Penjaga jam.** Timestamp roda atau last-seen di masa depan ditarik ke waktu sekarang saat load, dan penanda hari monotonik mencegah hadiah harian diklaim ulang dengan memundurkan jam.
- **Teks jujur.** Sumber gem kini menyebut roda, hadiah harian dan pencapaian (panel kaca memang tidak pernah memberi gem), dan tip QUAKE sesuai dengan gerakannya.
- **Damage proyektil terkalibrasi.** Field `dmgMul` yang tidak pernah dibaca dihapus; flame, blackhole, shuriken dan boomerang mendapat skala damage dari hasil ukur rasio kill mereka.
- **CI ter-pin.** Workflow mendeklarasikan `contents: read` dan semua action di-pin ke commit SHA.

### Catatan

- Penyetelan balance sengaja tidak ada di rilis ini: model di audit itu sendiri saling bertentangan (model ekonomi bilang level akhir terlalu sulit, bot bidikan sempurna bilang terlalu longgar), jadi butuh playtest di perangkat nyata sebelum kurva disentuh.

## v1.5.9

Batch P0 dan P1 dari audit kedua.

### Perbaikan bug

- **Boss charge tetap di layar.** Charge boss kini berhenti di tembok, jadi tidak bisa tenggelam di bawahnya dan menggerus tembok sementara semua tembakan meleset.
- **Boomerang dan shuriken kembali.** Peluru returning berbalik di jangkauan (atau di horizon) lalu mengejar prajurit, dan bisa mengenai zombie yang sama lagi saat kembali.
- **Roda berhenti di hadiah sebenarnya.** Pointer tidak lagi ikut berputar, dan sudut akhir dihitung dari segmen yang menang, bukan nilai acak.
- **Musik peta setelah resume.** Peta tidak lagi menyinkronkan musik atau membuka dialog offline saat battle sedang di atasnya.
- **Musik di background.** Musik berhenti saat app meninggalkan foreground dan lanjut saat kembali, dan sintesis musik yang lambat tidak bisa lagi menimpa pilihan track yang lebih baru.
- **Musik boss setelah retry.** RETRY memutar lagi trek battle area.
- **Lore terbuka dengan benar.** Zombie muncul sesuai area unlock-nya sendiri (daftarnya tidak urut), dan boss memakai aturan discovery yang sama dengan koleksi.
- **Tombol PLAY tertimpa.** Offset zigzag kini menggeser seluruh baris level, jadi node level tidak pernah menyelip di bawah PLAY.
- **Kartu baru selamat dari restart.** Kartu yang terlihat disimpan setelah ditambahkan.
- **Progress bar boss.** Mencapai 100% begitu boss muncul.
- **Nuke vs bomber.** Bomber yang mati oleh nuke tidak lagi melukai tembok saat mati.
- **Coin flyer** kini terbang ke penghitung koin di kanan atas.
- **Pesan inline di sheet.** Error pembelian di sheet store dan skin ditampilkan di dalam sheet, bukan SnackBar tersembunyi di belakangnya.

## v1.5.8

Angka seumur hidupmu akhirnya punya tempat.

### Peningkatan

- **Statistik seumur hidup di settings.** Kill, kemenangan, level terbaik, boss terkalahkan dan pencapaian yang diklaim tampil di bawah toggle, memakai penghitung yang sama dengan pencapaian.

## v1.5.7

Layar hadiah harian kini sesuai dengan yang benar-benar dibayar saat klaim.

### Perbaikan bug

- **Streak harian jujur.** Setelah melewatkan sehari, sheet masih menyorot hari streak lama padahal klaim diam-diam mengulang dari hari 1. Keduanya kini memakai satu aturan: streak hanya lanjut bila klaim terakhir hari ini atau kemarin, dengan unit test.

## v1.5.6

Panel pause kini menunjukkan apa yang hilang kalau keluar.

### Peningkatan

- **Ringkasan pause.** Panel pause menampilkan zombie tumbang, koin run ini dan sisa HP tembok, jadi RESUME atau QUIT jadi pilihan yang sadar.

## v1.5.5

Alokasi paint terakhir keluar dari jalur battle per frame.

### Peningkatan

- **Tanpa alokasi paint per frame.** Glow tembok, retakan tembok, garis tepi gate dan retakan gate memakai ulang paint scratch bersama, jadi jalur panas tidak mengalokasi apa pun saat menggambar.

## v1.5.4

Pencapaian kini menghitung semua kill, dan piala memberi tahu saat ada yang menunggu.

### Peningkatan

- **Badge piala.** Titik merah di tombol piala muncul selama ada pencapaian yang siap diklaim, dan hilang setelah diklaim.
- **Semua kill dihitung.** Zombie yang mati di run yang kalah tidak pernah masuk ke total kill, jadi pencapaian kill hanya maju dari kemenangan. Sekarang semuanya dihitung.

## v1.5.3

Delapan pencapaian membuat statistik jangka panjangmu punya hadiah.

### Fitur baru

- **Pencapaian.** Tombol piala di peta membuka sheet berisi delapan target dari statistik yang sudah ada (kemenangan, kill, level terbaik, boss terkalahkan), masing-masing dengan progress bar dan hadiah koin atau gem sekali klaim. Target yang sudah diklaim tersimpan.

## v1.5.2

Animasi roda kini berjalan di jam frame.

### Peningkatan

- **Animasi roda yang benar.** Roda keberuntungan berputar dengan AnimationController, bukan loop timer 16 ms buatan sendiri, jadi mengikuti refresh layar, ikut pause bersama sheet, dan tidak mungkin hidup melebihi widget-nya. Muka roda juga berhenti repaint saat berputar (rotasi hanya transform).

## v1.5.1

Koin offline tidak lagi bergantung pada cold start.

### Perbaikan bug

- **Hadiah offline saat resume.** Pengecekan selamat datang kembali hanya jalan saat peta pertama dibuka, jadi resume setelah berjam-jam di background tidak membayar apa pun. Sekarang dicek ulang saat resume (handler pause sudah mencatat waktunya), dengan test lifecycle.

## v1.5.0

Sisa backlog audit, ditutup.

### Peningkatan

- **Audio sopan.** Game membaur dengan musik pemain alih-alih mengambil audio focus dan menjeda musiknya.
- **Loop musik mulus.** Panjang musik kelipatan bulat beat dan ujungnya crossfade ke awal, menghapus klik di setiap titik loop.
- **Suara di tempat yang belum ada.** Membeli upgrade dan skin memutar suara buy, klaim hadiah harian atau offline memutar suara coin, dan satu suara tak terpakai dihapus.
- **Pause nyaman.** Tombol pause kini punya target tap 48 dp, dan beberapa label kecil penting (cooldown roda, tip boss, hint tutorial) naik satu tingkat.
- **Spawn lebih murah.** Roll acak per spawn memakai RNG hash bersama, jadi tidak ada Random yang dialokasi untuk tiap zombie, kill atau gate.
- **Streak harian aman kalender.** Kemarin dihitung dari tanggal kalender, jadi streak selamat melewati perubahan daylight saving.
- **Repo bersih.** Gambar kegagalan golden test yang ter-commit dihapus (dan di-ignore), dan iOS mendeklarasikan portrait saja, sesuai kunci runtime.

## v1.4.3

Save yang korup tidak bisa lagi menimpa dirinya setengah-setengah.

### Perbaikan bug

- **Pemuatan save atomik.** Field diterapkan satu per satu, jadi save yang gagal di tengah menyisakan state parsial yang kemudian ditulis balik menimpa aslinya. Sekarang semuanya diparse dulu dan baru diterapkan bila valid semua, dengan regression test.

### Peningkatan

- **Versi skema.** Save kini mencatat versi skema, jadi perubahan berikutnya bisa migrasi save lama alih-alih menebak.

## v1.4.2

Level boss tidak bisa lagi berakhir sebelum boss muncul.

### Perbaikan bug

- **Boss terlewat.** Waktu kemunculan boss dihitung dari jumlah zombie, bukan jadwal spawn, dan lapangan kosong dianggap menang walau boss belum muncul. Sekarang boss muncul sesuai jadwal sebenarnya dan level boss hanya berakhir setelah boss muncul (dan mati), dengan unit test.

## v1.4.1

Meninggalkan aplikasi kini menjeda pertarungan.

### Peningkatan

- **Auto pause saat background.** Berpindah dari game menjeda battle, jadi kembali tidak pernah melemparmu ke pertarungan yang masih berjalan. Ada test lifecycle untuk ini.

## v1.4.0

Pass audit penuh: ekonomi adil, satu tata letak untuk semua layar, turret membidik dan frame lebih ringan.

### Fitur baru

- **Critical hit.** 1 dari 8 tembakan kini crit dengan damage ganda plus ledakan partikel dan tulisan CRIT!, sesuai yang selama ini dijanjikan README.

### Peningkatan

- **Satu tata letak battle di semua HP.** Tembok, prajurit dan horizon dijangkarkan ke tepi bawah, jadi jalur zombie selalu 310 unit dan tidak memendek di layar tinggi (di 20:9 dulu hanya 46% panjang 16:9). Perubahan ukuran jendela saat run ikut menyinkronkan geometri.
- **Turret benar-benar membidik.** Tembakan turret mengarah ke target terdekat, bukan lurus ke atas, jadi track upgrade turret terasa.
- **Ekonomi lebih bersih.** Koin dibayar sekali per run walau sudah revive, dan kalah setelah revive tidak dihitung sebagai retry kedua. Hanya spin gratis yang mereset cooldown roda. Iklan hadiah placeholder dan panel admin kini hanya ada di build debug.
- **Kurva kesulitan di-taper.** HP zombie dan damage tembok tetap tajam di awal tapi beralih ke 1.075 dan 1.07 per level setelah level 25, jadi late game tetap bisa dimenangkan. Kecepatan rage boss dibatasi 2x dan minion hasil summon hanya memberi seperempat koin.
- **Frame ringan.** Tidak ada lagi salinan list per tembakan, layer zombie phase dibatasi ke kotak zombie bukan layar penuh, sintesis musik jalan di isolate, dan kualitas adaptif kini bisa pulih di layar 60 Hz.
- **Battle lebih kokoh.** Frame panjang dipecah jadi sub-step agar tembakan cepat tidak menembus zombie kecil, sentuhan langsung mengarah saat jari turun, dan tombol back membuka panel pause alih-alih membuang run.

## v1.3.13

Tombol revive tidak lagi menjanjikan revive yang tidak bisa dibayar.

### Peningkatan

- **Tombol revive jujur.** Dengan gem kurang dari 15 kini tertulis NEED 15 GEMS dan tombolnya nonaktif, alih-alih tampak aktif tapi diam, dengan unit test untuk label dan aturan aktifnya.

## v1.3.12

Screen reader akhirnya bisa menyebut kontrol yang hanya berikon.

### Peningkatan

- **Label semantik.** Tombol settings, semua tombol tool (store, roda, harian, skin, boss, lore) dan tombol pause battle kini punya label yang jelas, dengan test semantik.

## v1.3.11

Combo kill kini terlihat selama menambah koinmu.

### Peningkatan

- **Pill combo.** HUD battle menampilkan "xN COMBO" mulai combo x2, jadi bonus koin yang memang sudah diberikan combo tidak lagi tersembunyi, dengan unit test untuk labelnya.

## v1.3.10

Kartu upgrade memberi tahu saat koin kurang.

### Peningkatan

- **Umpan balik upgrade jelas.** Mengetuk upgrade senjata, tembok atau turret yang belum mampu dibeli kini menampilkan "Not enough coins" alih-alih diam saja, dengan widget test. Ini melengkapi umpan balik yang sama untuk skin dan paket di store.

## v1.3.9

Battle yang di-pause berhenti memakan frame.

### Peningkatan

- **Ticker dimute saat pause.** Loop battle kini berhenti menjadwalkan frame saat panel pause terbuka, alih-alih menjalankan callback ticker tiap frame lalu membuangnya. Regression test memastikan frame berhenti saat pause dan kembali setelah resume.

## v1.3.8

Store memberi tahu saat paket koin belum terjangkau.

### Peningkatan

- **Umpan balik paket jelas.** Mengetuk paket koin yang belum mampu dibeli kini menampilkan "Not enough gems" alih-alih diam saja, dengan widget test.

## v1.3.7

Penghasilan offline tidak bisa lagi hilang karena ketukan nyasar.

### Perbaikan bug

- **Hadiah offline tak terklaim.** Dialog selamat datang kembali bisa ditutup dengan mengetuk di luar (atau tombol back), diam-diam membuang koinnya. Satu-satunya jalan keluar sekarang adalah CLAIM, dengan regression test.

## v1.3.6

Layar skin memberi tahu saat skin belum terjangkau.

### Peningkatan

- **Umpan balik pembelian jelas.** Mengetuk skin yang belum mampu dibeli kini menampilkan "Not enough coins or gems" alih-alih diam saja, dengan widget test.

## v1.3.5

Menutup roda saat masih berputar tidak lagi crash.

### Perbaikan bug

- **Spin roda setelah ditutup.** Menutup roda keberuntungan saat masih berputar memanggil setState pada sheet yang sudah dibuang. Animasi sekarang berhenti diam-diam, dengan regression test.

## v1.3.4

Mengetuk pengingat membawamu ke layar yang dimaksud.

### Peningkatan

- **Deep link pengingat.** Ketukan pada pengingat harian atau roda langsung membuka layar itu, baik dari app yang belum berjalan maupun saat game sedang berjalan. Pengingat comeback cukup membawamu kembali ke peta.

## v1.3.3

Musik menu kembali setelah battle, dan pengaturan MUSIC kini bekerja langsung.

### Perbaikan bug

- **Musik menu dipulihkan.** Kembali dari battle sekarang mengembalikan pemutaran ke trek menu untuk area saat ini, bukan membiarkan musik battle berputar terus di peta.
- **Toggle MUSIC langsung.** Mematikan musik menghentikan pemutaran segera, dan menyalakannya kembali melanjutkan trek yang sedang diputar.

## v1.3.2

HUD battle berhenti membangun ulang pohon widget setiap frame.

### Peningkatan

- **Pemisahan repaint HUD.** Painter repaint lewat notifier setiap frame sementara HUD diperbarui 15 fps, jadi satu tick tidak lagi membangun ulang seluruh pohon layar di HP kelas bawah.

## v1.3.1

Alokasi terakhir hilang dari penggambar zombie, dan layar akhir berhenti repaint.

### Peningkatan

- **Tanpa alokasi paint per zombie.** Garis tepi, cincin boss dan aksesoris sekarang memakai ulang paint scratch bersama, dan cuaca menipis di level kualitas lebih rendah.
- **Layar akhir idle.** Setelah sisa efek reda, panel kemenangan dan kekalahan tidak lagi repaint 60 frame per detik di balik overlay.
- **Docs dan CI.** Pohon proyek di kedua README diperbaiki (sebelumnya ter-encode ganda) dengan hitungan yang benar dan file meta baru, dan action workflow naik ke v5.

## v1.3.0

Koleksi boss, notifikasi pengingat dan renderer battle yang lebih cepat.

### Fitur baru

- **Koleksi boss.** Semua 40 boss dengan potret, status terkunci atau terkalahkan, dan tip untuk setiap gerakan, termasuk gerakan strafe yang sebelumnya belum punya entri.
- **Notifikasi pengingat.** Pengingat OS opsional (mati secara default) untuk hadiah harian, spin roda gratis dan kembali setelah jeda.

### Peningkatan

- **Performa HP kelas bawah.** Latar statis direkam sekali lalu diputar ulang, paint dan layout teks dipakai ulang bukan dialokasi per frame, efek dibatasi, dan kualitas turun otomatis saat frame time panjang.

## v1.2.8

Menu sekarang terdengar seperti area tempatmu berada.

### Peningkatan

- **Musik menu per area.** Trek peta bergeser nada mengikuti tema area, sama seperti trek battle.

## v1.2.7

Setiap desain boss sekarang punya kehadirannya sendiri.

### Peningkatan

- **Aura per boss.** Aura boss bergilir empat palet warna dan tempo denyut per desain, di atas kulit, pakaian dan aksesorinya sendiri.

## v1.2.6

Setiap area sekarang terdengar berbeda.

### Peningkatan

- **Musik per area.** Trek battle bergeser nada mengikuti tema area, jadi masing-masing dari 8 pemandangan punya nadanya sendiri.

## v1.2.5

Darah, percikan dan serpihan sekarang terbang ke arah pukulan.

### Peningkatan

- **Partikel berarah.** Partikel cepat memanjang jadi garis, jadi setiap hantaman terbaca sebagai cipratan, bukan titik.

## v1.2.4

Sentuhan kecil yang membuat pertarungan terasa fisik.

### Peningkatan

- **Suara tembok dipukul.** Setiap pukulan ke tembok berbunyi, dibatasi agar kerumunan tidak jadi bising.
- **Prajurit lebih detail.** Sepatu bot, sabuk dan ransel di belakang badan.

## v1.2.3

Boss sekarang tampil dan terdengar seperti boss.

### Peningkatan

- **Kehadiran boss.** Aura berdenyut, cincin di tanah dan duri bahu membedakan boss dari gerombolan.
- **Musik boss.** Trek yang lebih gelap dan cepat mengambil alih saat boss muncul.

## v1.2.2

Pertarungan terasa lebih berbobot: tembakan membuat zombie terhuyung dan penyerang menekan ke tembok.

### Peningkatan

- **Hit stun.** Tembakan beruntun sebentar membuat langkah zombie terhuyung.
- **Wall lunge.** Zombie yang menekan tembok ikut mendorong di setiap pukulan.

## v1.2.1

Mode tanpa akhir tetap menantang: kurva gerombolan sekarang naik sedikit lebih keras di akhir.

### Peningkatan

- **Kurva level akhir.** Pertumbuhan HP zombie dinaikkan sedikit agar gear referensi maksimal tidak lagi menyapu area dalam dengan mudah, diverifikasi lewat bot 160 level.

## v1.2.0

Tampilannya menyusul gamenya: seni zombie buatan sendiri, pemandangan hidup dan efek yang lebih kuat.

### Fitur baru

- **Seni zombie dibangun ulang.** Setiap zombie sekarang punya siluet ber-outline, shading dua nada, kaki melangkah, tangan menjulur dengan telapak, rahang bergigi dan mata menyala, plus helm, kerucut, perisai, bom, tanduk, jubah atau mahkotanya.
- **Aura boss.** Boss yang memasang perisai berkedip jelas, dan yang memudar atau melambat ikut bersinar.

### Peningkatan

- **Pemandangan hidup.** Cahaya lembut di dekat tembok, vignette halus, dan lapisan cuaca per tema (hujan, salju, bara, daun beterbangan, kabut, abu, spora, percikan).
- **Juice lebih kuat.** Pop text membesar melewati ukuran normal lalu miring saat muncul, setiap proyektil meninggalkan jejak gerak, dan senjata prajurit mundur dengan muzzle flash berbentuk bintang.
- **Tembok lebih kokoh terlihat.** Tembok lebih tinggi, dengan bayangan kontak dan garis cahaya atas supaya terbaca di atas tanah.
- **Zombie lebih besar.** Zombie digambar lebih besar, mendekati kehadiran visual game aslinya.

## v1.1.0

Gerombolan jadi lebih kuat dan gamenya lebih dalam: musuh, boss, cuaca dan boost baru.

### Fitur baru

- **Horde director.** Percobaan pertama yang terlalu mudah sekarang memanggil horde bonus zombie yang lebih kuat dan bernilai koin ganda.
- **Boost retry.** Setelah gagal, percobaan berikutnya di level itu menembak sedikit lebih keras, tanpa pemberitahuan.
- **VIP pass.** Tujuh hari seharga 150 gem: +50% koin dari setiap zombie.
- **Doubler koin.** Roda bisa memberi 2x koin untuk tiga kemenangan berikutnya.
- **Spin roda tambahan.** Spin iklan berhadiah (placeholder sampai ad SDK terhubung) dan golden spin seharga 10 gem yang selalu memberi koin x3.
- **Cuaca.** Setiap tema punya lapisan cuacanya sendiri: hujan, salju, bara, kabut, spora dan lainnya.
- **Intro.** Tiga halaman singkat saat pertama membuka game menjelaskan tembok, membidik dan upgrade.
- **Kartu zombie baru.** Kemenangan yang memperkenalkan zombie baru menampilkan namanya sekali.
- **Intel boss.** Horde file menampilkan kemampuan setiap boss yang sudah ditemukan.
- **Panel admin.** Shortcut developer tersembunyi di balik long-press versi di Pengaturan.

### Peningkatan

- **Lebih banyak konten.** 41 senjata, 40 tipe zombie, 40 desain boss dan 13 kemampuan boss (slam, heal, shield dan curse ikut bergabung).

## v1.0.0

Mortmure hadir: pertahankan tembok dari gerombolan zombie dalam game wave-defense mobile yang sepenuhnya offline.

### Fitur baru

- **Pertarungan mempertahankan tembok.** Geser untuk membidik, senjata menembak otomatis, dan setiap zombie yang mencapai tembok menggerus kekuatannya.
- **40 senjata dengan 15 jenis proyektil.** Batu, bumerang, tombak, api, roket, granat, black hole, laser, rail shot, petir berantai dan lainnya, satu senjata baru per area.
- **22 tipe zombie.** Runner, brute, spitter, bershield, berarmor, bomber, flyer, wraith yang bisa memudar dan lainnya, masing-masing punya rupa dan perilakunya sendiri.
- **10 desain boss dengan kemampuan bergilir.** Charge, ludah asam, summon, cangkang armor, rage, gempa, side dash dan regen, berulang makin kuat setelah 10 area pertama.
- **Turret dan panel kaca.** Turret samping menembak sendiri, dan memecahkan panel kaca memberi heal tembok, koin, nuke, buff koin atau freeze.
- **Combo, critical hit dan revive.** Milestone combo memberi koin lebih, satu revive gratis per pertarungan, dan satu lagi seharga 15 gem.
- **Progresi tanpa batas.** 10 level per area, 40+ area, 8 tema pemandangan, 12 tier tembok dan tiga jalur upgrade (senjata, tembok, turret).
- **Ekonomi meta lengkap.** Koin, gem, hadiah harian 7 hari, roda keberuntungan, penghasilan offline dan 7 skin prajurit.
- **Semua prosedural.** Seluruh seni, efek suara dan musik dihasilkan oleh kode, tanpa aset gambar atau audio.

### Peningkatan

- **Build native.** Seluruh game adalah Flutter dan Dart yang dikompilasi ke kode mesin native di Android dan iOS, bukan web view.
