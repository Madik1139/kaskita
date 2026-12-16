# KasKita – Aplikasi Pencatat Keuangan & Buku Hutang Mandiri (Offline-First)

**Versi Saat Ini:** `1.10.0+26` (e-Statement Bulanan/Tahunan/Kustom Anti-Lag, Sub-Menu Cadangkan & Ekspor, Pusat Bantuan & Welcome Tour, Kirim Masukan, serta Cek Update OTA Otomatis & What's New v1.10.0)  
**Platform:** Android & iOS (Flutter)  
**Penyimpanan:** 100% Lokal / *Standalone* (`SQLite`)

---

## Ringkasan Produk

**KasKita** adalah aplikasi pencatat keuangan harian dan buku hutang-piutang mandiri (*offline-first*) yang dirancang untuk menyelesaikan dua masalah utama:
1. **Memisahkan Arus Kas Dompet vs Konsumsi Riil:** Meminjamkan uang atau menalangi teman tidak lagi mengotori grafik pengeluaran bulanan Anda.
2. **Input Cepat (< 5 Detik) dengan Buku Hutang Pintar:** Satu tombol aksi (`+`) dengan *Custom Integrated Numpad* untuk mencatat pengeluaran, pemasukan, talangan makan bersama (*split expense*), cicilan otomatis (*FIFO*), potong saldo silang (*Auto-Netting*), hingga pelunasan via barang/traktiran.

---

## Arsitektur & Teknologi

* **Framework:** Flutter `3.41+` / Dart `3.11+`
* **State Management:** `flutter_riverpod` (Clean Architecture / *Feature-First Layered*)
* **Database Lokal:** `sqflite` dengan *Unified Ledger & Linked Debt Sub-ledger*
* **Gaya Desain UI/UX:** *Tactile Financial Ledger* (**Anti-AI-Slop** — mendukung *Light Mode* & *Dark Mode*, tipografi *Plus Jakarta Sans* dengan angka sejajar `tabularFigures`, dan *border* `1px solid` tegas)

---

## Dokumentasi

* [PRD – Spesifikasi Kebutuhan Produk](docs/prd_aplikasi_pencatat_keuangan_dan_hutang.md)
* [ERD & Skema Database SQLite](docs/erd_dan_skema_database_sqlite.md)
* [Spesifikasi Teknis & Arsitektur](docs/spesifikasi_teknis_dan_arsitektur.md)
* [Panduan Desain UI/UX (Tactile Financial Ledger)](docs/panduan_desain_ui_ux.md)
* [Buku Panduan Pengguna (Typst User Manual)](docs/user_manual.typ)

---

## Cara Menjalankan Proyek

```powershell
# 1. Ambil semua dependensi paket
flutter pub get

# 2. Analisis kualitas kode
flutter analyze

# 3. Jalankan aplikasi di perangkat / emulator
flutter run

# 4. (Opsional) Kompilasi User Manual Typst menjadi PDF
typst compile docs/user_manual.typ docs/user_manual.pdf
```

---

## Riwayat Versi (Versioning & Changelog)

| Versi | Tanggal | Ringkasan Perubahan |
| :--- | :--- | :--- |
| **`1.10.0+26`** | 16 Des 2026 | **e-Statement Bulanan, Tahunan, & Rentang Kustom Anti-Lag, Penataan Sub-Menu Pengaturan, Pusat Bantuan & Welcome Tour, Kirim Masukan, serta Cek Update OTA Otomatis & What's New:** Memperbaiki proses pembuatan **e-Statement PDF** agar lancar tanpa freeze hingga banyak halaman beserta notifikasi status yang selalu terlihat, sekaligus menambah dukungan periode **Tahunan** (dengan rekap 12 bulan) dan **Rentang Tanggal Kustom**; merapikan menu **Cadangkan & Pulihkan** (`.ZIP` utama + `.JSON`/`.DB` lanjutan) serta **Ekspor Laporan & e-Statement** ke dalam sub-menu tersendiri di Pengaturan; menambahkan **Panduan Singkat Awal (Welcome Tour)** saat instalasi pertama, halaman **Pusat Bantuan & Panduan** (panduan fitur, glosarium istilah, & FAQ), serta menu **Kirim Masukan** (GitHub Issues & Email); dan menghadirkan **cek pembaruan OTA otomatis** saat terhubung internet (mendukung pilihan **Abaikan** maupun **pembaruan wajib**) serta ringkasan **Apa yang Baru (What's New)** setelah memperbarui aplikasi. |
| **`1.9.1+25`** | 16 Des 2026 | **Ukuran Aplikasi Lebih Ringan, Simpan ke Perangkat untuk Semua Ekspor, Status API Key AI, & Perbaikan Scan Struk:** Mengoptimalkan paket instalasi Android terpisah per perangkat agar ukuran unduhan dan penyimpanan jauh lebih hemat (dengan pemilihan otomatis saat cek pembaruan OTA); menambahkan opsi **Simpan ke Perangkat** di samping Bagikan pada seluruh fitur ekspor (**e-Statement PDF/CSV**, **Backup ZIP/JSON/DB**, **Laporan CSV**, dan **Struk Tagihan PNG**); memperbaiki tampilan saat berpindah dompet di menu **e-Statement** agar mulus tanpa melompat; menambahkan indikator status **Tersimpan / Belum Diatur** yang jelas untuk **Gemini API Key** beserta dukungan penuh format key baru (`AQ.`) baik dari Google AI Studio maupun Vertex AI Express Mode; serta mempercepat analisis AI pada **Scan Struk** dan merapikan tombol **Pindai Ulang** agar teks tidak lagi terpotong. |
| **`1.9.0+24`** | 16 Des 2026 | **e-Statement Bulanan (PDF & CSV), Pengingat Harian 2 Jadwal, Tampilan Talangan Berpasangan, & Perbaikan Ganti Tema:** Menambahkan fitur **Ekspor e-Statement Bulanan** bergaya rekening koran (format **PDF** siap cetak dan **CSV** bulanan) dengan pilihan bulan serta dompet yang dapat diakses dari Tab Laporan maupun Pengaturan; mengaktifkan **Pengingat Catat Harian** secara otomatis sejak awal dengan **2 jadwal terpisah (Siang 13:00 & Malam 20:00)** yang masing-masing dapat diatur jamnya atau dinonaktifkan; menampilkan baris **Talangan Teman** secara berpasangan di Beranda (termasuk pemecahan per teman untuk talangan penuh multi-teman) serta tanda masuk (`+`) dan keluar (`-`) pada mutasi kas agar selisih saldo dompet selalu jelas; dan memperbaiki tampilan Beranda agar langsung berubah seketika saat mengganti tema Terang/Gelap tanpa perlu digulir. |
| **`1.8.0+23`** | 15 Des 2026 | **Anggaran Bulanan, Transaksi Berulang, Pengingat Catat Harian, Catat Hutang per Kontak, & Biaya Admin Transfer:** Menambahkan fitur **Anggaran Bulanan per Kategori** di tab Laporan dengan bilah progres konsumsi pribadi dan peringatan batas 80%/100%; menghadirkan **Transaksi Berulang & Tagihan Rutin** (*kost, Wi-Fi, gaji*) lengkap dengan banner catat 1-ketuk saat jatuh tempo di Beranda; menambahkan notifikasi lokal **Pengingat Catat Harian** yang jamnya dapat diatur sendiri di Pengaturan; mempermudah pencatatan **Piutang/Hutang langsung dari Tab Buku Hutang maupun halaman Detail Kontak** (nama teman otomatis terisi); serta menambahkan opsi **Biaya Admin Transfer**, tukar dompet otomatis saat asal & tujuan sama, dan pilihan **Penyesuaian Saldo Dompet** yang otomatis mencatat selisihnya ke buku kas. |
| **`1.7.0+22`** | 15 Des 2026 | **Pencarian Global, Laporan v2, Pemilih Bulan Cepat, & Buku Hutang Pro:** Menambahkan fitur **Pencarian & Filter Multi-Kriteria** di Beranda untuk mencari catatan lintas bulan berdasarkan teks, nama teman, kategori, nominal, jenis, maupun dompet; memperbarui tab **Laporan** dengan **Ringkasan Arus Kas & Rasio Tabungan**, sinkronisasi periode antar-grafik, pilihan mode grafik 6 bulan (**Konsumsi vs Piutang** / **Pemasukan vs Konsumsi**), serta rincian daftar catatan langsung per kategori; menghadirkan pemilih **Bulan & Tahun** cepat, pintasan **Kelola Dompet**, dan penjelasan hitung **Dana Aman & Kekayaan Bersih** di Beranda; serta melengkapi **Buku Hutang** dengan pencarian & pengurutan kontak, jumlah filter, ubah tanggal jatuh tempo langsung pada tagihan aktif, dan opsi **Salin Teks** maupun **Kirim via WhatsApp** pada struk tagihan. |
| **`1.6.1+21`** | 15 Des 2026 | **Catat 1-Ketuk, Keamanan PIN Fleksibel, Perbaikan Integritas Data, & Aksesibilitas:** Mengetuk tombol `+` kini langsung membuka form catat transaksi lebih cepat (tekan tahan `+` untuk pintasan Scan Struk & Catat Suara); menambahkan pengaturan **Jeda Kunci Otomatis** (`Segera`, `30 detik`, `1 menit`, `5 menit`) serta verifikasi PIN sebelum Reset Data atau Pulihkan Cadangan; menampilkan hutang yang jatuh tempo secara lengkap di filter **Jatuh Tempo** Buku Hutang, penguncian visual yang jelas untuk catatan yang sudah memiliki cicilan, opsi **Ganti Foto Saja** tanpa menimpa rincian catatan, dukungan tombol `+/-` saat mengedit saldo dompet minus, perbaikan seleksi lintas tanggal di Kalender & input suara, serta peningkatan kontras warna, ukuran tombol sentuh, ergonomi *Talangi Teman*, dan keterbacaan grafik. |
| **`1.6.0+20`** | 15 Des 2026 | **Talangi Multi-Teman, Tampilan Talangan Penuh, & Edit Massal Catatan:** Fitur *Sekalian Talangi Teman* kini mendukung banyak teman sekaligus dalam satu transaksi dengan pilihan pembagian nominal per orang, tombol **Bagi Rata (+Saya)**, dan **Bagi Rata (Teman)**; catatan talangan penuh 100% kini tetap tampil jelas di Beranda dengan nominal berwarna biru tanpa memengaruhi pengeluaran pribadi maupun laporan; periode Beranda otomatis menyesuaikan ke bulan catatan setelah disimpan; tab **Bulanan** menampilkan penanda aktivitas mutasi dan pintasan ke rincian harian; serta dukungan **Pilih Banyak Catatan** (*tekan tahan*) untuk menghapus atau mengedit tanggal, dompet, dan kategori secara massal. |
| **`1.5.0+19`** | 15 Des 2026 | **Bagikan Gambar Struk dari Aplikasi Lain & Ubah Jenis Transaksi Saat Edit:** Kini Anda dapat membagikan foto struk atau bukti transfer langsung dari galeri atau aplikasi lain ke KasKita untuk langsung dipindai secara otomatis (tetap aman menunggu PIN terbuka jika kunci aplikasi aktif), mengubah jenis transaksi secara langsung saat mengedit catatan (*Pengeluaran*, *Pemasukan*, *Piutang*, atau *Hutang*) tanpa perlu menghapus dan mencatat ulang, serta mencatat, mentransfer, dan melunasi hutang lebih cepat tanpa dialog konfirmasi saldo minus. |
| **`1.4.3+18`** | 08 Des 2026 | **Perbaikan Tampilan Filter Bulan di Header:** Merapikan ukuran dan posisi tombol filter bulan di pojok kanan atas Beranda agar garis tepi bawahnya tampil utuh, tidak terpotong, dan tetap nyaman disentuh termasuk pada ukuran teks besar. |
| **`1.4.2+17`** | 08 Des 2026 | **Penyempurnaan Pengalaman Catat, Aksesibilitas, & Tampilan:** Mempercepat penyimpanan transaksi tanpa langkah berulang saat melewati pilihan dompet atau kategori, menjaga posisi daftar saat berpindah tab, menampilkan tombol simpan dengan jelas saat mengetik, memperbaiki tampilan pesan kesalahan serta alur transfer, scan struk, suara, dan pengaturan AI, menyempurnakan grafik laporan, struk tagihan, serta pemisahan tombol reset data di Pengaturan, sekaligus meningkatkan keterbacaan warna, dukungan ukuran teks besar, dan getar halus pada tombol angka. |
| **`1.4.1+16`** | 08 Des 2026 | **Perbaikan Kalender, Navigasi Periode, & Tampilan Form:** Memperbaiki tampilan transaksi pada kalender dan perpindahan antar-bulan maupun antar-tahun agar selalu akurat dan bebas lompatan halaman, memastikan daftar transaksi ikut segar otomatis setelah pemulihan atau reset data, merapikan tata letak form catat transaksi beserta tombol **Tambah deskripsi** yang otomatis menggulir saat mengetik, serta mengubah pilihan sumber gambar scan struk (**Kamera** & **Galeri**) menjadi grid dua kolom kiri–kanan. |
| **`1.4.0+15`** | 08 Des 2026 | **Animasi Halus, Ikon Kategori, & Deskripsi Opsional:** Transisi mulus dan responsif di seluruh aplikasi saat berpindah tab, membuka halaman dan form transaksi, memunculkan dialog konfirmasi, bottom sheet, maupun mengganti panel input; daftar catatan kini menampilkan ikon kategori berwarna dengan posisi catatan yang lebih rapi dan sejajar ke kanan; serta penambahan isian **Deskripsi** opsional model terlipat (*Tambah deskripsi*) untuk mencatat rincian tambahan transaksi tanpa memperlambat pencatatan cepat dan ikut tersimpan pada ekspor CSV maupun cadangan data. |
| **`1.3.2+14`** | 08 Des 2026 | **Perbaikan Gemini API Key & Akurasi Scan Struk:** Mendukung format baru kunci API Google AI Studio agar dapat langsung terhubung dan diverifikasi dengan lancar, serta meningkatkan akurasi pembacaan nominal akhir dan nama toko pada pemindai struk belanja agar tidak tertukar dengan harga sebelum diskon maupun alamat kantor pusat. |
| **`1.3.1+13`** | 08 Des 2026 | **Perbaikan Pembaruan Aplikasi:** Memperbaiki tombol *Unduh / Buka Rilis* pada dialog cek pembaruan agar tautan unduhan aplikasi langsung terbuka dengan lancar, serta merapikan indikator proses pemeriksaan pembaruan. |
| **`1.3.0+12`** | 08 Des 2026 | **Catat via Suara, Scan Struk, & Asisten AI (BYOK):** Tambah transaksi lebih cepat dengan dikte suara dan pemindai struk/gambar otomatis langsung dari pintasan Beranda maupun Form Transaksi, pilihan simpan foto struk pada transaksi (nonaktif secara default agar hemat ruang penyimpanan), dukungan Asisten AI opsional (BYOK Gemini) untuk memahami kalimat kompleks, talangan teman, dan struk buram dengan peralihan otomatis ke mode offline saat tanpa internet, serta opsi cadangan dan pemulihan paket lengkap (`.zip`) yang menyertakan foto struk tersimpan. |
| **`1.2.1+11`** | 08 Des 2026 | **Penguatan Keamanan, Aksesibilitas, Akurasi, & Performa:** Peningkatan keamanan kunci PIN beserta tirai privasi otomatis saat berpindah aplikasi, dialog konfirmasi sebelum menghapus transaksi, mengarsipkan dompet, atau memulihkan cadangan, perbaikan kontras warna Dark Mode serta dukungan pembaca layar dan ukuran teks besar, penjagaan akurasi saldo dan urutan cicilan hutang, penyempurnaan tampilan kalender dan konsistensi bahasa Indonesia/Inggris, serta optimasi kecepatan muat transaksi dan laporan. |
| **`1.2.0+10`** | 07 Des 2026 | **Peningkatan Pengalaman Catat, Beranda, & Laporan:** Kalkulator bawaan langsung di tombol angka, rekomendasi catatan transaksi otomatis, dukungan transaksi hingga saldo minus dengan dialog konfirmasi, tampilan Beranda baru yang lebih ringkas beserta tombol sembunyikan/tampilkan kartu saldo dan pintasan kembali ke bulan ini, grafik donat rincian pengeluaran per kategori di Laporan, serta penyempurnaan daftar kontak pada Buku Hutang dan pilihan kontak saat talangan teman. |
| **`1.1.1+9`** | 07 Des 2026 | **Peningkatan Keamanan, Akurasi, & Performa:** Keamanan PIN 2 langkah dengan penguncian otomatis saat aplikasi ditinggalkan, peningkatan keandalan cadangkan/pulihkan data lokal, proteksi penghapusan kontak dan pengarsipan dompet agar saldo selalu akurat, perbaikan tukar dompet saat transfer, sinkronisasi otomatis pengingat jatuh tempo, bilah progres cicilan pada Buku Hutang, serta peningkatan kecepatan muat daftar transaksi. |
| **`1.1.0+8`** | 13 Nov 2026 | **Peningkatan UI/UX & Pengaturan:** Pemisahan tab **Laporan** dan **Pengaturan** (4 tab navigasi utama), pemindahan manajemen dompet/kategori/bahasa/tema/reset data ke Pengaturan, form catat transaksi layar penuh dengan pemisah kolom tanggal serta pemilih grid dompet dan kategori, fitur ubah dan hapus kontak, perbaikan tombol simpan saldo awal, dan penajaman indikator tab navigasi aktif. |
| **`1.0.0+7`** | 13 Nov 2026 | **Rilis MVP v1.0.0:** Perbaikan tampilan responsif di layar kecil, peningkatan performa daftar transaksi, serta penambahan font offline dan ikon aplikasi. |
| **`0.6.0+6`** | 13 Nov 2026 | **Laporan & Pengaturan:** Grafik batang 6 bulan (*konsumsi murni* vs *uang tertahan di teman*), rincian pengeluaran per kategori, pengingat jatuh tempo otomatis, kunci aplikasi (PIN & biometrik), tema & bahasa persisten, backup/restore & ekspor CSV, serta cek pembaruan aplikasi. |
| **`0.5.0+5`** | 13 Nov 2026 | **Buku Hutang:** Direktori kontak dengan saldo bersih & *trust badge*, pelunasan/cicilan otomatis FIFO maupun pilih tagihan, pembatalan cicilan, potong saldo silang (*auto-netting*), pelunasan via barang/traktiran, batas aman piutang (*lending cap*), serta bagikan struk tagihan gambar. |
| **`0.4.0+4`** | 13 Nov 2026 | **Transaksi & Beranda:** Input cepat satu pintu 5 mode, fitur talangan teman (*split expense*) dengan bagi rata 50:50, tampilan beranda harian, kalender, & bulanan, serta edit/hapus transaksi dengan *rollback* otomatis. |
| **`0.3.0+3`** | 13 Nov 2026 | **Dompet & Navigasi:** Onboarding saldo awal, manajemen multi-dompet (Tunai, Bank, E-Wallet), transfer antar dompet, kelola kategori kustom, filter dompet pada kartu saldo, dan navigasi 3 tab utama. |
| **`0.2.0+2`** | 13 Nov 2026 | **Fondasi Aplikasi:** Dukungan 2 bahasa (Indonesia & Inggris), tema Light & Dark Mode, penyimpanan lokal offline, dan komponen antarmuka inti. |
| **`0.1.0+1`** | 13 Nov 2026 | **Inisialisasi Proyek:** Perancangan produk, skema database, panduan desain UI/UX, dan panduan pengguna. |
