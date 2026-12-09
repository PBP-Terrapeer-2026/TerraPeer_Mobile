# TerraPeer Mobile

Aplikasi mobile **TerraPeer** berbasis Flutter, dibuat untuk Proyek Akhir Semester mata kuliah Pemrograman Berbasis Platform (PBP) Fasilkom UI, Gasal 2026/2027 — **Kelompok 5F**.

· **Situs web (PWS):** <https://muhammad-farel52-terrapeer.pws.cs.ui.ac.id/>
· **Repositori situs web:** [PBP-Terrapeer-2026/TerraPeer](https://github.com/PBP-Terrapeer-2026/TerraPeer)
· **Desain:** [Figma TerraPeer](https://www.figma.com/design/fZa8nxPXXGqgu0ytl6WFhY/Terrapeer)
· **APK:** _menyusul_
· **Link Video Promosi:** [Video Promosi TerraPeer](https://ristek.link/VideoPBPFinalTerm05)

## Anggota Kelompok

| Nama | NPM | GitHub |
| --- | --- | --- |
| Jotham Seanvedi Takin Allo | 2506584161 | [`seanve1`](https://github.com/seanve1), [`pizzdew`](https://github.com/pizzdew) |
| Ayyasi | 2506550482 | [`Asepgunawan112`](https://github.com/Asepgunawan112) |
| Muhammad Farel Ammar | 2506585731 | [`marlioboro`](https://github.com/marlioboro) |
| Nashri Khalid | 2506657131 | [`nashrikhalid`](https://github.com/nashrikhalid) |
| Adinda Pika Fauziah | 2506533646 | [`pikadinda`](https://github.com/pikadinda) |

## Deskripsi Aplikasi

**TerraPeer** adalah asisten berkebun pribadi yang membantu pengguna menanam tumbuhan sesuai kondisi lingkungannya. Aplikasi ini adalah versi mobile dari situs web TerraPeer (Proyek Tengah Semester), dan memakai data yang sama.

Alur penggunaan:
1. Pengguna membuat profil ruang tanam (Garden Setup).
2. TerraPeer merekomendasikan tanaman yang cocok, lalu pengguna menyusun rencana kebun (Garden Planning).
3. Tanaman yang sudah ditanam dipantau tahap pertumbuhannya (My Plants).
4. Pengguna menjalankan tugas perawatan harian dengan konteks cuaca (Plant Care).
5. Perkembangan tanaman dicatat dalam timeline (Garden Journal).

## Modul dan Pembagian Kerja

| Modul | Penanggung Jawab | Fungsi | Endpoint DRF |
| --- | --- | --- | --- |
| Garden Setup | Jotham Seanvedi Takin Allo | Mengelola profil ruang tanam: jenis ruangan, lokasi, durasi cahaya, media tanam, frekuensi perawatan. | `/api/v1/spaces/` |
| Garden Planning | Ayyasi | Rekomendasi tanaman berdasarkan ruang tanam serta pengelolaan garden plan, tanaman, dan pot. | `/api/v1/plans/` |
| My Plants | Muhammad Farel Ammar | Mengelola tanaman yang sudah ditanam beserta tahap pertumbuhan (Growing, Flowering, Fruiting, Harvesting, Finished) dan statusnya. | `/api/v1/my-plants/` |
| Plant Care | Nashri Khalid | Mengelola tugas perawatan (penyiraman, pemupukan, pemangkasan, inspeksi, ganti pot) dengan kalender mingguan, pengulangan otomatis, dan prakiraan cuaca. | `/api/v1/care-tasks/` |
| Garden Journal | Adinda Pika Fauziah | Mencatat perkembangan tanaman (pertumbuhan, pembungaan, panen, masalah) dalam bentuk timeline. | `/api/v1/journal-entries/` |

Semua endpoint modul mendukung `GET` (list & detail), `POST`, `PUT`/`PATCH`, dan `DELETE`, serta mewajibkan autentikasi. Token didapat dari `POST /api/v1/auth/token/` (body: `username`, `password`).

## Peran Pengguna

1. **Guest**: pengguna yang belum login. Hanya dapat melihat informasi umum aplikasi serta halaman login dan registrasi.
2. **Registered User**: pengguna yang sudah login. Dapat memakai seluruh fitur dan hanya dapat mengakses serta mengelola datanya sendiri (ruang tanam, garden plan, tanaman, tugas perawatan, jurnal).

## Alur Integrasi Data dengan Situs Web (PWS)

Situs web Django: https://muhammad-farel52-terrapeer.pws.cs.ui.ac.id

```
Flutter (widget) ──HTTP + token──▶ Django REST Framework (/api/v1/...) ──▶ database situs web
        ▲                                        │
        └──────────── respons JSON ◀─────────────┘
```

1. Seluruh data disimpan di database situs web Django dari Proyek Tengah Semester. Aplikasi tidak menyimpan data statis.
2. Setiap modul menyediakan endpoint **Django REST Framework** (serializer + viewset) di proyek Django, di bawah prefix `/api/v1/`.
3. Pengguna login dari aplikasi; Django mengembalikan token yang dikirim di header `Authorization: Token <token>` pada setiap request berikutnya. Setiap endpoint hanya mengembalikan data milik pengguna tersebut.
4. Aplikasi memanggil endpoint secara asinkron (`GET`/`POST`/`PUT`/`PATCH`/`DELETE`). Base URL diatur di `lib/core/config/env.dart`.
5. Respons JSON diubah menjadi model Dart, lalu ditampilkan oleh widget. Data yang diubah dari aplikasi langsung terlihat di situs web, dan sebaliknya.

## Sumber Data dan API Publik

Data utama berasal dari database situs web TerraPeer (diakses lewat endpoint DRF di atas). Situs web memakai API publik berikut di sisi server, sehingga hasilnya ikut tersedia untuk aplikasi mobile:

| API | Dipakai oleh |
| --- | --- |
| [Open-Meteo Geocoding](https://open-meteo.com/en/docs/geocoding-api) | Garden Setup, Garden Planning |
| [Open-Meteo Forecast](https://open-meteo.com/en/docs) | Garden Planning, Plant Care |
| [Perenual](https://www.perenual.com/docs/api) | My Plants, Garden Planning |

## Desain

Figma: [TerraPeer](https://www.figma.com/design/fZa8nxPXXGqgu0ytl6WFhY/Terrapeer) (password akses: `TerrapeerPBP5F`). Warna dan tipografi aplikasi mengikuti design system yang sama dengan situs web.

## Unduh Aplikasi

Tautan APK: _menyusul_

## Menjalankan Proyek

```bash
flutter pub get
flutter run                     # memakai situs web di PWS
flutter test
```

Untuk memakai server Django lokal dari emulator Android:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

## Arsitektur

Aplikasi memakai **Clean Architecture** per fitur. Setiap modul punya tiga lapisan, dan dependensi hanya mengarah ke dalam (`presentation` → `domain` ← `data`):

| Lapisan | Isi | Boleh import |
| --- | --- | --- |
| `domain/` | Entity (kelas Dart murni) dan repository abstrak | Tidak ada (tanpa Flutter, tanpa HTTP) |
| `data/` | Model JSON, data source (panggilan API lewat `ApiClient`), implementasi repository | `domain/`, `core/` |
| `presentation/` | Provider (`ChangeNotifier`: state loading / data / error), pages, widgets | `domain/`, `core/` |

Layanan bersama dibuat sekali di `main.dart` (composition root) lalu dibagikan dengan **Provider**. Modul `auth` adalah contoh lengkap ketiga lapisan.

```
lib/
├── main.dart                   # composition root: membuat ApiClient, AuthProvider
├── app.dart                    # MultiProvider + MaterialApp.router + tema
├── core/                       # dipakai bersama oleh semua modul
│   ├── config/env.dart         # base URL API (bisa diganti dengan --dart-define)
│   ├── network/                # ApiClient (token, JSON, timeout) + ApiException (parser error DRF)
│   ├── storage/                # penyimpanan token login
│   ├── router/                 # go_router: route, guard login, transisi halaman
│   ├── theme/                  # warna & tipografi (sama dengan situs web)
│   └── widgets/                # app shell (drawer / navigation rail), loading / error / empty view
└── features/
    ├── auth/                   # login, logout, sesi (contoh referensi)
    ├── home/
    ├── garden_setup/           # Jotham
    ├── garden_planning/        # Ayyasi
    ├── my_plants/              # Farel
    ├── plant_care/             # Nashri
    └── garden_journal/         # Adinda
        ├── domain/{entities, repositories}/
        ├── data/{models, datasources, repositories}/
        └── presentation/{providers, pages, widgets}/
```

### Navigasi dan autentikasi

- **Responsif:** drawer di ponsel, navigation rail di tablet/layar lebar (≥ 840 px), dengan transisi fade antarhalaman.
- **Guest** hanya bisa membuka Home, Login, dan Daftar (akun yang dibuat di aplikasi juga bisa dipakai di situs web). Membuka modul lain akan diarahkan ke Login, lalu otomatis kembali ke modul tersebut setelah berhasil masuk.
- **Token** disimpan di perangkat sehingga pengguna tetap login setelah aplikasi ditutup. Jika server membalas `401` (token kedaluwarsa), pengguna otomatis keluar. Logout juga meminta server menghapus token (`POST /auth/logout/`). Jika permintaan itu gagal (misalnya sedang offline), pengguna tetap keluar di perangkat, tetapi token tersebut masih berlaku di server sampai dihapus.

### Modul My Plants

| Halaman | Route | Isi |
| --- | --- | --- |
| Daftar tanaman | `/my-plants` | Ringkasan (total, aktif, selesai, perlu dicek), pencarian, filter status/tahap/kesehatan, urutan, hapus dengan geser, pilih banyak lalu hapus sekaligus |
| Tambah | `/my-plants/add` | Form dengan saran spesies dari katalog Perenual (lewat server, API key tidak ada di aplikasi) dan foto pertama opsional |
| Detail | `/my-plants/:id` | Tahap pertumbuhan (ganti tahap wajib foto), check-in harian sekali ketuk, diari foto |
| Edit | `/my-plants/:id/edit` | Mengubah nama, spesies, tanggal tanam, catatan |
| Rekap | `/my-plants/:id/recap` | Lama tiap tahap, foto per tahap, awal vs sekarang, persentase check-in sehat |

- **Optimistic UI:** check-in, hapus check-in, hapus foto, hapus tanaman, dan hapus massal langsung terlihat; jika server menolak, perubahan dikembalikan ke posisi semula dan pesannya ditampilkan.
- **Query efisien:** pencarian dan filter dikirim ke server (dengan debounce), dan respons lama yang datang terlambat tidak menimpa hasil yang lebih baru.
- **Foto terlindungi:** foto hanya bisa diunduh dengan token pemiliknya (`AuthenticatedImage`), token tidak pernah dikirim ke host lain, dan cache foto dikosongkan saat logout.
- Data tiap akun dipisah: daftar tanaman dikosongkan saat pengguna lain login.

### Memanggil API dari modul

```dart
// data/datasources/my_plants_remote_data_source.dart
final json = await apiClient.get('/my-plants/');          // GET list
await apiClient.post('/my-plants/', body: plant.toJson()); // POST create
```

Setiap kegagalan dilempar sebagai `ApiException` (berisi `message`, `statusCode`, dan `fieldErrors` per field dari serializer DRF), sehingga semua modul menampilkan error dengan cara yang sama.

## Pengujian

```bash
flutter analyze
flutter test
```

Test mencakup navigasi (drawer, navigation rail, kartu Home), alur login dan daftar (validasi form, kredensial salah, username terpakai, redirect kembali ke modul, logout, token kedaluwarsa), aturan redirect, parser error DRF, `ApiClient` (multipart, foto terlindungi, 401), dan modul My Plants: parser JSON, provider (debounce, filter, rollback optimistic, hapus massal, pemisahan akun), serta widget test tiap halaman dengan repository palsu.

GitHub Actions (`.github/workflows/flutter.yml`) menjalankan `flutter analyze` dan `flutter test --coverage` pada setiap pull request.

## Aturan Kolaborasi

- **Jangan push langsung ke `main`.** Semua perubahan masuk lewat Pull Request dan wajib di-review minimal satu anggota lain.
- Nama branch: `feat/<modul>`, `fix/<modul>`, `docs/<topik>`, `chore/<topik>` (contoh: `feat/my-plants`).
- Pesan commit mengikuti [Conventional Commits](https://www.conventionalcommits.org/): `feat(my-plants): add plant list page`, `fix(router): ...`, `docs: ...`.
- Kerjakan modulmu di `lib/features/<modul>/`. Perubahan di `lib/core/` dibahas dulu di grup karena memengaruhi semua modul.
- Pakai warna dan gaya dari `Theme.of(context)`, bukan warna yang di-hardcode.
- Pakai `LoadingView`, `ErrorView`, dan `EmptyView` dari `lib/core/widgets/state_views.dart` agar tampilan konsisten.
- Navigasi selalu memakai konstanta `AppRoutes`, misalnya `context.go(AppRoutes.myPlants)`.
- Jalankan `flutter analyze` dan `flutter test` sebelum membuka PR.

## AI Usage Disclosure

Tim memakai alat AI sebagai asisten, bukan pengganti pemahaman. Semua perubahan masuk lewat pull request, di-review anggota lain, dan diuji (`flutter analyze`, `flutter test`).

### Base template, My Plants — Muhammad Farel Ammar

- **Alat:** Claude (Anthropic).
- **Penggunaan:** membantu menyusun base template aplikasi (struktur folder per modul, tema dari design token situs web, routing `go_router` dengan drawer/navigation rail responsif, widget state bersama, widget test), modul My Plants (lapisan domain/data/presentation, optimistic UI, upload foto multipart, test), halaman daftar akun, dan README.
- **Strategi prompt:** memberikan ketentuan tugas dan rubrik secara lengkap, meminta perubahan kecil yang di-commit bertahap dengan Conventional Commits, dan meminta setiap perubahan dibuktikan dengan `flutter analyze` dan `flutter test` di mesin sendiri.
- **Keterbatasan yang ditemukan dan perbaikan manual:**
  - Kode awal belum pernah dikompilasi oleh AI; `google_fonts` 9 ternyata membangun helper `TextTheme`-nya di atas paket `material_ui` yang tipenya berbeda dari `TextTheme` Flutter, sehingga tema diubah untuk menerapkan font per `TextStyle`.
  - Kartu modul di halaman Home awalnya memakai tinggi tetap dan overflow 4 px; ditemukan oleh widget test lalu diganti menjadi grid yang tingginya mengikuti konten.
  - AI tidak memiliki akses push ke GitHub; semua push, review, dan merge dilakukan anggota tim.
  - Lingkungan AI tidak bisa mengunduh Flutter SDK, jadi kode My Plants ditulis tanpa dikompilasi; hasilnya diverifikasi dengan `flutter analyze` dan `flutter test` di mesin sendiri serta di GitHub Actions sebelum di-merge.

### Garden Setup — Jotham Seanvedi Takin Allo

Garden Setup merupakan modul untuk mengelola profil ruang tanam (*Growing Space*) milik pengguna. Modul ini membantu pengguna mendefinisikan kondisi lingkungan tempat tanaman akan dibudidayakan sebagai dasar proses rekomendasi dan perencanaan tanaman.

**Implemented Features:**

- **Growing Space Dashboard:** Menampilkan daftar dan ringkasan ruang tanam yang dimiliki pengguna.
- **Environment Filtering:** Memfilter ruang tanam berdasarkan kategori Indoor dan Outdoor.
- **Growing Space Management:** Mendukung operasi Create, Read, Update, dan Delete (CRUD).
- **Location Search:** Mencari lokasi menggunakan Open-Meteo Geocoding melalui Django REST API.
- **Environmental Configuration:** Mengelola jenis ruang, paparan cahaya, durasi sinar matahari, media tanam, akses hujan, kapasitas pot, dan frekuensi perawatan.
- **Growing Space Detail:** Menampilkan informasi lengkap mengenai profil dan kondisi ruang tanam.
- **User Feedback:** Menyediakan loading, empty, error, validation, dan success states.

**API Integration:**

Data Garden Setup dikelola melalui Django REST Framework dengan autentikasi token. Seluruh data disimpan pada database TerraPeer dan disinkronkan antara aplikasi web dan mobile.

Endpoint yang digunakan:

| Method | Endpoint | Fungsi |
| --- | --- | --- |
| GET | `/api/v1/spaces/` | Mengambil daftar ruang tanam |
| POST | `/api/v1/spaces/` | Menambahkan ruang tanam |
| GET | `/api/v1/spaces/{id}/` | Mengambil detail ruang |
| PATCH | `/api/v1/spaces/{id}/` | Memperbarui ruang |
| DELETE | `/api/v1/spaces/{id}/` | Menghapus ruang |
| GET | `/api/v1/locations/search/?q=...` | Mencari lokasi |

**Architecture:**

Implementasi mobile menggunakan Clean Architecture dengan pemisahan Domain, Data, dan Presentation Layer. State management menggunakan Provider, navigasi menggunakan GoRouter, dan komunikasi API menggunakan shared ApiClient.

**AI Usage Disclosure:**

ChatGPT digunakan sebagai tempat untuk saya bertanya untuk bagaimana pengembang kode yang lebih baik, lebih menyesuaikan Figma UI, dan method serta sintaks tertentu. Seluruh implementasi ditinjau, disesuaikan, dan diuji secara manual oleh pengembang modul.

### Garden Planning — Ayyasi
Garden Planning merupakan modul yang digunakan untuk menyusun rencana penanaman (planting plan) milik pengguna. Modul ini membantu pengguna memperoleh rekomendasi tanaman yang sesuai dengan kondisi lingkungan tempat budidaya serta menyimpannya ke dalam daftar rencana tanam pribadi.

Alur kerja dan komponen utama yang dikelola dalam modul Garden Planning meliputi:

- Input lokasi: menerima input lokasi atau tempat penanaman dari pengguna sebagai dasar pencarian.

- Sinkronisasi cuaca (Weather Forecasting API): mencocokkan lokasi pengguna dengan data prakiraan cuaca terkini dari API weather forecasting pada sisi server.

- Rekomendasi tanaman (Perenual API): meneruskan parameter kondisi cuaca tersebut ke API Perenual untuk memunculkan daftar rekomendasi tanaman yang sesuai.

- Keranjang rencana (Garden Plan): pengguna memilih dan memasukkan tanaman hasil rekomendasi ke dalam keranjang bernama Garden Plan.

- Data Garden Planning dikelola melalui Django REST Framework dengan endpoint /api/v1/garden_planning/. Endpoint tersebut menyediakan operasi pengambilan data rekomendasi serta pengelolaan daftar item pada Garden Plan dengan autentikasi pengguna. Data rencana penanaman disimpan pada database situs web TerraPeer dan dapat diakses melalui aplikasi mobile.

### Plant Care — Nashri Khalid

Plant Care membantu pengguna merencanakan dan mencatat perawatan tanaman aktif miliknya (Penyiraman, Pemupukan, Pemangkasan, Inspeksi, dan Ganti Pot) lengkap dengan saran penyesuaian jadwal berbasis prakiraan cuaca harian. Setiap tugas terhubung ke satu tanaman sehingga pengguna dapat melihat pekerjaan yang perlu dilakukan, riwayat perawatannya, serta menyesuaikan jadwal dengan cepat—seperti menunda penyiraman, pemupukan, atau pemangkasan ke besok saat peluang hujan tinggi (≥50%) maupun merawat di pagi/sore hari saat suhu terik (≥32°C).

Cakupan modul Plant Care meliputi:

- **Daftar, kalender mingguan, dan detail tugas.** Setiap tugas memuat judul, jenis tindakan, tanggal pelaksanaan, status (`Pending` atau `Completed`), serta instruksi opsional. Tugas yang masih tertunda diurutkan dari jadwal paling awal dan diberi tanda `Terlambat` jika tanggalnya sudah lewat. Strip kalender 7 hari memudahkan melihat dan menyaring jadwal harian.
- **Pembuatan dan perubahan jadwal.** Pengguna dapat membuat tugas sekali jalan atau berulang (`Sekali`, `Harian`, `Tiap N hari`, atau `Mingguan`) hanya untuk tanaman aktif. Jadwal, instruksi, dan interval tugas yang masih tertunda dapat diubah (interval minimal 1 hari); tugas yang sudah selesai tidak dapat diedit.
- **Penyelesaian, pengulangan, dan tunda cepat (*snooze*).** Saat tugas ditandai selesai, sistem mencatat waktu penyelesaiannya (`completed_at`). Untuk tugas berulang pada tanaman aktif, sistem otomatis membuat satu tugas berikutnya sesuai interval, serta mendukung aksi `Urungkan` (dengan perlindungan konflik `409` jika penerusnya sudah diubah). Pengguna juga dapat menunda cepat (*long-press snooze*) tugas tertunda ke besok disertai aksi `Urungkan`.
- **Penghapusan.** Menghapus tugas berulang yang masih tertunda menghentikan rangkaiannya dan mempertahankan riwayat tugas selesai. Menghapus satu catatan yang sudah selesai hanya menghapus catatan tersebut.
- **Pencarian dan filter fleksibel.** Pengguna dapat melihat tugas lintas semua tanaman maupun per satu tanaman, lalu menggabungkan pencarian *live* (*debounced*), filter waktu (`Semua tanggal`, `Hari ini`, `Mendatang`), jenis tindakan, dan status (`Belum`, `Selesai`, `Semua`).
- **Prakiraan cuaca dan konteks hujan.** Data Open-Meteo menampilkan prakiraan 4 hari (suhu min/maks, peluang hujan, dan curah hujan harian) berdasarkan lokasi dan zona waktu `GrowingSpace` tanaman dalam banner bergradasi sesuai kondisi cuaca, serta menampilkan petunjuk hujan pada tugas penyiraman saat peluang hujan ≥ 50%.

Data tugas tersimpan di database Django TerraPeer. Endpoint DRF `/api/v1/care-tasks/` (beserta `/complete/`, `/undo/`, `/weather/`, dan `/space/`) menyediakan operasi CRUD lengkap dengan akses terbatas pada data milik pengguna yang sudah login. Halaman Flutter dibangun dengan Clean Architecture (`domain`/`data`/`presentation`) dan memakai `ApiClient`, `AppTheme`, serta widget state bersama.

- **Alat AI:** Antigravity dan CodeRabbit (AI PR Review di GitHub).
- **Penggunaan:** memandu dan membantu menyusun endpoint DRF tambahan (`weather`, `space`, filter query, anotasi OpenAPI), implementasi Clean Architecture Flutter, widget interaktif & animasi, serta unit/widget test.
- **Strategi prompt:** menyertakan rancangan Figma tim, spesifikasi Final Term, dan rubrik BRP secara eksplisit; membatasi perubahan ketat pada folder `plant_care` agar bebas konflik
- **Keterbatasan yang ditemukan dan perbaikan manual:**
  - `DropdownButtonFormField` pada form sempat memicu overflow horizontal di widget test hingga diperbaiki dengan `isExpanded: true`, dan `scrollUntilVisible` diarahkan ke `Scrollable.first` karena strip kalender horizontal.
  - CodeRabbit pada PR Django menemukan ketidakkonsistenan timezone UTC vs `Asia/Jakarta` pada filter lintas tanaman (`?overdue=1` dan `?time=today|upcoming`), yang kemudian diperbaiki menggunakan tanggal lokal tiap tanaman (`plant_today`) beserta regression test.
  

### Garden Journal — Adinda Pika Fauziah

Garden Journal membantu pengguna mencatat dan mendokumentasikan perkembangan tanaman yang dimiliki dalam bentuk jurnal digital. Setiap catatan terhubung dengan tanaman tertentu sehingga pengguna dapat melihat riwayat pertumbuhan, pembungaan, pembuahan, panen, maupun permasalahan tanaman dari waktu ke waktu. Modul ini juga menyediakan ringkasan evaluasi bulanan agar pengguna dapat meninjau aktivitas berkebun dan perkembangan tanamannya.

Cakupan modul Garden Journal meliputi:

- *Timeline dan kategori catatan.* Menampilkan riwayat jurnal dalam bentuk timeline yang dikelompokkan berdasarkan tanggal. Pengguna dapat mencatat berbagai jenis peristiwa, yaitu Growth, Flowering, Fruiting, Harvest, Pest / Disease, dan Other. Setiap catatan menampilkan tanaman terkait, tanggal kejadian, judul, dan informasi perkembangan tanaman.
- *Pembuatan dan pengelolaan jurnal.* Pengguna dapat membuat, melihat, mengedit, serta menghapus catatan jurnal. Form pencatatan menyediakan pilihan tanaman dari My Plants, tanggal kejadian, jenis catatan, judul, dan deskripsi. Setiap catatan disimpan sebagai riwayat perkembangan tanaman yang dapat ditinjau kembali.
- *Pencatatan hasil panen.* Untuk catatan bertipe Harvest, pengguna dapat memasukkan jumlah hasil panen beserta satuannya. Modul menyediakan pilihan satuan yang tersedia maupun satuan khusus (custom unit), sehingga pengguna dapat mencatat hasil panen sesuai kebutuhan. Kuantitas panen harus bernilai nonnegatif dan hanya disimpan untuk catatan bertipe panen.
- *Kondisi tanaman dan cuaca.* Pengguna dapat melengkapi jurnal dengan informasi kondisi tanaman serta snapshot cuaca sebagai konteks saat observasi dilakukan. Informasi ini membantu mendokumentasikan keadaan tanaman ketika catatan dibuat.
- *Pencarian dan filter jurnal.* Pengguna dapat mencari catatan berdasarkan nama tanaman atau isi jurnal, serta menyaring riwayat berdasarkan kategori, tanaman, rentang waktu, dan urutan tanggal. Fitur ini memudahkan pengguna menemukan catatan tertentu tanpa harus menelusuri seluruh timeline.
- *Monthly Evaluation.* Menyediakan ringkasan perkembangan kebun berdasarkan bulan yang dipilih, meliputi jumlah catatan, hasil panen, tanaman yang tercatat, dan permasalahan tanaman. Halaman evaluasi juga menampilkan aktivitas berdasarkan minggu, ringkasan berdasarkan tanaman, highlights, serta saran untuk membantu pengguna meninjau perkembangan kebunnya.

Data Garden Journal disimpan pada database Django TerraPeer dan dikelola melalui Django REST Framework dengan endpoint /api/v1/journal-entries/. Endpoint tersebut menyediakan operasi GET untuk mengambil daftar dan detail catatan, POST untuk menambahkan catatan, PUT/PATCH untuk memperbarui catatan, serta DELETE untuk menghapus catatan. Seluruh endpoint menggunakan autentikasi token dan membatasi akses berdasarkan pemilik data. Catatan hanya dapat dihubungkan dengan tanaman milik pengguna yang sedang login.

Implementasi Flutter menggunakan *Clean Architecture* dengan pemisahan domain, data, dan presentation. Lapisan data terdiri dari model JSON, remote data source, dan repository untuk berkomunikasi dengan Django REST Framework melalui shared ApiClient. Lapisan presentation menggunakan Provider untuk mengelola state, pemanggilan data secara asynchronous, serta menampilkan hasil respons JSON melalui widget dan halaman aplikasi. Implementasi ini mencakup halaman timeline, form jurnal, detail catatan, dan evaluasi bulanan.

*AI Usage Disclosure:*

- *Alat:* ChatGPT (OpenAI) dan CodeRabbit (AI PR Review di GitHub).
- *Penggunaan:* ChatGPT membantu proses analisis kebutuhan modul berdasarkan deskripsi Finalterm dan rancangan Figma, debugging, serta penyusunan dan pemeriksaan widget test. CodeRabbit digunakan untuk memberikan masukan melalui automated code review pada Pull Request.
- *Strategi prompt:* memberikan deskripsi proyek, struktur repository, serta konteks kode yang sedang dikerjakan. Pengembangan dilakukan secara bertahap dengan memeriksa hasil implementasi menggunakan flutter analyze dan flutter test.
- *Keterbatasan yang ditemukan dan perbaikan manual:*
  - Perbedaan antara package material_ui dan flutter/material.dart sempat menyebabkan ketidakcocokan tipe widget serta masalah localization pada widget test. Masalah tersebut ditangani dengan compatibility bridge dan penyesuaian import pada test.
  - Beberapa widget test awalnya tidak dapat menemukan field input karena perbedaan tipe widget yang digunakan. Finder test kemudian disesuaikan dan diverifikasi kembali melalui pengujian Flutter setelah integrasi seluruh modul.
