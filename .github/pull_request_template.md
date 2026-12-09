## Ringkasan

<!-- Apa yang diubah dan kenapa. -->

## Modul

- [ ] Garden Setup
- [ ] Garden Planning
- [ ] My Plants
- [ ] Plant Care
- [ ] Garden Journal
- [ ] Core / bersama

## Cara menguji

<!-- Langkah untuk mencoba perubahan ini. -->

## Referensi fitur Garden Planning

- **Cari lokasi dan cuaca:** pengguna mencari kota lalu melihat ringkasan kondisi cuaca lokasi.
- **Rekomendasi tanaman:** aplikasi mengambil data tanaman dari API Perenual berdasarkan kondisi cuaca, menampilkan deskripsi dan kebutuhan tanaman, serta menyarankan pot.
- **Kelola rencana tanam:** pengguna dapat membuat, melihat, mengubah nama dan status, serta menghapus rencana. Ringkasan rencana menampilkan tanaman, kebutuhan pot, dan daftar belanja.
- **Kelola pot:** pengguna dapat menambahkan pot melalui Django Form, memilih bahan pot, lalu mengedit atau menghapus pot. Daftar pot dimuat dan diperbarui menggunakan HTMX.
- **Tambah tanaman ke rencana tanam:** aplikasi menolak penambahan jika lokasi rekomendasi berbeda dari lokasi rencana.
- **Keamanan tampilan:** teks dinamis di-escape sebelum dimasukkan ke HTML; form pot juga membersihkan tag HTML dan konten aktif pada nama pot.

## Screenshot

![Screenshot Garden Planning](../doc/garden-planning.png)
![Card Garden Planning](../doc/garden-planning-card.png)
<!-- Wajib untuk perubahan tampilan. -->

## Checklist

- [ ] `flutter analyze` tanpa error
- [ ] `flutter test` lulus
- [ ] Hanya mengubah folder modul sendiri (atau perubahan `lib/core/` sudah dibahas di grup)
- [ ] Pesan commit mengikuti Conventional Commits
