// ============================================================================
// KASKITA - BUKU PANDUAN PENGGUNA & VISUALISASI LAYOUT APLIKASI (USER MANUAL)
// Format: Typst (https://typst.app)
// Cara kompilasi ke PDF: typst compile docs/user_manual.typ docs/user_manual.pdf
// ============================================================================

#set document(
  title: "Buku Panduan Pengguna & Visualisasi Layout KasKita",
  author: "Tim Pengembang KasKita",
)

#set page(
  paper: "a4",
  margin: (x: 2.0cm, y: 2.2cm),
  header: align(right)[
    #text(size: 8.5pt, fill: rgb("#686B73"))[KasKita – Buku Panduan Pengguna & Layout Antarmuka (v1.11.1)]
  ],
  footer: context [
    #line(length: 100%, stroke: 0.5pt + rgb("#E4E2DD"))
    #v(4pt)
    #grid(
      columns: (1fr, 1fr),
      align(left)[#text(size: 8.5pt, fill: rgb("#686B73"))[100% Mandiri • Offline-First • Tactile Financial Ledger]],
      align(right)[#text(size: 8.5pt, fill: rgb("#686B73"))[Halaman #counter(page).display()]],
    )
  ],
)

#set text(
  font: ("Plus Jakarta Sans", "Segoe UI", "Arial"),
  size: 10pt,
  fill: rgb("#141518"),
  lang: "id",
)

#set par(justify: true, leading: 0.65em)
#set heading(numbering: "1.1.")

// ============================================================================
// KOMPONEN DESAIN & HELPER MOCKUP LAYAR HP
// ============================================================================
#let info-box(title, body, accent: rgb("#0F5247"), bg: rgb("#F7F6F2")) = {
  block(
    width: 100%,
    fill: bg,
    stroke: (left: 3pt + accent, top: 0.8pt + rgb("#E4E2DD"), right: 0.8pt + rgb("#E4E2DD"), bottom: 0.8pt + rgb("#E4E2DD")),
    inset: 10pt,
    radius: (right: 4pt),
    [
      #text(weight: "bold", fill: accent)[#title]
      #v(3pt)
      #body
    ]
  )
}

#let phone-frame(title, content) = {
  align(center)[
    #block(
      width: 82%,
      fill: rgb("#F7F6F2"),
      stroke: 1.5pt + rgb("#141518"),
      radius: 10pt,
      inset: 0pt,
      clip: true,
      [
        // Status bar & App Bar
        #block(
          width: 100%,
          fill: rgb("#0F5247"),
          inset: (x: 12pt, y: 7pt),
          grid(
            columns: (1fr, auto),
            align(left)[#text(fill: white, weight: "bold", size: 9.5pt)[#title]],
            align(right)[#text(fill: rgb("#A7F3D0"), size: 8pt)[KasKita • Offline]],
          )
        )
        // Body
        #block(
          width: 100%,
          inset: 10pt,
          align(left)[#content]
        )
      ]
    )
  ]
}

// ============================================================================
// HALAMAN JUDUL
// ============================================================================
#align(center)[
  #v(1.0cm)
  #block(
    fill: rgb("#0F5247"),
    inset: (x: 14pt, y: 6pt),
    radius: 4pt,
    text(fill: white, weight: "bold", size: 9.5pt)[PANDUAN RESMI PENGGUNA & VISUAL LAYOUT • VERSI 1.11.1]
  )
  #v(0.4cm)
  #text(size: 26pt, weight: "bold", fill: rgb("#141518"))[KasKita]
  #v(0.2cm)
  #text(size: 12.5pt, fill: rgb("#686B73"))[
    Aplikasi Pencatat Keuangan Harian & Buku Hutang Mandiri
  ]
  #v(0.6cm)
  #line(length: 40%, stroke: 1.5pt + rgb("#0F5247"))
  #v(0.6cm)
]

#info-box(
  "Mengapa KasKita Berbeda?",
  [
    Pada aplikasi catatan keuangan biasa, saat Anda meminjamkan uang atau menalangi makan teman, uang tersebut sering tercatat sebagai *Pengeluaran* sehingga laporan bulanan tampak boros. Sebaliknya, saat teman membayar hutang, sering tercatat sebagai *Pemasukan* seolah-olah Anda mendapat gaji tambahan.

    *KasKita* memisahkan secara cerdas antara *Arus Kas Dompet* (uang fisik keluar/masuk) dengan *Konsumsi Pribadi Riil*, mengelompokkannya per tanggal dan bulan ala *Money Manager*, serta menghubungkannya langsung ke *Buku Hutang* dalam satu ketukan.
  ]
)

#v(0.4cm)
#outline(title: "Daftar Isi", indent: 1.5em)
#pagebreak()

// ============================================================================
// BAB 1: MENGENAL 3 INDIKATOR & LAYOUT BERANDA (GAYA MONEY MANAGER)
// ============================================================================
= Mengenal Layar Beranda & 3 Indikator Kesehatan Keuangan

Di halaman *Beranda (Tab 1)*, KasKita menggabungkan **Kartu Buku Kas Terpadu** dengan pengelompokan transaksi berdasarkan tanggal dan bulan ala *Money Manager*.

== Penjelasan 3 Indikator Utama
1. *Saldo Dompet Aktif ($S_"dompet"$):* Total uang riil yang benar-benar ada di tangan Anda saat ini (gabungan uang tunai, bank, dan e-wallet).
2. *Dana Aman Siap Pakai ($D_"aman"$):* Uang yang benar-benar aman dibelanjakan tanpa mengganggu kewajiban membayar hutang Anda ($D_"aman" = S_"dompet" - H_"aktif"$).
3. *Kekayaan Bersih ($W_"bersih"$):* Nilai uang Anda secara utuh jika seluruh piutang di teman sudah tertagih dan seluruh hutang Anda dilunasi ($W_"bersih" = S_"dompet" + P_"aktif" - H_"aktif"$).

== Gambar Layout 1: Layar Beranda & Blok Harian (Gaya Money Manager)
#v(4pt)
#phone-frame("Tab 1: Beranda (Kas Harian)")[
  // Kartu Saldo Terpadu
  #block(
    width: 100%,
    fill: white,
    stroke: 1pt + rgb("#E4E2DD"),
    radius: 6pt,
    inset: 8pt,
    [
      #grid(
        columns: (1fr, auto),
        [#text(size: 8pt, fill: rgb("#0F5247"), weight: "bold")[Semua Dompet ▾] #h(4pt) #text(size: 8pt, fill: rgb("#686B73"))[| Dompet Tunai | BCA]],
        [#text(size: 8pt, fill: rgb("#1D4ED8"), weight: "bold")[⇄ Transfer]],
      )
      #v(4pt)
      #text(size: 8pt, fill: rgb("#686B73"))[SALDO DOMPET AKTIF]
      #linebreak()
      #text(size: 16pt, weight: "bold", fill: rgb("#141518"))[Rp 2.450.000]
      #v(4pt)
      #line(length: 100%, stroke: 0.6pt + rgb("#E4E2DD"))
      #v(4pt)
      #grid(
        columns: (1fr, 1fr),
        [#text(size: 7.5pt, fill: rgb("#686B73"))[Dana Aman Siap Pakai]\ #text(size: 10pt, weight: "bold", fill: rgb("#0D7A5F"))[Rp 2.250.000]],
        [#text(size: 7.5pt, fill: rgb("#686B73"))[Kekayaan Bersih (Net Worth)]\ #text(size: 10pt, weight: "bold", fill: rgb("#141518"))[Rp 2.580.000]],
      )
    ]
  )
  #v(6pt)
  // Navigasi Bulan & Sub-Tab Money Manager
  #block(
    width: 100%,
    fill: rgb("#EFECE6"),
    stroke: 0.8pt + rgb("#E4E2DD"),
    radius: 4pt,
    inset: 6pt,
    [
      #align(center)[#text(weight: "bold", size: 9pt)[◀   November 2026   ▶]]
      #v(3pt)
      #grid(
        columns: (1fr, 1fr, 1fr),
        align(center)[#block(fill: rgb("#0F5247"), inset: 3pt, radius: 3pt, width: 90%)[#text(fill: white, size: 8pt, weight: "bold")[Harian]]],
        align(center)[#text(size: 8pt, fill: rgb("#686B73"))[Kalender]],
        align(center)[#text(size: 8pt, fill: rgb("#686B73"))[Bulanan]],
      )
      #v(4pt)
      #grid(
        columns: (1fr, 1fr, 1fr),
        align(center)[#text(size: 7.5pt, fill: rgb("#686B73"))[Pemasukan]\ #text(size: 8.5pt, weight: "bold", fill: rgb("#0D7A5F"))[+Rp 5.000.000]],
        align(center)[#text(size: 7.5pt, fill: rgb("#686B73"))[Pengeluaran Murni]\ #text(size: 8.5pt, weight: "bold", fill: rgb("#C83349"))[-Rp 1.250.000]],
        align(center)[#text(size: 7.5pt, fill: rgb("#686B73"))[Selisih]\ #text(size: 8.5pt, weight: "bold", fill: rgb("#141518"))[+Rp 3.750.000]],
      )
    ]
  )
  #v(6pt)
  // Blok Tanggal Harian ala Money Manager
  #block(
    width: 100%,
    fill: white,
    stroke: 1pt + rgb("#E4E2DD"),
    radius: 6pt,
    inset: 8pt,
    [
      #grid(
        columns: (1fr, auto),
        [#text(size: 13pt, weight: "bold")[13] #box(fill: rgb("#EFECE6"), inset: (x: 4pt, y: 1pt), radius: 2pt)[#text(size: 7.5pt, weight: "bold")[Jum]] #text(size: 8pt, fill: rgb("#686B73"))[11.2026]],
        [#text(size: 8.5pt, weight: "bold", fill: rgb("#0D7A5F"))[+Rp 500.000] #h(6pt) #text(size: 8.5pt, weight: "bold", fill: rgb("#C83349"))[-Rp 55.000]],
      )
      #v(4pt)
      #line(length: 100%, stroke: 0.6pt + rgb("#E4E2DD"))
      #v(4pt)
      #grid(
        columns: (1.1fr, 1.8fr, auto),
        [#text(size: 8pt, fill: rgb("#686B73"))[Makan & Minum]],
        [#text(size: 8.5pt, weight: "bold")[Nasi Padang]\ #text(size: 7.5pt, fill: rgb("#686B73"))[Dompet Tunai • Porsi Anda (Kas Keluar: Rp 60.000)]],
        align(right)[#text(size: 8.5pt, weight: "bold", fill: rgb("#C83349"))[-Rp 30.000]],
      )
      #v(2pt)
      #block(
        width: 100%,
        fill: rgb("#EFF6FF"),
        stroke: (left: 2pt + rgb("#1D4ED8")),
        inset: (x: 5pt, y: 3pt),
        grid(
          columns: (1.1fr, 1.8fr, auto),
          [#text(size: 7.5pt, weight: "bold", fill: rgb("#1D4ED8"))[↳ Talangan Teman]],
          [#text(size: 8pt, weight: "bold")[Talangan: Nasi Padang]\ #text(size: 7pt, fill: rgb("#686B73"))[Dompet Tunai • Riko • Buku Hutang (Bukan Konsumsi)]],
          align(right)[#text(size: 8pt, weight: "bold", fill: rgb("#1D4ED8"))[-Rp 30.000]],
        )
      )
      #v(3pt)
      #line(length: 100%, stroke: 0.4pt + rgb("#E4E2DD"))
      #v(3pt)
      #grid(
        columns: (1.1fr, 1.8fr, auto),
        [#text(size: 8pt, fill: rgb("#1D4ED8"))[Piutang Keluar]],
        [#text(size: 8.5pt, weight: "bold")[Pinjamkan Tunai ke Budi]\ #text(size: 7.5pt, fill: rgb("#686B73"))[BCA • Masuk Buku Hutang]],
        align(right)[#text(size: 8.5pt, weight: "bold", fill: rgb("#1D4ED8"))[-Rp 100.000]],
      )
    ]
  )
]

== Cara Membaca & Menggunakan Navigasi Beranda
1. *Memilih Filter Dompet:* Ketuk pill *Semua Dompet* di bagian paling atas untuk memfilter mutasi dompet tertentu (misal hanya `Dompet Tunai` atau `BCA`). Untuk menambah, mengubah, atau menghapus dompet, buka *Tab 4 (Pengaturan)* -> *Kelola Dompet*.
2. *Berpindah Periode & Tampilan:*
   - Gunakan panah `◀` dan `▶` untuk berpindah bulan (atau langsung otomatis berpindah ke bulan transaksi setelah Anda menyimpan catatan baru/edit).
   - Pilih tab *Harian* untuk melihat rincian per blok tanggal, *Kalender* untuk tampilan kotak tanggal sebulan penuh, atau *Bulanan* untuk rekapitulasi Januari–Desember beserta rincian mingguan (bulan yang hanya memiliki mutasi/piutang/talangan penuh tetap ditandai titik biru dan dapat diketuk ke tab *Harian*).
3. *Pilih Banyak & Edit Massal (v1.6.0):*
   - *Tekan dan tahan* salah satu baris catatan di Beranda untuk masuk ke mode pilih banyak, lalu ketuk baris lainnya atau header tanggal untuk memilih satu hari penuh. Gunakan toolbar di atas untuk menghapus banyak catatan sekaligus atau mengubah *Tanggal*, *Dompet*, dan *Kategori* secara seragam.

#pagebreak()

// ============================================================================
// BAB 2: INPUT SATU PINTU (< 5 DETIK) & TALANGAN TEMAN
// ============================================================================
= Mencatat Transaksi & Talangan Teman (< 5 Detik)

Menekan tombol utama *`+`* di bagian bawah layar akan membuka halaman input **Layar Penuh (*Full-Screen*)** yang rapi dengan **Kolom Tanggal Terpisah**, **Pemilih Grid Dompet & Kategori** tanpa perlu menggeser layar ke samping, serta **Custom Numpad Terintegrasi** di bagian bawah.

== Gambar Layout 2: Form Input Satu Pintu (`+`) Layar Penuh & Grid Selector
#v(4pt)
#phone-frame("Halaman Penuh: Input Transaksi Cepat (+)")[
  // Mode Switcher
  #block(
    width: 100%,
    fill: rgb("#EFECE6"),
    inset: 4pt,
    radius: 4pt,
    grid(
      columns: (1.1fr, 1fr, 0.9fr, 0.9fr, 0.9fr),
      align(center)[#block(fill: rgb("#C83349"), inset: 3pt, radius: 3pt, width: 95%)[#text(fill: white, size: 7.5pt, weight: "bold")[Pengeluaran]]],
      align(center)[#text(size: 7.5pt)[Pemasukan]],
      align(center)[#text(size: 7.5pt)[Piutang]],
      align(center)[#text(size: 7.5pt)[Hutang]],
      align(center)[#text(size: 7.5pt)[⇄ Transfer]],
    )
  )
  #v(5pt)
  // Pemilih Tanggal Terpisah (Kemarin / Hari Ini / Kalender)
  #block(
    width: 100%,
    fill: white,
    stroke: 1pt + rgb("#E4E2DD"),
    radius: 5pt,
    inset: 6pt,
    [
      #grid(
        columns: (1fr, auto, auto, auto),
        gutter: 4pt,
        [#text(size: 7.5pt, weight: "bold")[Tanggal: 13 Nov 2026]],
        [#block(fill: rgb("#EFECE6"), inset: (x: 5pt, y: 2pt), radius: 3pt)[#text(size: 7pt)[Kemarin]]],
        [#block(fill: rgb("#0F5247"), inset: (x: 5pt, y: 2pt), radius: 3pt)[#text(fill: white, size: 7pt, weight: "bold")[Hari Ini]]],
        [#block(fill: rgb("#EFECE6"), inset: (x: 5pt, y: 2pt), radius: 3pt)[#text(size: 7pt)[Pilih Tgl]]],
      )
    ]
  )
  #v(5pt)
  // Layar Nominal & Quick Chips
  #block(
    width: 100%,
    fill: white,
    stroke: 1pt + rgb("#E4E2DD"),
    radius: 5pt,
    inset: 8pt,
    [
      #align(right)[
        #text(size: 7.5pt, fill: rgb("#686B73"))[TOTAL BAYAR DI KASIR]
        #linebreak()
        #text(size: 18pt, weight: "bold", fill: rgb("#C83349"))[Rp 60.000]
      ]
      #v(3pt)
      #grid(
        columns: (1fr, 1fr, 1fr, 1fr, 1fr),
        gutter: 4pt,
        align(center)[#block(fill: rgb("#EFECE6"), width: 100%, inset: 3pt, radius: 3pt)[#text(size: 7.5pt, weight: "bold")[+10rb]]],
        align(center)[#block(fill: rgb("#EFECE6"), width: 100%, inset: 3pt, radius: 3pt)[#text(size: 7.5pt, weight: "bold")[+20rb]]],
        align(center)[#block(fill: rgb("#EFECE6"), width: 100%, inset: 3pt, radius: 3pt)[#text(size: 7.5pt, weight: "bold")[+50rb]]],
        align(center)[#block(fill: rgb("#EFECE6"), width: 100%, inset: 3pt, radius: 3pt)[#text(size: 7.5pt, weight: "bold")[+100rb]]],
        align(center)[#block(fill: rgb("#FEE2E2"), width: 100%, inset: 3pt, radius: 3pt)[#text(size: 7.5pt, fill: rgb("#C83349"), weight: "bold")[Reset]]],
      )
    ]
  )
  #v(5pt)
  // Pemilih Dompet & Kategori (Ketuk untuk mengganti panel bawah menjadi Grid)
  #grid(
    columns: (1fr, 1fr),
    gutter: 6pt,
    block(fill: white, stroke: 0.8pt + rgb("#0F5247"), inset: 6pt, radius: 4pt, width: 100%)[#text(size: 7.5pt)[Dompet: *Tunai ▾*]],
    block(fill: white, stroke: 0.8pt + rgb("#E4E2DD"), inset: 6pt, radius: 4pt, width: 100%)[#text(size: 7.5pt)[Kategori: *Makan ▾*]],
  )
  #v(5pt)
  // Toggle Sekalian Talangi Teman (Multi-Split)
  #block(
    width: 100%,
    fill: rgb("#ECFDF5"),
    stroke: 0.8pt + rgb("#0D7A5F"),
    radius: 5pt,
    inset: 6pt,
    [
      #grid(
        columns: (1fr, auto, auto),
        gutter: 4pt,
        [#text(size: 8pt, weight: "bold", fill: rgb("#0F5247"))[✓ Talangi Multi-Teman (v1.6.0)]],
        [#box(fill: rgb("#0F5247"), inset: (x: 5pt, y: 2pt), radius: 3pt)[#text(fill: white, size: 6.8pt, weight: "bold")[Bagi Rata (+Saya)]]],
        [#box(fill: white, stroke: 0.6pt + rgb("#0F5247"), inset: (x: 5pt, y: 2pt), radius: 3pt)[#text(fill: rgb("#0F5247"), size: 6.8pt, weight: "bold")[Bagi Rata (Teman)]]],
      )
      #v(3pt)
      #text(size: 7.5pt, fill: rgb("#141518"))[• *Riko*: *Rp 30.000*  |  • *Budi*: *Rp 30.000*  (+ Tambah Teman)]\
      #text(size: 7.3pt, fill: rgb("#686B73"))[Kas Keluar: Rp 90.000 -> Konsumsi Anda: *Rp 30.000* | Piutang (2 teman): *Rp 60.000*]
    ]
  )
  #v(5pt)
  // Panel Bawah Kontekstual: Custom Numpad <-> Grid Dompet / Grid Kategori
  #block(
    width: 100%,
    fill: rgb("#F7F6F2"),
    stroke: 0.6pt + rgb("#E4E2DD"),
    radius: 4pt,
    inset: 4pt,
    [#align(center)[#text(size: 7pt, fill: rgb("#686B73"))[Panel Bawah Otomatis Berubah: *Numpad* <-> *Grid Dompet (2 Kolom)* <-> *Grid Kategori (3 Kolom)*]]],
  )
  #v(4pt)
  // Custom Numpad Grid 4x4
  #grid(
    columns: (1fr, 1fr, 1fr, 1.1fr),
    gutter: 4pt,
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[7]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[8]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[9]]],
    block(fill: rgb("#EFECE6"), stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[⌫]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[4]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[5]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[6]]],
    block(fill: rgb("#EFECE6"), stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold", size: 8pt)[000]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[1]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[2]]],
    block(fill: white, stroke: 0.6pt + rgb("#E4E2DD"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(weight: "bold")[3]]],
    block(fill: rgb("#0F5247"), inset: 5pt, radius: 3pt, width: 100%)[#align(center)[#text(fill: white, weight: "bold", size: 8.5pt)[SIMPAN]]],
  )
]

== Langkah-Langkah Mencatat Transaksi & Talangan
1. *Mencatat Pengeluaran/Pemasukan Biasa (3 Ketukan):*
   - Ketuk tombol *`+`* -> atur tanggal jika bukan *Hari Ini* -> tekan tombol angka atau chip cepat (`+10rb`, `+50rb`).
   - Ketuk kotak *Dompet* atau *Kategori* untuk menampilkan pilihan grid kotak di bagian bawah (panel otomatis kembali ke *Numpad* setelah Anda mengetuk *Numpad* atau memilih nominal), lalu ketuk *SIMPAN*.
2. *Mencatat Makan Bersama / Talangan Multi-Teman (v1.6.0):*
   - Pada tab *Pengeluaran*, masukkan total uang yang Anda bayarkan di kasir (misal `Rp 90.000`, atau `Rp 10.000` jika seluruhnya talangan teman).
   - Aktifkan *"Sekalian Talangi Teman"*, pilih nama kontak pertama (`Riko`), lalu ketuk *Tambah Teman* jika menalangi lebih dari 1 orang (`Budi`).
   - Ketuk *Bagi Rata (+Saya)* jika Anda ikut patungan, *Bagi Rata (Teman)* jika 100% dibayar untuk teman-teman, atau ketuk kotak nominal di sebelah nama tiap teman untuk mengubah porsinya masing-masing lewat *Numpad*.
   - Ketuk *SIMPAN*. KasKita otomatis memotong dompet, mencatat piutang masing-masing teman ke *Buku Hutang*, serta menampilkan label *Talangan Penuh* berwarna biru di Beranda bila 100% talangan (tanpa mengotori total *Pengeluaran Murni*).
3. *Mengedit & Mengubah Jenis Transaksi (v1.5.0):*
   - Ketuk transaksi di daftar untuk membuka layar edit. Anda kini dapat langsung mengubah jenis transaksi (*Pengeluaran*, *Pemasukan*, *Piutang*, atau *Hutang*) beserta nominal, dompet, kategori, maupun kontaknya tanpa perlu menghapus dan mencatat ulang. Pencatatan, edit, hapus, maupun transfer kini juga berjalan langsung tanpa pop-up konfirmasi saldo minus.

#pagebreak()

// ============================================================================
// BAB 3: BUKU HUTANG, CICILAN FIFO, AUTO-NETTING, & STRUK GAMBAR
// ============================================================================
= Mengelola Buku Hutang, Cicilan FIFO, & Struk Tagihan

Pada *Tab 2 (Buku Hutang)*, setiap teman hanya memiliki **satu angka Saldo Bersih ($B_"kontak"$)** agar Anda tidak pernah bingung menghitung hutang-piutang yang saling silang.

== Gambar Layout 3: Layar Buku Hutang & Kartu Struk Tagihan (Image Receipt)
#v(4pt)
#grid(
  columns: (1fr, 1fr),
  gutter: 10pt,
  // Kiri: Tab Buku Hutang
  block(
    width: 100%,
    fill: rgb("#F7F6F2"),
    stroke: 1.2pt + rgb("#141518"),
    radius: 8pt,
    inset: 8pt,
    [
      #block(fill: rgb("#0F5247"), width: 100%, inset: 5pt, radius: 3pt)[
        #text(fill: white, weight: "bold", size: 8pt)[Tab 2: Buku Hutang & Rem Piutang]
      ]
      #v(4pt)
      #block(fill: white, stroke: 0.8pt + rgb("#E4E2DD"), inset: 6pt, radius: 4pt, width: 100%)[
        #grid(
          columns: (1fr, 1fr),
          [#text(size: 7pt, fill: rgb("#686B73"))[Piutang di Teman]\ #text(size: 9pt, weight: "bold", fill: rgb("#0D7A5F"))[+Rp 330.000]],
          [#text(size: 7pt, fill: rgb("#686B73"))[Hutang Saya]\ #text(size: 9pt, weight: "bold", fill: rgb("#C83349"))[-Rp 200.000]],
        )
        #v(3pt)
        #text(size: 7pt, fill: rgb("#B45309"))[Rem Piutang: Rp 330rb / Rp 1.000.000 (Aman 33%)]
      ]
      #v(4pt)
      #block(fill: white, stroke: 0.8pt + rgb("#E4E2DD"), inset: 6pt, radius: 4pt, width: 100%)[
        #grid(
          columns: (1fr, auto),
          [#text(size: 8.5pt, weight: "bold")[Budi Santoso] #box(fill: rgb("#FEF3C7"), inset: 2pt, radius: 2pt)[#text(size: 6.5pt, fill: rgb("#B45309"), weight: "bold")[LATE]]\ #text(size: 7pt, fill: rgb("#686B73"))[2 tagihan belum lunas]],
          align(right)[#text(size: 8.5pt, weight: "bold", fill: rgb("#0D7A5F"))[+Rp 130.000]\ #text(size: 6.5pt, fill: rgb("#0F5247"))[[Bayar / Cicil]]],
        )
      ]
      #v(4pt)
      #block(fill: white, stroke: 0.8pt + rgb("#E4E2DD"), inset: 6pt, radius: 4pt, width: 100%)[
        #grid(
          columns: (1fr, auto),
          [#text(size: 8.5pt, weight: "bold")[Riko Pratama] #box(fill: rgb("#D1FAE5"), inset: 2pt, radius: 2pt)[#text(size: 6.5pt, fill: rgb("#0D7A5F"), weight: "bold")[GOOD]]\ #text(size: 7pt, fill: rgb("#686B73"))[Talangan Makan Siang]],
          align(right)[#text(size: 8.5pt, weight: "bold", fill: rgb("#0D7A5F"))[+Rp 30.000]\ #text(size: 6.5pt, fill: rgb("#0F5247"))[[Bayar / Cicil]]],
        )
      ]
    ]
  ),
  // Kanan: Clean Invoice Receipt (PNG)
  block(
    width: 100%,
    fill: rgb("#F7F6F2"),
    stroke: 1.2pt + rgb("#141518"),
    radius: 8pt,
    inset: 8pt,
    [
      #block(fill: rgb("#141518"), width: 100%, inset: 5pt, radius: 3pt)[
        #text(fill: white, weight: "bold", size: 8pt)[Hasil Gambar Struk (Share WhatsApp)]
      ]
      #v(4pt)
      #block(fill: white, stroke: 0.8pt + rgb("#141518"), inset: 6pt, radius: 2pt, width: 100%)[
        #text(size: 7.5pt, weight: "bold")[KASKITA • CATATAN BUKU HUTANG]
        #linebreak()
        #text(size: 6.5pt, fill: rgb("#686B73"))[Tanggal Cetak: 13 Nov 2026, 10:45]
        #v(2pt)
        #line(length: 100%, stroke: 0.5pt + rgb("#E4E2DD"))
        #v(2pt)
        #text(size: 7.5pt)[Kontak: *BUDI SANTOSO*]\
        #text(size: 8.5pt, weight: "bold", fill: rgb("#0D7A5F"))[SISA TAGIHAN: Rp 130.000]
        #v(2pt)
        #line(length: 100%, stroke: 0.5pt + rgb("#E4E2DD"))
        #v(2pt)
        #text(size: 7pt, weight: "bold")[RINCIAN BELUM LUNAS:]\
        #text(size: 7pt)[• 05 Nov - Talangan Makan (Sisa: Rp 30.000)]\
        #text(size: 7pt)[• 10 Nov - Pinjam Tunai (Sisa: Rp 100.000)]
        #v(2pt)
        #text(size: 7pt, weight: "bold")[CICILAN TERAKHIR:]\
        #text(size: 7pt, fill: rgb("#0D7A5F"))[✓ 08 Nov - Cicilan Tunai (-Rp 20.000)]
      ]
    ]
  )
)

== 3 Metode Pelunasan Fleksibel
1. *Cicilan Tunai Otomatis FIFO (First-In, First-Out):*
   - Ketuk nama teman -> tekan tombol *Bayar / Cicil* -> masukkan nominal uang yang dibayarkan.
   - Secara otomatis, sistem memotong dari tagihan yang paling lama terlebih dahulu (atau Anda bisa memilih satu tagihan spesifik).
2. *Potong Saldo Silang Otomatis (Auto-Netting):*
   - Saat Anda mencatat hutang baru kepada teman yang masih memiliki piutang belum lunas di tempat Anda, aktifkan opsi *"Potong langsung dari piutang sebelumnya"*. Saldo langsung terpotong otomatis tanpa perlu memindahkan uang dompet.
3. *Lunas via Barang / Traktiran (Settle with Item):*
   - Di menu *Bayar / Cicil*, pilih tab *Traktiran / Barang*. Piutang teman otomatis berkurang tanpa mengubah saldo uang tunai di dompet Anda, dan dapat langsung dicatat sebagai konsumsi makan/belanja Anda.
4. *Mengubah & Menghapus Kontak:*
   - Ketuk menu *`⋮`* pada baris kontak (atau ikon Edit/Hapus di halaman *Detail Kontak*) untuk mengubah nama, nomor WhatsApp, dan *Batas Aman Piutang*, atau menghapus kontak yang sudah tidak memiliki catatan hutang/piutang terkait. Pada tagihan yang dicicil sebagian, aplikasi juga menampilkan *bilah progres pelunasan*.

// ============================================================================
// BAB 4: TAB LAPORAN & TAB PENGATURAN (PREFERENSI, KELOLA DATA, BACKUP, OTA)
// ============================================================================
= Laporan Bulanan & Menu Pengaturan

Aplikasi KasKita memiliki **4 Tab Navigasi Utama**: *Beranda*, *Buku Hutang*, *Laporan*, dan *Pengaturan*:

== Tab 3 (Laporan)
1. *Ringkasan Arus Kas, Perbandingan Bulan Lalu, & Breakdown Tipe Dompet (v1.11.0):* Pantau pemasukan, konsumsi murni, rasio tabungan, perbandingan pengeluaran terhadap bulan sebelumnya, rincian pengeluaran per tipe dompet (*Tunai / Bank / E-Wallet*), progres batas anggaran per kategori, serta diagram batang perbandingan 6 bulan.
2. *Rincian Pengeluaran per Kategori:* Daftar persentase dan total nominal pengeluaran murni pada periode terpilih yang dapat diketuk untuk melihat daftar catatan aslinya.
3. *Ekspor e-Statement Bulanan, Tahunan, & Rentang Kustom (PDF & CSV • v1.10.0):* Ketuk tombol *e-Statement* di kanan atas Tab Laporan (atau lewat sub-menu *Ekspor Laporan & e-Statement* di Pengaturan) untuk membuat rekening koran **Bulanan**, **Tahunan** (lengkap dengan tabel rekap 12 bulan), maupun **Rentang Tanggal Kustom** dalam format *PDF* multi-halaman siap cetak atau *CSV* per dompet, lalu pilih *Simpan ke Perangkat* atau *Buat & Bagikan*.

== Tab 4 (Pengaturan)
1. *Preferensi Aplikasi, Tampilan Awal, & Siklus Gajian (v1.11.0):* Atur bahasa (*Bahasa Indonesia* / *English*), tema (*Ikuti Sistem*, *Terang*, *Gelap*), *Tampilan Awal Beranda* (*Harian / Kalender / Bulanan*), *Hari Awal Minggu Kalender* (*Senin / Minggu*), serta *Tanggal Mulai Bulanan (Gajian `1–28`)* agar siklus pembukuan dan laporan sesuai tanggal gajian Anda.
2. *Manajemen Dompet, Kategori (60 Ikon), Tag (`#tag`), & Transaksi Berulang (v1.11.1):* Di *Kelola Dompet*, seluruh dompet dikelompokkan per tipe (*Tunai / Bank / E-Wallet*) beserta subtotal, opsi *Kecualikan dari Saldo Utama*, dan pemulihan *Dompet Diarsipkan*. Di *Kelola Kategori*, semua kategori bebas diganti nama, warna, urutan, serta dipilih dari *60 ikon* (termasuk *Kecantikan/Skincare, Salon, Spa, Obat, Laundry, Donasi/Zakat, Transportasi Umum*, hingga *Asuransi*). Anda juga dapat mengelola *Tag (`#tag`)* untuk mengelompokkan transaksi lintas kategori dan memfilternya di halaman Pencarian.
3. *Template Favorit, `Simpan+`, Widget Layar Utama, & Pintasan Notifikasi (v1.11.0):* Simpan transaksi yang sering berulang menjadi *Template Favorit* (ikon bintang di Form Catat & pintasan Beranda), gunakan tombol *Simpan+* untuk mencatat banyak struk beruntun tanpa menutup form, atau aktifkan ikon *Berulang Bulanan* langsung saat mencatat. Untuk akses tercepat dari luar aplikasi, pasang *Widget Layar Utama Android* (*Saldo Dompet, Dana Aman, & tombol `+ Catat`*, otomatis disembunyikan saat PIN aktif) atau aktifkan *Pintasan Notifikasi Cepat* di Pengaturan.
4. *Asisten AI Pintar (Opsional • BYOK):* Anda dapat menambahkan *Gemini API Key* milik sendiri (mendukung format `AIza...` maupun format baru `AQ....` dari Google AI Studio atau Vertex AI Express Mode) untuk meningkatkan kecerdasan bacaan suara dan foto struk. API Key disimpan terenkripsi di perangkat dan tidak pernah ikut di file cadangan; saat *offline*, aplikasi otomatis kembali ke deteksi lokal.
5. *Kunci Aplikasi (PIN 6 Digit & Biometrik) & Pengingat:* Lindungi privasi catatan kas dengan PIN 6 digit (jeda kunci otomatis fleksibel + tirai privasi) dan biometrik. Tersedia pengingat jatuh tempo *H-1* & *Hari-H*, *Pengingat Catat Harian 2 Jadwal (Siang & Malam)*, serta *Pintasan Notifikasi Cepat*.
6. *Cadangkan, Pulihkan, Impor CSV/Excel, & Ekspor (v1.11.0):* Sub-menu *Cadangkan & Pulihkan Data* kini memuat *Cadangkan Lengkap + Foto (`.zip`)*, format lanjutan (`.json` / `.db`), *Pulihkan Cadangan*, serta *Impor Data (CSV / Excel)* yang mendukung pratinjau & migrasi langsung dari ekspor *Money Manager (`.xlsx`/`.xls`/`.csv`)* maupun CSV KasKita. Sub-menu *Ekspor Laporan & e-Statement* merangkum e-Statement Bulanan/Tahunan/Kustom (PDF/CSV) dan ekspor CSV semua transaksi.
7. *Pusat Bantuan Searchable, Masukan, Privasi, & Update In-App OTA (v1.11.1):* Halaman *Pusat Bantuan & Panduan* dilengkapi kolom pencarian langsung untuk panduan, glosarium, dan FAQ. Tersedia menu *Kirim Masukan* (GitHub Issues & Email langsung ke pengembang), *Bagikan Aplikasi*, *Kebijakan Privasi*, *Lisensi Sumber Terbuka*, riwayat *Apa yang Baru (What's New)*, serta *Pembaruan Aplikasi Di Dalam Aplikasi* (unduh langsung dengan bilah progres dan pemasangan otomatis di Android lengkap dengan tombol cadangan bila gagal).

== Catat Cepat via Suara, Scan Struk, & Bagikan dari Aplikasi Lain (v1.5.0)
Selain mengetik manual, Anda kini dapat mencatat transaksi langsung menggunakan *Suara*, *Kamera/Galeri*, maupun membagikan gambar langsung dari aplikasi lain (*Share to KasKita*):
1. *Catat dengan Suara:* Ketuk ikon mikrofon, lalu ucapkan transaksi secara alami (contoh: _"Makan nasi padang 35 ribu"_ atau _"Pinjamkan Budi 100 ribu kemarin"_). Sistem akan mendeteksi otomatis nominal, jenis transaksi, kategori, kontak, tanggal, dan catatan. Periksa pratinjau lalu ketuk *Terapkan ke Form*.
2. *Scan Struk / Gambar:* Ketuk ikon pemindai struk, pilih *Kamera* atau *Galeri*. Aplikasi akan membaca nominal total, nama toko, tanggal, dan kategori secara otomatis.
3. *Bagikan Langsung dari Aplikasi Lain (Share ke KasKita • v1.5.0):* Dari Galeri, WhatsApp, atau aplikasi lain, ketuk *Bagikan (Share)* pada foto struk atau bukti transfer lalu pilih *KasKita*. Aplikasi akan otomatis membuka pemindai struk untuk membaca rincian transaksi (jika Kunci Aplikasi aktif, pemindaian menunggu hingga PIN/biometrik dibuka).
4. *Pilihan Simpan Foto Struk (Default Nonaktif):* Pada layar pratinjau hasil scan, sakelar *"Simpan foto struk di transaksi"* dalam posisi *nonaktif secara default* agar memori HP tetap hemat. Aktifkan sakelar tersebut jika Anda ingin menyimpan bukti fotonya agar bisa dilihat kembali di detail transaksi dan dicadangkan dalam file `.zip`.

#v(6pt)
#block(
  width: 100%,
  fill: rgb("#EFECE6"),
  stroke: 1.2pt + rgb("#141518"),
  radius: 8pt,
  inset: 10pt,
  [
    #block(fill: rgb("#141518"), width: 100%, inset: 5pt, radius: 3pt)[
      #text(fill: white, weight: "bold", size: 8pt)[Preview Input Pintar, Impor, Widget, & Tab Pengaturan • v1.11.1]
    ]
    #v(6pt)
    #grid(
      columns: (1fr, 1fr),
      gutter: 8pt,
      block(fill: white, stroke: 0.8pt + rgb("#E4E2DD"), inset: 6pt, radius: 4pt, width: 100%)[
        #text(size: 8pt, weight: "bold")[Input Suara, Scan, & Share Gambar]\
        #text(size: 7pt, fill: rgb("#0D7A5F"))[Badge: AI Gemini / Offline Lokal]\
        #v(2pt)
        #text(size: 7pt)[• Suara: _"Makan bakso 35rb"_ -> Rp 35.000]\
        #text(size: 7pt)[• Struk / Share OS: Indomaret -> Rp 43.000]\
        #text(size: 7pt, fill: rgb("#686B73"))[• Simpan foto struk: [OFF (Default)]]\
        #v(2pt)
        #text(size: 7pt, fill: rgb("#0F5247"))[[Terapkan ke Form]]
      ],
      block(fill: white, stroke: 0.8pt + rgb("#E4E2DD"), inset: 6pt, radius: 4pt, width: 100%)[
        #text(size: 8pt, weight: "bold")[Tab 4: Pengaturan Aplikasi]\
        #text(size: 7pt)[• Bahasa & Tema: *ID • Sistem/Terang/Gelap*]\
        #text(size: 7pt)[• Asisten AI (BYOK): *Gemini API Key (Tersimpan/Belum)*]\
        #text(size: 7pt)[• Kunci Aplikasi (PIN/Biometrik) & Pengingat Siang/Malam]\
        #text(size: 7pt, fill: rgb("#0F5247"))[[Cadangkan & Pulihkan] [Ekspor & e-Statement]]\
        #text(size: 7pt, fill: rgb("#1D4ED8"))[[Pusat Bantuan] [Masukan] [Apa yang Baru & OTA]]
      ],
    )
  ]
)
