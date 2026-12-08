# Laporan Audit Menyeluruh Proyek KasKita

**Tanggal Audit:** 7 Desember 2026  
**Ruang Lingkup:** UI/UX & Design System (*Tactile Financial Ledger*), Aksesibilitas (a11y / WCAG 2.1 AA), Lokalisasi (`id`/`en`), Arsitektur & *Clean Code*, Logika Akuntansi & Integritas SQLite, Performa, Keamanan & Privasi, Backup/Restore, Notifikasi, OTA Update, Konfigurasi Platform (Android/iOS/CI-CD), Dependensi, Pengujian, serta Dokumentasi.  
**Sifat Audit:** *Read-only* (tidak ada kode sumber yang diubah).  
**Versi Tercatat:** `pubspec.yaml` = `1.1.1+9`, `AppConstants.appVersion` = `1.1.1`, `README.md` = `1.2.0+10`.

---

## 1. Ringkasan Eksekutif

### Hasil Verifikasi Otomatis
* **Static Analysis (`analyze_files`):** **0 error, 0 warning** (bersih).
* **Automated Test Suite (`run_tests`):** **73/73 tes lulus** pada 16 file uji, **namun** muncul peringatan berulang `Warning database has been locked for 0:00:10.000000` pada pengujian widget (`home_ledger_redesign_test.dart`, `phase6_e2e_qa_test.dart`) yang terkait dengan *nested transaction* di `onCreate`/`onUpgrade` serta inisialisasi konkuren `DatabaseHelper.database`.
* **Paritas Kunci Lokalisasi ARB:** **100% sinkron** (306 kunci di `app_id.arb` dan 306 kunci di `app_en.arb`).

### Distribusi Temuan Berdasarkan Tingkat Keparahan

| Tingkat Keparahan | Jumlah | Fokus Utama |
| :--- | :---: | :--- |
| **KRITIS (Critical)** | **9** | Bypass kunci PIN (*fail-open* & *pushed route*), korupsi saldo dompet terarsip & Auto-Netting non-tunai, backup restore menonaktifkan PIN, rilis APK dengan *debug keystore*, 3 aksi destruktif tanpa konfirmasi, kontras tombol Dark Mode ekstrem (`1.67:1`), overflow 360px/skala teks, dan nihilnya `Semantics`/aksesibilitas `fl_chart`. |
| **TINGGI (High)** | **17** | Target sentuh terlalu kecil (22–36dp), kontras warna kategori di Dark Mode, bug lokalisasi & rentang `TableCalendar`, kebocoran teks `rb`/`jt` di mode Inggris, UX kontradiktif hapus kontak & ketuk baris mutasi, dompet minus gagal diedit & merusak numpad, drift `late_count`, reset urutan FIFO saat edit, *race condition* cold-start DB, absennya `FLAG_SECURE`/tirai privasi, notifikasi tetap berbunyi pasca reset data, temp file tak terhapus, celah validasi `.db`, iOS Face ID crash, dan desinkronisasi versi/semver. |
| **SEDANG (Medium)** | **16** | Edge-case responsivitas 360px pada 11 komponen, deviasi Design System & duplikasi chip, *infinite loading* saat error transaksi, tombol retry berlabel `"Reset"`, keyboard + numpad tumpang tindih, fokus & keyboard fisik, kontras border form, celah *overdraft* Auto-Netting, inefisiensi query SQLite & list non-lazy, batas 400 baris file, KDF PIN lemah & jam perangkat mutable, celah OTA/notifikasi/Android 12+/CSV/CI, dependensi tak terpakai, serta celah cakupan pengujian. |
| **RENDAH (Low)** | **4** | Semantik dekoratif/heading, 25 kunci ARB *legacy* & warna hardcoded di `main.dart`, kebersihan kode minor, dan drift dokumentasi `docs/`. |
| **TOTAL** | **46** | |

### Aspek yang Sudah Baik (Fondasi Kuat)
1. **Pemisahan Layer *Clean Architecture* Terjaga:** Tidak ada satu pun file UI (`presentation/`, `core/widgets/`, `app.dart`) yang mengimpor `sqflite`, `DatabaseHelper`, atau repository data secara langsung.
2. **Kepatuhan "Anti-AI-Slop" Visual:** Tidak ditemukan gradien neon, *heavy drop shadow*, *glassmorphism* (`BackdropFilter`), atau emoji pada label UI sistem.
3. **Disiplin Penanganan Error Terlokalisasi:** Tidak ada `throw Exception('...')` mentah di `lib/`; seluruh lapisan data memakai `AppException(AppErrorCode.*)`.
4. **Fondasi Integritas SQLite:** `PRAGMA foreign_keys = ON` aktif, kendala `CHECK` pada tabel terdefinisi rapi, dan tidak ada blok `db.transaction` yang keliru memanggil objek `db` di dalam callback `txn`.
5. **Formula Akuntansi Inti Konsisten:** Rumus $S_{\text{dompet}}$, $D_{\text{aman}}$, $W_{\text{bersih}}$, dan $B_{\text{kontak}}$ konsisten di antara `LedgerOverviewRepository`, `FinancialIndicatorsModel`, dan `recalculateContactBalance` (kecuali pada kasus korupsi khusus yang tercatat di temuan Kritis).

---

## 2. Matriks Kontras Warna WCAG 2.1 AA (Temuan Kunci UI/UX & A11y)

Perhitungan luminansi relatif sRGB terhadap syarat WCAG 2.1 AA (**4.5:1** teks normal, **3.0:1** teks besar / komponen UI):

| Konteks & Token Warna | Kombinasi (Teks/Ikon pada Latar) | Rasio | Status WCAG AA |
| :--- | :--- | :---: | :---: |
| **Dark: Tombol Konfirmasi Overdraft (`OverdraftConfirmDialog`)** | `#FFFFFF` pada `#FBBF24` (`darkWarning`) | **1.67:1** | **GAGAL TOTAL** |
| **Dark: Tombol Hapus/Reset (`FilledButton` & `colorScheme.onError`)** | `#FFFFFF` pada `#FB7185` (`darkNegative`) | **2.69:1** | **GAGAL TOTAL** |
| **Dark: Kategori `#0F5247` & `#1D4ED8` pada `darkSurface`** | pada `#161920` | **1.94:1 / 2.62:1** | **GAGAL TOTAL** |
| **Dark: Kategori `#9333EA`, `#686B73`, `#0D7A5F`, `#C83349`** | pada `#161920` | **3.27–3.37:1** | **GAGAL teks normal** |
| **Light: Kategori `#D97706` pada `lightSurface`** | `#D97706` pada `#FFFFFF` | **3.19:1** | **GAGAL teks normal** |
| **Dark: `StatusBadge` Mutasi (`darkMutation` / `darkMutationBg`)** | `#60A5FA` pada `#1E3A8A` | **4.07:1** | **GAGAL teks 10–11sp** |
| **Light: Banner Rem Piutang (`lightWarning` pada 10% tint)** | `#B45309` pada `#F8EEE6` | **4.39:1** | **GAGAL teks 11.5sp** |
| **Light/Dark: Tanggal Luar Bulan di Kalender (40% alpha)** | `#C3C4C7` / `#4C5059` | **1.74:1 / 2.18:1** | **GAGAL TOTAL** |
| **Light/Dark: Border Input & Kontrol vs Surface/Input Fill** | `#E4E2DD` / `#282E3A` | **1.10–1.29:1** | **GAGAL 3:1 UI** |
| Light/Dark: Teks Primer, Sekunder, dan Tombol Aksen Utama (`accent`) | `#141518`, `#686B73`, `#F3F4F6`, `#9CA3AF`, `#0F5247`, `#2DD4BF` | **4.52–18.26:1** | **LULUS AA** |

---

## 3. Temuan Tingkat KRITIS (Critical)

> Masalah yang secara langsung mengancam keamanan data finansial, merusak akurasi saldo buku kas, mematahkan rilis produksi, atau menyebabkan kegagalan fungsi/aksesibilitas berat. **Wajib diselesaikan terlebih dahulu.**

### [C-01] Bypass Kunci PIN: *Fail-Open* saat Error/Timeout Keystore & Rute Terbuka Menutupi Layar Kunci
* **Kategori:** Keamanan & Privasi
* **Lokasi:**
  * `lib/app.dart:34-42, 60, 74-83`
  * `lib/features/settings/data/app_security_service.dart:90-108, 174-185`
* **Temuan & Dampak:**
  1. ***Fail-Open* pada Error:** `_AppSecurityGate` (`lib/app.dart:78`) merender `error: (_, _) => const FoundationWorkspaceScreen()`. Jika pemuatan pengaturan gagal, aplikasi langsung terbuka tanpa meminta PIN.
  2. ***Fail-Open* pada Timeout Keystore (>500ms):** `app_security_service.dart:94-107` memasang `.timeout(const Duration(milliseconds: 500))` saat membaca `FlutterSecureStorage`. Pada perangkat Android kelas menengah/bawah atau sesaat setelah *reboot*, pembacaan Keystore sering melebihi 500ms. Saat timeout terjadi, kode mundur ke `settings[_keyFallbackPin]` (yang nilainya `null` karena telah dihapus di baris 180), menjadikan `hasValidPin = false` dan **`appLockEnabled` diam-diam turun menjadi `false`**.
  3. **Bypass melalui *Pushed Route*:** `PinLockOverlay` diletakkan di `MaterialApp.home`. Saat pengguna sedang membuka `TransactionFormSheet`, `ContactDetailScreen`, atau `ModalBottomSheet` (yang di-*push* ke atas `Navigator`), lalu meninggalkan aplikasi (`AppLifecycleState.paused`), `PinLockOverlay` hanya mengganti rute paling bawah (`/`). Ketika aplikasi dibuka kembali, **halaman transaksi/detail hutang tetap tampil terbuka dan dapat dioperasikan di atas `PinLockOverlay`**.
* **Solusi:**
  * Pindahkan `PinLockOverlay` (dan tirai privasi) ke dalam `MaterialApp.builder` menggunakan `Stack` di atas `child` agar selalu menutupi seluruh tumpukan `Navigator`, dialog, dan bottom sheet.
  * Ubah `_AppSecurityGate` menjadi **fail-closed**: pada state `error`, tampilkan layar terkunci dengan tombol *Coba Lagi* alih-alih `FoundationWorkspaceScreen`.
  * Naikkan/hapus timeout 500ms pada pembacaan `FlutterSecureStorage`, dan apabila `lockEnabled == true` sementara pembacaan keystore gagal/timeout, pertahankan status terkunci dengan prompt *Coba Lagi*.

---

### [C-02] Restore JSON Menonaktifkan Kunci PIN Diam-Diam & Ekspor `.db` Membocorkan Kunci Keamanan Lokal
* **Kategori:** Keamanan & Backup/Restore
* **Lokasi:** `lib/features/settings/data/backup_restore_service.dart:30-36, 108-133, 215-235, 287-358`
* **Temuan & Dampak:**
  1. Di `restoreFromJsonString()` (baris 108–123), `txn.delete('app_settings')` menghapus seluruh baris termasuk `app_lock_enabled`, lalu proses insert melewati `_excludedSecuritySettingKeys`. Akibatnya, memulihkan cadangan `.json` **secara diam-diam mematikan Kunci PIN**, sementara hash PIN tertinggal yatim di `FlutterSecureStorage`.
  2. Di `exportAndShareDbBackup()` (baris 215–235), file `.db` disalin mentah tanpa menghapus `_excludedSecuritySettingKeys` (`app_lock_enabled`, `fallback_app_pin`, `pin_failed_attempts`, `pin_lockout_until`), sehingga membocorkan state keamanan lokal ke file yang dibagikan.
  3. Di `restoreFromDbFile()` (baris 334–357), penggantian file `.db` langsung menimpa status keamanan perangkat lokal dengan status keamanan dari file cadangan.
* **Solusi:**
  * Pada `restoreFromJsonString()`: hapus hanya baris `app_settings` di luar `_excludedSecuritySettingKeys` (atau simpan *snapshot* kunci keamanan lokal lalu kembalikan dalam transaksi yang sama).
  * Pada `exportAndShareDbBackup()`: salin `.db` ke file sementara terlebih dahulu, buka salinan tersebut, jalankan `DELETE FROM app_settings WHERE setting_key IN (...)` dan `VACUUM;`, tutup, barulah dibagikan.
  * Pada `restoreFromDbFile()`: ambil *snapshot* baris keamanan lokal sebelum `currentDb.close()`, lalu setelah DB hasil restore dibuka, bersihkan kunci keamanan bawaan file backup dan tulis ulang milik perangkat lokal.

---

### [C-03] APK Rilis & CI/CD Ditandatangani dengan *Debug Keystore* Sementara (Mematahkan Update OTA)
* **Kategori:** DevOps, Keamanan & Rilis
* **Lokasi:**
  * `android/app/build.gradle.kts:11-16, 42-61`
  * `.github/workflows/ci_and_release.yml:107-129`
* **Temuan & Dampak:**
  * `build.gradle.kts:55-59` diam-diam mundur ke `signingConfigs.getByName("debug")` jika `android/key.properties` tidak ditemukan.
  * Workflow GitHub Actions (`ci_and_release.yml`) membangun `flutter build apk --release` dan mengunggah `kaskita-release.apk` ke GitHub Releases tanpa mendekode *release keystore*.
  * Setiap *runner* CI menghasilkan `~/.android/debug.keystore` baru secara acak. Akibatnya, setiap rilis baru memiliki sertifikat penandatanganan berbeda -> **Android menolak instalasi pembaruan OTA (*signature mismatch*)**, memaksa pengguna menghapus aplikasi (dan berisiko kehilangan seluruh data keuangan lokal).
* **Solusi:**
  * Simpan *release keystore* permanen di GitHub Actions Secrets (`ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`) dan dekode menjadi `android/key.properties` + file `.jks` sebelum langkah build.
  * Di `build.gradle.kts`, gagalkan (*throw GradleException*) build `release` ketika `System.getenv("CI") == "true"` dan `hasReleaseKeystore == false`.

---

### [C-04] Korupsi Saldo Dompet Terarsip (*Phantom Balance*) & Kekayaan Bersih ($W_{\text{bersih}}$)
* **Kategori:** Integritas Data & Logika Akuntansi
* **Lokasi:**
  * `lib/features/transactions/data/transaction_rollback_helper.dart:94-109, 127-143`
  * `lib/features/debts/data/debt_settlement_helper.dart:307-326`
  * `lib/features/wallets/data/wallet_repository.dart:191-218`
* **Temuan & Dampak:**
  * `archiveWallet` menjamin dompet terarsip (`is_archived = 1`) selalu bersaldo `Rp 0` karena perhitungan $S_{\text{dompet}}$, $D_{\text{aman}}$, dan $W_{\text{bersih}}$ hanya menjumlahkan `WHERE is_archived = 0`.
  * Namun, `rollbackAndDeleteInTxn` memanggil `getWalletBalance(txn, walletId)` dengan default `requireActive: false` dan mengubah `current_balance` dompet meski `is_archived = 1`. Hal serupa terjadi di `cancelPaymentInTxn` (`debt_settlement_helper.dart:308-325`).
  * **3 Skenario Korupsi Nyata:**
    1. Menghapus transaksi lama milik dompet terarsip membuat dompet terarsip menyimpan saldo `+/- amount` yang tidak terlihat oleh $S_{\text{dompet}}$ / $W_{\text{bersih}}$.
    2. Mengubah transaksi dari dompet terarsip ke dompet aktif mengembalikan `+amount` ke dompet terarsip dan memotong `-amount` dari dompet aktif -> **$S_{\text{dompet}}$ dan $W_{\text{bersih}}$ berkurang permanen**.
    3. Membatalkan cicilan `CASH` atau `AUTO_NETTING` berbasis dompet terarsip menggeser saldo dompet terarsip dari nol dan mendesinkronkan $W_{\text{bersih}}$.
* **Solusi:**
  * Wajibkan pemeriksaan `is_archived = 0` (`requireActive: true`) pada `walletId` dan `targetWalletId` di `rollbackAndDeleteInTxn` serta `cancelPaymentInTxn`, dan lempar kode error khusus terlokalisasi (mis. `AppErrorCode.walletArchivedLocked`) yang memberi tahu pengguna untuk mengaktifkan/membuka arsip dompet terlebih dahulu jika ingin memodifikasi histori dompet tersebut.

---

### [C-05] Auto-Netting Non-Tunai Berlebih Memalsukan/Menghapus Kas saat Diedit & Hilang dari Grafik 6 Bulan
* **Kategori:** Integritas Data & Logika Akuntansi
* **Lokasi:**
  * `lib/features/debts/data/debt_settlement_helper.dart:225-249`
  * `lib/features/transactions/presentation/widgets/transaction_form_sheet.dart:77-90`
  * `lib/features/transactions/presentation/widgets/transaction_form_actions.dart:170-177, 264-277`
  * `lib/features/reports/data/report_repository.dart:67-68`
* **Temuan & Dampak:**
  * Saat Auto-Netting dijalankan dalam mode non-tunai (`nonCashOnly = true`, `walletId = null`) dengan nominal melebihi hutang lawan, sistem membuat transaksi sisa `excessTrxId` (`trx_type = 'RECEIVABLE_OUT'` atau `'DEBT_IN'`, `wallet_id = null`, `total_wallet_amount = 0`) yang terhubung ke baris `debts` dengan `principal_amount = remainingToOffset`.
  * **Bug A (Pemalsuan/Penghapusan Kas):** Karena tipe transaksinya termasuk `_editableTrxTypes`, mengetuk baris ini di Beranda membuka `TransactionFormSheet` dengan `_totalWalletAmount = 0` dan `_walletId = null` (yang diam-diam diisi dompet aktif pertama oleh `resolveEffectiveWalletId`). Saat pengguna memasukkan nominal dan menyimpan, rollback tidak mengubah dompet lama (`null`), tetapi `writeTransactionAndDebtInTxn` langsung menambah/memotong dompet aktif sebesar `totalWalletAmount` -> **menciptakan atau melenyapkan uang tunai fiktif**.
  * **Bug B (Laporan Kurang Catat):** `ReportRepository.getSixMonthComparison:67-68` hanya menjumlahkan `total_wallet_amount` untuk `RECEIVABLE_OUT`, sehingga piutang sisa dari Auto-Netting non-tunai (`total_wallet_amount = 0`) tidak terhitung di grafik 6 bulan.
* **Solusi:**
  * Tolak pengeditan berbasis dompet untuk transaksi hutang dengan `wallet_id == null` (atau pertahankan mode non-tunai `wallet_id = null` pada `updateTransaction` tanpa menyentuh saldo dompet).
  * Di `ReportRepository.getSixMonthComparison`, lakukan `LEFT JOIN debts d ON d.source_transaction_id = t.id` dan gunakan `COALESCE(d.principal_amount, t.total_wallet_amount)` untuk `RECEIVABLE_OUT`.

---

### [C-06] 3 Aksi Destruktif Tanpa Dialog Konfirmasi
* **Kategori:** UI/UX & Keamanan Data Pengguna
* **Lokasi:**
  * `lib/features/transactions/presentation/widgets/transaction_form_actions.dart:282-307` & `transaction_form_header.dart:38-47`
  * `lib/features/wallets/presentation/widgets/wallet_form_sheet.dart:115-140, 178-187`
  * `lib/features/settings/presentation/settings_tab_view.dart:303-324`
* **Temuan & Dampak:**
  1. **Hapus Transaksi di Form Edit:** Mengetuk ikon tempat sampah di AppBar langsung menghapus transaksi permanen jika tidak memicu overdraft (padahal string `deleteTransactionConfirmTitle/Subtitle` sudah tersedia).
  2. **Arsipkan/Hapus Dompet:** Ikon tempat sampah merah yang bersebelahan persis dengan tombol Tutup (`X`) langsung mengeksekusi `_archiveWallet()` pada satu sentuhan tanpa konfirmasi.
  3. **Pulihkan Cadangan (.JSON / .DB):** Mengetuk opsi Restore langsung membuka pemilih file dan menimpa seluruh 7 tabel SQLite tanpa peringatan bahwa data saat ini akan digantikan permanen.
* **Solusi:**
  * Tampilkan `AlertDialog` konfirmasi destruktif (dengan tombol aksi berwarna `AppColors.negative` dan kontras teks aman) sebelum menghapus transaksi di form edit, sebelum mengarsipkan dompet, dan sebelum menjalankan `restoreFromBackupFile()`.

---

### [C-07] Kegagalan Kontras Warna Ekstrem di Dark Mode (`1.67:1` & `2.69:1`)
* **Kategori:** UI/UX & Aksesibilitas (WCAG 1.4.3 AA)
* **Lokasi:**
  * `lib/core/widgets/overdraft_confirm_dialog.dart:169-176` (`#FFFFFF` di atas `#FBBF24` -> **1.67:1**)
  * `lib/core/theme/app_theme.dart:52-53` (`onError: Colors.white` di atas `#FB7185` -> **2.69:1**)
  * `lib/features/settings/presentation/settings_tab_view.dart:66-70`
  * `lib/features/debts/presentation/widgets/contact_and_cap_sheets.dart:222-226`
  * `lib/features/wallets/presentation/widgets/category_management_sheet.dart:76-80`
* **Temuan & Dampak:** Label putih di atas tombol kuning terang (`darkWarning`) dan merah muda terang (`darkNegative`) pada Dark Mode hampir tidak terbaca pada aksi paling berisiko (konfirmasi overdraft, hapus data, reset database).
* **Solusi:**
  * Tambahkan token adaptif `AppColors.onWarning(context)` dan `AppColors.onNegative(context)` yang mengembalikan `AppColors.darkBackground` (`#0E1014`) di Dark Mode dan `Colors.white` di Light Mode (rasio Dark Mode naik menjadi **11.41:1** dan **7.07:1**), lalu terapkan di `AppTheme.darkTheme` (`onError`) dan keempat dialog/tombol terkait.

---

### [C-08] *RenderFlex Overflow* Pasti Terjadi di Layar 360px (`DebtSettlementSheet`) & Skala Teks 1.3x–2.0x
* **Kategori:** UI/UX, Responsivitas & Aksesibilitas (WCAG 1.4.4 AA)
* **Lokasi:**
  * `lib/features/debts/presentation/widgets/debt_settlement_sheet.dart:377-395`
  * `lib/features/transactions/presentation/widgets/unified_period_ledger_card.dart:33-40`
  * `lib/features/transactions/presentation/widgets/calendar_ledger_view.dart:58, 189-247`
  * `lib/features/reports/presentation/widgets/category_doughnut_chart.dart:49, 57, 98`
* **Temuan & Dampak:**
  1. `DebtSettlementSheet` (`baris 377–395`) meletakkan `ActionChip("Lunasi Sisa (Rp ...)")` dan `TabularCurrencyText(fontSize: 26)` dalam `Row` tanpa `Flexible`/`Expanded`/`FittedBox` maupun jarak. Di layar `360px` (ruang bersih `300px`), nominal Rp 100.000 saja (~315px) langsung memicu *horizontal overflow*.
  2. `StickyLedgerHeaderDelegate.computeHeight` menjepit `textScale` di angka `1.35`, sehingga pengguna dengan skala font aksesibilitas `1.5x–2.0x` mengalami *vertical overflow* pada header Beranda.
  3. `TableCalendar(rowHeight: 56)` meluap vertikal saat menampilkan 3 baris (tanggal + masuk + keluar) pada skala font >= `1.15x–1.5x`.
  4. Pusat `CategoryDoughnutChart` (`SizedBox(width: 100)`, `centerSpaceRadius: 56`) bertabrakan dengan cincin grafik pada skala teks >= `1.5x`.
* **Solusi:**
  * Ubah baris `DebtSettlementSheet` menjadi `Wrap` atau bungkus chip dengan `Flexible` + nominal dengan `Expanded(child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerRight, ...))`.
  * Naikkan/hapus batas clamp `1.35` pada `StickyLedgerHeaderDelegate.computeHeight` hingga `2.0` (atau hitung tinggi dinamis berdasarkan `TextScaler`).
  * Skalakan `TableCalendar.rowHeight` dan `daysOfWeekHeight` berdasarkan `MediaQuery.textScalerOf(context)`.
  * Bungkus teks pusat `CategoryDoughnutChart` dengan `FittedBox(fit: BoxFit.scaleDown)` dalam batas aman `centerSpaceRadius * 1.75`.

---

### [C-09] Aksesibilitas Semantik Nihil (`0` `Semantics`): Tombol Ikon Tanpa Label & Grafik `fl_chart` Bisu
* **Kategori:** Aksesibilitas (WCAG 1.1.1 & 4.1.2 Level A)
* **Lokasi:**
  * Seluruh `lib/` (`0` penggunaan `Semantics`, `MergeSemantics`, `ExcludeSemantics`, `liveRegion`, `semanticLabel`)
  * `lib/features/settings/presentation/widgets/pin_keypad_widgets.dart:6-39, 70-91`
  * `lib/core/widgets/custom_numpad.dart:229-233` & `lib/core/widgets/numpad_calculator_panel.dart:155-307`
  * `lib/features/reports/presentation/widgets/monthly_comparison_chart_card.dart:55-179` & `category_doughnut_chart.dart:48-142`
  * `IconButton` tanpa `tooltip`: `pin_lock_and_setup_views.dart:224,334`, `category_breakdown_card.dart:204,221`, `clean_invoice_receipt_sheet.dart:114`, `contact_and_cap_sheets.dart:134,329`, `debt_settlement_sheet.dart:229`, `wallet_transfer_sheet.dart:222`
* **Temuan & Dampak:**
  * Pengguna TalkBack/VoiceOver tidak mengetahui fungsi tombol hapus (`⌫`), tombol biometrik, simbol operator kalkulator (`÷`, `×`, `−`, `+`, `,`, `=`), tombol tutup (`×`), tombol tukar dompet, maupun jumlah digit PIN yang sudah dimasukkan pada `PinDigitDots`.
  * `BarChart` (perbandingan 6 bulan) dan `PieChart` (donat kategori) dirender lewat `CustomPaint` tanpa alternatif semantik, sehingga data keuangan pada grafik sama sekali tidak dapat diakses oleh pembaca layar maupun navigasi keyboard.
* **Solusi:**
  * Tambahkan `tooltip` terlokalisasi pada semua `IconButton` dan `Semantics(button: true, label: ...)` pada tombol PIN, `CustomNumpad`, operator kalkulator, serta `PinDigitDots` (`"X dari 6 digit PIN terisi"`).
  * Bungkus `BarChart` dengan `Semantics(label: ringkasan6Bulan, excludeSemantics: true)` (serta pertimbangkan opsi tampilan tabel teks) dan bungkus pusat `CategoryDoughnutChart` dengan `Semantics(liveRegion: true)` sambil mengecualikan kanvas pie yang sudah terwakili oleh daftar kategori di bawahnya.

---

## 4. Temuan Tingkat TINGGI (High)

> Masalah serius yang memengaruhi kenyamanan pengguna, akurasi data pada skenario tepi, kompatibilitas iOS/Android, atau privasi. **Prioritas utama untuk siklus perbaikan berikutnya.**

### [H-01] Target Sentuh (*Touch Target*) Terlalu Kecil (< 48x48dp Android / < 44x44pt iOS)
* **Kategori:** UI/UX & Aksesibilitas (WCAG 2.5.8)
* **Lokasi:**
  * `lib/core/presentation/widgets/home_app_bar_actions.dart:35-52, 72-93, 109-138` (tombol mata 32x32dp, tombol `<`/`>` **26x28dp**, label periode ~28dp)
  * `lib/features/debts/presentation/widgets/debt_directory_widgets.dart:104-130` (edit batas piutang **~22dp**)
  * `lib/features/debts/presentation/widgets/debt_smart_alert_banners.dart:168-194` (`Checkbox` **22x22dp**)
  * `lib/features/debts/presentation/debt_directory_tab_view.dart:69-90, 184-191` (`ChoiceChip` & tombol tambah ~30–32dp)
  * `lib/core/widgets/numpad_key_button.dart:55, 198, 244` & `numpad_calculator_panel.dart:341` (tombol numpad 46dp, chip cepat & kalkulator **32dp**)
  * Pill kustom & `IconButton` compact (28–40dp): `unified_ledger_summary_card.dart:229`, `period_summary_header.dart:124`, `transaction_form_header.dart:259`, `category_breakdown_card.dart:204,221,362`, `settings_preferences_cards.dart:216`, `wallet_form_sheet.dart:308`, `contact_detail_screen.dart:328`, `monthly_ledger_view.dart:161`
* **Solusi:** Lepas `MaterialTapTargetSize.shrinkWrap` dan `VisualDensity.compact` yang memotong area sentuh di bawah 48dp; tingkatkan tinggi minimum `NumpadKeyButton` menjadi `48dp`; gunakan `ConstrainedBox(minWidth: 48, minHeight: 48)` atau padding sentuh transparan agar visual tetap ringkas namun area tap memenuhi standar.

---

### [H-02] Warna Hex Kategori Default & Badge Gagal Kontras WCAG AA di Dark Mode
* **Kategori:** UI/UX & Aksesibilitas (WCAG 1.4.3 AA)
* **Lokasi:**
  * `lib/core/constants/app_constants.dart:35-103` (dirender di `category_breakdown_card.dart:255,323` & `category_doughnut_chart.dart:44,132`)
  * `lib/core/theme/app_colors.dart:42-43` & `status_badge.dart:106-109` (`darkMutation` di `darkMutationBg` = **4.07:1**)
  * `lib/features/debts/presentation/widgets/debt_smart_alert_banners.dart:85, 100` (**4.39:1** di Light Mode)
  * `lib/features/transactions/presentation/widgets/calendar_ledger_view.dart:115` (tanggal luar bulan **1.74:1 / 2.18:1**)
* **Temuan:** 6 dari 7 warna kategori default (termasuk `#0F5247` = **1.94:1**, `#1D4ED8` = **2.62:1**) tidak terbaca di atas kartu Dark Mode `#161920`, dan `#D97706` gagal di Light Mode (**3.19:1**). Selain itu `#9333EA` (Hiburan) berupa ungu jenuh yang kurang selaras dengan palet *warm stone*.
* **Solusi:** Buat helper `CategoryIconMapper.resolveAdaptiveColor(BuildContext context, String hex)` yang menaikkan kecerahan (HSL *lightness* >= 0.65) saat Dark Mode dan menggelapkan amber saat Light Mode; ubah `darkMutationBg` ke `#172554` (atau teks `#93C5FD` -> **5.74:1**); gunakan `AppColors.warningBg(context)` pada banner rem piutang.

---

### [H-03] `TableCalendar`: Header Hari Selalu Bahasa Inggris & Potensi Crash di Luar 2020–2035
* **Kategori:** UI/UX, Lokalisasi & Stabilitas
* **Lokasi:** `lib/features/transactions/presentation/widgets/calendar_ledger_view.dart:49-68`
* **Temuan:**
  1. `TableCalendar` tidak meneruskan parameter `locale` maupun `daysOfWeekBuilder`, sehingga judul hari **selalu tampil dalam bahasa Inggris (`Mon`–`Sun`)** meski bahasa aplikasi adalah Indonesia (`id`).
  2. `focusedDay` diambil mentah dari `selectedPeriodProvider` tanpa dibatasi ke rentang `firstDay: 2020-01-01` .. `lastDay: 2035-12-31`. Menggeser bulan melewati batas tersebut memicu *assertion error* `TableCalendar`.
* **Solusi:** Tambahkan `daysOfWeekBuilder` berbasis `DateFormatter.shortDayName(day, localeCode: langCode)` dan lakukan *clamping* `focusedDay` agar selalu berada di dalam `[firstDay, lastDay]`.

---

### [H-04] Kebocoran Lokalisasi (`rb`/`jt` di Mode EN, Chip `+10rb`, Share Struk, Copy Hapus Kategori & Chart Kosong Keliru)
* **Kategori:** UI/UX & Lokalisasi (`id`/`en`)
* **Lokasi:**
  * `lib/core/widgets/tabular_currency_text.dart:58-59`, `calendar_ledger_view.dart:207,222`, `monthly_comparison_chart_card.dart:109` (`formatCompact` tidak mengirim `localeCode` -> menampilkan `rb`/`jt` pada mode Inggris)
  * `lib/core/widgets/custom_numpad.dart:162-180` (chip `'+10rb'`, `'+20rb'`, `'+50rb'`, `'+100rb'` hardcoded)
  * `lib/features/debts/presentation/widgets/clean_invoice_receipt_sheet.dart:78-79, 298` (caption share hardcoded bahasa Indonesia & tanggal riwayat tampil mentah `YYYY-MM-DD`)
  * `lib/features/wallets/presentation/widgets/category_management_sheet.dart:69-70` (konfirmasi hapus kategori memakai `deleteTransactionConfirmSubtitle` yang membicarakan rollback saldo dompet & buku hutang!)
  * `lib/features/reports/presentation/widgets/category_breakdown_card.dart:230-234` (pesan kosong tetap bertuliskan *"pengeluaran konsumsi pada bulan terpilih"* meski tab **Pemasukan** atau periode **Harian/Mingguan/Tahunan** yang sedang aktif)
* **Solusi:** Teruskan `localeCode: context.currentLanguageCode` pada seluruh pemanggilan `CurrencyFormatter.formatCompact`; lokalisasi quick chips, caption share struk, dan format tanggal struk; tambahkan kunci ARB khusus `deleteCategoryConfirmTitle/Subtitle` serta pesan kosong grafik yang sadar tipe (Pemasukan vs Pengeluaran) dan periode.

---

### [H-05] Alur UX Kontradiktif pada Hapus Kontak & Ketuk Baris Transfer/Pelunasan Langsung Memicu Hapus
* **Kategori:** UI/UX
* **Lokasi:**
  * `lib/features/debts/presentation/widgets/contact_and_cap_sheets.dart:192-232` vs `lib/features/debts/data/debt_repository.dart:184-196`
  * `lib/features/transactions/presentation/widgets/daily_transaction_group_card.dart:52-101`
* **Temuan:**
  1. Saat menghapus kontak yang memiliki tagihan, dialog menampilkan pesan *"X tagihan aktif terkait kontak ini juga akan ikut terhapus"* beserta tombol **Hapus** aktif—padahal `DebtRepository.deleteContact` **memblokir penghapusan** dengan `errContactHasLinkedDebts`. Pengguna dijanjikan penghapusan lalu langsung diberi error.
  2. Mengetuk baris `TRANSFER`, `RECEIVABLE_SETTLE`, atau `PAYABLE_SETTLE` di Beranda tidak menampilkan detail transaksi, melainkan langsung memunculkan dialog **Hapus Transaksi** (dengan tombol warna aksen utama, bukan merah destruktif).
* **Solusi:**
  * Jika kontak masih memiliki hutang/piutang terkait, tampilkan dialog informatif bahwa transaksi terkait harus diselesaikan/dihapus dulu (tanpa tombol Hapus yang pasti gagal).
  * Buat *bottom sheet* detail transaksi ringkas untuk `TRANSFER` dan `*_SETTLE`, lalu letakkan tombol **Hapus** berwarna merah destruktif di dalamnya.

---

### [H-06] Pesan Error PIN Terpotong (`height: 20`) & Sheet/Layar PIN Tidak Scrollable
* **Kategori:** UI/UX & Responsivitas
* **Lokasi:**
  * `lib/features/settings/presentation/widgets/pin_lock_and_setup_views.dart:71, 102-114, 214, 237-249, 324, 347-359`
  * `lib/features/wallets/presentation/widgets/onboarding_balance_sheet.dart:67-139`
  * `lib/features/debts/presentation/widgets/contact_and_cap_sheets.dart:112-175, 314-367`
* **Temuan:** Pesan lockout PIN (`errPinLockedTooManyAttempts`) terdiri dari 2–3 baris pada layar 360px dan terpotong vertikal oleh `SizedBox(height: 20)`. Selain itu, `PinLockOverlay`, `PinSetupSheet`, `PinVerifySheet`, `OnboardingBalanceSheet`, `ContactFormSheet`, dan `LendingCapSheet` tidak dibungkus `SingleChildScrollView`, sehingga meluap (*overflow*) pada layar 360x640, orientasi lanskap, atau skala font besar.
* **Solusi:** Ganti `SizedBox(height: 20)` dengan `ConstrainedBox(constraints: const BoxConstraints(minHeight: 20))` dan bungkus seluruh body layar/sheet tersebut dengan `SingleChildScrollView`.

---

### [H-07] Tidak Ada `liveRegion` (Error/Alert Dinamis) & Peran Semantik Kontrol Kustom
* **Kategori:** Aksesibilitas (WCAG 1.3.1, 4.1.2, 4.1.3)
* **Lokasi:**
  * Error/alert dinamis tanpa `liveRegion`: `pin_lock_and_setup_views.dart:102,237,347`, `numpad_calculator_panel.dart:90-117`, `debt_smart_alert_banners.dart:82-198`, dan seluruh `CircularProgressIndicator()` tanpa `semanticsLabel`.
  * Kontrol kustom tanpa `Semantics(button: true, selected: ...)`: `_FilterPill`, `_SubTabButton`, `_QuickDatePill`, `_GranularityChip`, `_SelectorChip`, `_WalletTypeChip`, tile grid dompet/kategori, dan kotak porsi teman.
  * `Switch` terpisah dari teks labelnya: `split_expense_section.dart:78-107`, `debt_settlement_options.dart:64-88`.
  * `LinearProgressIndicator` tanpa `semanticsLabel`/`semanticsValue`: `debt_directory_widgets.dart:136`, `active_debt_row.dart:72`.
  * Ikon kunci transaksi terkunci tanpa tooltip/label: `daily_transaction_group_card.dart:293-297`.
* **Solusi:** Bungkus pesan error/alert dinamis dengan `Semantics(container: true, liveRegion: true)`; ganti `Row + Switch` dengan `SwitchListTile` (dan `Row + Checkbox` dengan `CheckboxListTile`); tambahkan `Semantics(button: true, selected: ...)` pada seluruh chip/tab/tile kustom; lengkapi `semanticsLabel`/`semanticsValue` pada indikator progres & loading.

---

### [H-08] Dompet Saldo Minus (*Overdraft*) Tidak Bisa Diedit & Merusak `CustomNumpad`
* **Kategori:** Integritas Data & UI/UX
* **Lokasi:**
  * `lib/features/wallets/data/wallet_repository.dart:153-189` (baris 166)
  * `lib/features/wallets/presentation/widgets/wallet_form_sheet.dart:63, 268-283`
  * `lib/core/widgets/custom_numpad.dart:71-95`
* **Temuan:** Aplikasi mendukung dompet bersaldo minus (*overdraft*), namun `WalletRepository.updateWallet` melempar `amountMustBePositive` jika `currentBalance < 0` sehingga pengguna **tidak dapat mengganti nama atau jenis dompet** yang sedang minus. Lebih lanjut, di `CustomNumpad`, menekan backspace pada angka negatif (`widget.amount <= 9` bernilai `true`) langsung mereset `-50000` menjadi `0`, dan tampilan nominal di `WalletFormSheet` memakai warna hijau (`positive`).
* **Solusi:** Izinkan `currentBalance` negatif pada `updateWallet` (atau pisahkan penyuntingan metadata dompet dari penyesuaian saldo), tampilkan warna semantik negatif saat saldo `< 0`, dan tangani tanda negatif secara eksplisit pada `CustomNumpad`/`WalletFormSheet`.

---

### [H-09] Pergeseran (*Drift*) `late_count` saat Membatalkan Cicilan pada Hutang Multi-Pembayaran
* **Kategori:** Logika Akuntansi & Buku Hutang
* **Lokasi:** `lib/features/debts/data/debt_repository.dart:304-321` & `lib/features/debts/data/debt_settlement_helper.dart:206-223, 375-385`
* **Temuan:** `late_count` hanya bertambah saat pelunasan penutup (`PAID`) melewati `due_date`, tetapi `cancelPaymentInTxn` mengurangi `late_count` hanya jika cicilan yang dibatalkan bertanggal `> due_date` saat `prevStatus == 'PAID'`.
  * Jika hutang dibayar 2x (Cicilan 1 tepat waktu, Cicilan 2 telat -> `PAID`, `late_count = 1`) lalu Cicilan 1 dibatalkan, `late_count` tidak berkurang. Saat sisa dilunasi telat lagi, `late_count` menjadi `2` untuk satu hutang yang sama (*double-count*). Sebaliknya, membatalkan cicilan telat pada hutang yang ditutup *backdate* dapat mengurangi `late_count` milik hutang lain.
* **Solusi:** Hitung ulang `late_count` secara deterministik di dalam `recalculateContactBalance` dari tabel `debts` + `debt_payments` (jumlah piutang berstatus `PAID` dengan `MAX(payment_date) > due_date`), atau simpan flag `paid_late` pada tabel `debts` (migrasi skema v3).

---

### [H-10] *Race Condition* Inisialisasi `DatabaseHelper.database` & Nested `db.transaction` di `onCreate`/`onUpgrade`
* **Kategori:** Arsitektur, Reliabilitas & Database SQLite
* **Lokasi:** `lib/core/database/database_helper.dart:14-23, 52, 236`
* **Temuan:**
  1. Getter `DatabaseHelper.database` tidak menyimpan *in-flight* `Future<Database>? _openingFuture`. Saat *cold start*, 6 provider Riverpod memanggil `database` secara paralel sebelum `_database` terisi, sehingga memicu beberapa pemanggilan `openDatabase(...)` bersamaan.
  2. `createSchemaAndSeed` (`baris 52`) dan `onUpgradeDatabase` (`baris 236`) memanggil `db.transaction(...)` **di dalam** callback `onCreate`/`onUpgrade`, padahal `sqflite` sudah menjalankan callback tersebut di dalam transaksi internal dan memperingatkan potensi *deadlock* (terlihat pula dari peringatan `Warning database has been locked for 0:00:10.000000` saat pengujian).
* **Solusi:**
  * Memoisasi pembukaan database dengan `static Future<Database>? _openingFuture;` (dan bersihkan pada `finally` / `overrideForTest`).
  * Hapus pembungkus `await db.transaction(...)` di dalam `createSchemaAndSeed` dan `onUpgradeDatabase`; jalankan `db.execute(...)` / `db.batch()` langsung menggunakan parameter `db`.

---

### [H-11] Edit Transaksi Hutang Mereset `debts.id` & `debts.created_at` (Merusak Urutan FIFO)
* **Kategori:** Logika Akuntansi & Buku Hutang
* **Lokasi:**
  * `lib/features/transactions/data/transaction_repository.dart:149-179`
  * `lib/features/transactions/data/transaction_rollback_helper.dart:111-120, 316-353`
  * `lib/features/debts/data/debt_repository.dart:61, 240`
* **Temuan:** `updateTransaction` menghapus baris `debts` lama lalu memasukkan baris baru sehingga `debts.id` dan `debts.created_at` berganti ke waktu sekarang. Karena cicilan FIFO (`settleDebts` dan `executeAutoNettingInTxn`) diurutkan berdasarkan `created_at ASC, id ASC`, sekadar mengoreksi typo catatan pada hutang lama memindahkannya ke antrean paling belakang.
* **Solusi:** Simpan `transactions.created_at`, `debts.id`, dan `debts.created_at` sebelum rollback dan tulis kembali saat insert ulang (atau lakukan `UPDATE` in-place), serta pertimbangkan pengurutan FIFO berdasarkan `trx_date ASC, id ASC`.

---

### [H-12] Sinkronisasi State & Pembersihan Tidak Lengkap pada Reset Data, Restore, & Demo Data
* **Kategori:** State Management, Privasi & Integritas Sistem
* **Lokasi:**
  * `lib/features/settings/providers/settings_provider.dart:158-197`
  * `lib/core/providers/ledger_overview_provider.dart:39-68`
* **Temuan:**
  1. **`resetAllFinancialData()` tidak pernah memanggil `notificationReminderServiceProvider.cancelAllReminders()`** -> pengingat jatuh tempo berisi nama kontak & nominal hutang yang sudah dihapus tetap aktif di `AlarmManager`/`UNUserNotificationCenter` dan akan tetap muncul di hari-H!
  2. `restoreFromBackupFile()` hanya memanggil `refresh()` keamanan, tidak memperbarui `themeModeProvider`, `appLocaleProvider`, atau `homeBalanceCardVisibleProvider` dari data `app_settings` hasil restore.
  3. `LedgerOverviewNotifier.loadDemoData()` tidak mereset `selectedWalletIdProvider` ke `null` (sehingga jika pengguna sebelumnya memfilter dompet ID tertentu yang terhapus saat seeding, Beranda menampilkan `Rp 0`), serta tidak menyegarkan `settingsProvider` maupun pengingat notifikasi.
* **Solusi:** Panggil `cancelAllReminders()` pada `resetAllFinancialData()`, muat ulang preferensi UI dari `loadStartupSettings()` setelah restore, serta reset `selectedWalletIdProvider` dan sinkronkan `settingsProvider` + notifikasi pada `loadDemoData()`.

---

### [H-13] Tidak Ada `FLAG_SECURE` (Android) & Tirai Privasi *App-Switcher* saat `inactive`/`hidden`
* **Kategori:** Keamanan & Privasi
* **Lokasi:**
  * `android/app/src/main/kotlin/com/example/kaskita/MainActivity.kt:1-5`
  * `ios/Runner/AppDelegate.swift:1-16`, `ios/Runner/SceneDelegate.swift:1-6`
  * `lib/app.dart:34-42`
* **Temuan:** OS mengambil tangkapan layar untuk menu *Recent Apps / App Switcher* pada fase `AppLifecycleState.inactive` (sebelum `paused`). Karena `lib/app.dart` baru mengunci pada `paused` dan `MainActivity.kt` tidak memasang `FLAG_SECURE`, saldo dompet dan daftar hutang terekspos di pratinjau multitasking maupun rekaman layar.
* **Solusi:** Pasang tirai privasi (*privacy overlay*) di `MaterialApp.builder` setiap kali lifecycle memasuki `inactive`/`hidden`, aktifkan `WindowManager.LayoutParams.FLAG_SECURE` di `MainActivity.kt` (dapat diikat ke status App Lock via `MethodChannel`), dan tambahkan blur/cover overlay di `SceneDelegate.swift`.

---

### [H-14] File Cadangan Tak Terenkripsi & Struk PNG Tertinggal Permanen di Direktori Temp
* **Kategori:** Keamanan & Privasi
* **Lokasi:**
  * `lib/features/settings/data/backup_restore_service.dart:200-250, 254-283`
  * `lib/features/debts/presentation/widgets/clean_invoice_receipt_sheet.dart:67-81`
* **Temuan:** File `kaskita_backup_*.json`, `kaskita_backup_*.db`, `kaskita_transaksi_*.csv`, dan `struk_kaskita_*.png` ditulis ke `getTemporaryDirectory()` dan tidak pernah dibersihkan setelah dibagikan. `FilePicker.clearTemporaryFiles()` juga tidak pernah dipanggil setelah proses restore.
* **Solusi:** Lakukan pembersihan berkala file sementara berprefiks `kaskita_backup_*`, `kaskita_transaksi_*`, `struk_kaskita_*` (mis. saat startup untuk file berumur >5 menit agar intent berbagi selesai membacanya), panggil `FilePicker.clearTemporaryFiles()` pasca restore, dan pertimbangkan opsi enkripsi passphrase (AES-GCM) atau peringatan bahwa file backup tidak terenkripsi.

---

### [H-15] Validasi Restore `.db` Belum Memeriksa Foreign Key, Kolom, maupun Trigger/View Berbahaya + Penggantian Non-Atomik
* **Kategori:** Keamanan & Reliabilitas Data
* **Lokasi:** `lib/features/settings/data/backup_restore_service.dart:287-358`
* **Temuan:**
  1. `restoreFromDbFile()` hanya mengecek `PRAGMA integrity_check`, `user_version`, dan keberadaan 7 nama tabel. File `.db` tidak tepercaya dengan **SQLite `TRIGGER` atau `VIEW` berbahaya**, pelanggaran *foreign key*, atau kolom yang kurang tetap lolos validasi.
  2. Penggantian file memakai `.copy()` berulang (bukan `rename()` atomik) dan menghapus `.bak` sebelum menguji pembukaan ulang + migrasi `onUpgrade`. Jika ruang penyimpanan penuh saat rollback `.copy()`, database bisa rusak permanen.
* **Solusi:** Tolak `.db` yang memiliki objek `type IN ('trigger', 'view')` di `sqlite_master`, pastikan `PRAGMA foreign_key_check` kosong, dan verifikasi nama kolom wajib per tabel via `PRAGMA table_info(<table>)`. Salin ke `$targetPath.new` di direktori yang sama, tukar memakai `rename()` atomik, verifikasi pembukaan ulang melalui `_dbHelper.database`, baru hapus `.bak`.

---

### [H-16] Hilangnya `NSFaceIDUsageDescription` di iOS & Bundle ID Template `com.example.kaskita`
* **Kategori:** Konfigurasi Platform (iOS & Android)
* **Lokasi:**
  * `ios/Runner/Info.plist:1-70` (`CFBundleDisplayName` = `"Kaskita"`, tanpa `NSFaceIDUsageDescription`)
  * `ios/Runner.xcodeproj/project.pbxproj:375, 554, 576` (`PRODUCT_BUNDLE_IDENTIFIER = com.example.kaskita`)
  * `android/app/build.gradle.kts:19` (`namespace = "com.example.kaskita"` vs `applicationId = "id.kaskita.app"`)
* **Temuan:** Tanpa `NSFaceIDUsageDescription`, autentikasi Face ID (`local_auth`) pada iOS akan gagal/crash dan ditolak App Store Connect. Bundle ID iOS masih memakai placeholder `com.example.kaskita`.
* **Solusi:** Tambahkan `<key>NSFaceIDUsageDescription</key>` pada `Info.plist`, ubah `CFBundleDisplayName` menjadi `KasKita`, serta samakan `PRODUCT_BUNDLE_IDENTIFIER` iOS (dan idealnya `namespace` Android) menjadi `id.kaskita.app`.

---

### [H-17] Desinkronisasi Versi (`1.1.1+9` vs `1.2.0+10`) & Bug Parsing Semver Pre-Release (`v1.2.0-rc2` -> `1.2.2`)
* **Kategori:** OTA Update & Manajemen Rilis
* **Lokasi:**
  * `pubspec.yaml:19` (`1.1.1+9`) & `lib/core/constants/app_constants.dart:5` (`'1.1.1'`) vs `README.md:3, 83` (`1.2.0+10`)
  * `lib/features/settings/models/settings_models.dart:54-64`
* **Temuan:**
  1. Jika tag rilis `v1.2.0` dibuat dari kondisi saat ini, aplikasi terpasang melaporkan versi `1.1.1` sehingga OTA akan **selalu memunculkan notifikasi pembaruan tanpa henti** dan Pengaturan menampilkan `v1.1.1`.
  2. `_parseVersionTuple` menghapus karakter non-angka per segmen (`replaceAll(RegExp(r'[^0-9]'), '')`), sehingga `v1.2.0-rc2` diurai menjadi `(1, 2, 2)` — keliru dianggap lebih baru daripada rilis stabil `1.2.0` dan `1.2.1`.
* **Solusi:** Sinkronkan `pubspec.yaml` (`1.2.0+10`) dan `AppConstants.appVersion` (`1.2.0`), baca versi tampil di Pengaturan dari `PackageInfo.fromPlatform()`, tambahkan cek konsistensi versi di CI, dan pisahkan sufiks pre-release (`split('-').first`) sebelum mengurai tuple SemVer.

---

## 5. Temuan Tingkat SEDANG (Medium)

> Peningkatan kualitas UI/UX, performa, kebersihan arsitektur, pengerasan keamanan lanjutan, serta cakupan pengujian otomatis.

### [M-01] Edge-Case Responsivitas Layar 360px & Skala Font Besar pada 11 Komponen UI
* **Lokasi & Ringkasan:**
  1. `monthly_ledger_view.dart:136-171, 196-220`: Kolom nominal (`flex: 2`, ~80px) terpotong/terbungkus tanpa `FittedBox`; baris mingguan tidak sejajar dengan baris bulanan karena tidak memiliki spacer selebar `IconButton`.
  2. `unified_ledger_summary_card.dart:100,145`, `debt_directory_widgets.dart:50-76`, `wallet_form_sheet.dart:268`, `onboarding_balance_sheet.dart:121`, `wallet_transfer_sheet.dart:278`, `contact_and_cap_sheets.dart:351`: Nominal besar (`18–28sp`) tanpa `FittedBox(fit: BoxFit.scaleDown)` terbungkus 2 baris pada angka ratusan juta.
  3. `contact_detail_screen.dart:222-249, 311-343`: Dua tombol aksi berjejer sempit (~72px teks) dan `ListTile` riwayat pembayaran berdesakan tanpa `maxLines`/`overflow`.
  4. `active_debt_row.dart:31-94`: Tidak ada `SizedBox(width: 8)` antara kolom kiri/`LinearProgressIndicator` dan nominal kanan.
  5. `clean_invoice_receipt_sheet.dart:107,219,259,325`: Header title dan baris `invoiceRemainingTotal` tidak memakai `Flexible`; `_buildKeyValRow` tanpa jarak horizontal; daftar `activeDebts` tak terbatas pada `RepaintBoundary.toImage(pixelRatio: 3.0)` berisiko OOM / melewati batas tekstur GPU bila tagihan sangat banyak.
  6. `monthly_comparison_chart_card.dart:47-53`: Legenda memakai `Row` kaku (seharusnya `Wrap`).
  7. `wallet_transfer_sheet.dart:209-237`: Dua dropdown dompet berjejer horizontal menyisakan ~90px teks per dropdown; lebih nyaman ditumpuk vertikal dengan tombol tukar di tengah.
  8. `split_expense_section.dart:139-186`: Kotak porsi teman + tombol `Bagi Rata (50:50)` sempit tanpa `FittedBox`.
  9. `settings_tab_view.dart:114-118` & `overdraft_confirm_dialog.dart:97-163`: Konten `AlertDialog` catatan rilis OTA & dampak multi-dompet belum dibungkus `SingleChildScrollView`.
  10. `transaction_bottom_panels.dart:118-123, 231-236`: `GridView` memakai `childAspectRatio` tetap (`2.35` / `1.45`) yang meluap saat teks diperbesar; ganti dengan `mainAxisExtent` yang mengikuti `textScalerOf`.
  11. `app_theme.dart:167` (`NavigationBarThemeData(height: 68)`), `numpad_calculator_panel.dart:60` (`height: 32`), `numpad_key_button.dart:55,118` (`height: 46/98`), `daily_transaction_group_card.dart:262` (`width: 96`): Dimensi tetap memotong teks pada skala 1.5x–2.0x.
* **Solusi:** Terapkan `FittedBox(fit: BoxFit.scaleDown)`, `Wrap`, `SingleChildScrollView`, `ConstrainedBox(minHeight: ...)`, `mainAxisExtent` adaptif, dan batasi `pixelRatio` / paginasi item struk PNG jika tinggi melebihi batas aman.

---

### [M-02] Kesenjangan Design System (*Tactile Financial Ledger*) & Duplikasi Komponen
* **Lokasi:**
  * Nominal/angka tanpa `FontFeature.tabularFigures()`: `transaction_bottom_panels.dart:178-183`, `daily_transaction_group_card.dart:123-129, 139-142`, `split_expense_section.dart:195-206`, `active_debt_row.dart:52-58`, `wallet_transfer_sheet.dart:340-345`, `monthly_comparison_chart_card.dart:82-89`.
  * `clean_invoice_receipt_sheet.dart:175-181, 189, 234`: `DefaultTextStyle` menimpa `fontFamily` kembali ke Roboto default (bukan `PlusJakartaSans`) dan memakai `FontWeight.w800` yang tidak terdaftar di `pubspec.yaml:89-98` (hanya `400`–`700`).
  * `transaction_form_header.dart:191-194` & `transaction_context_selectors.dart:192-195`: Membungkus `TactileCard` dengan `InkWell` luar alih-alih meneruskan `onTap` langsung ke `TactileCard`.
  * 6 widget pill kustom hampir identik (`_FilterPill`, `_SubTabButton`, `_QuickDatePill`, `_GranularityChip`, `_WalletTypeChip`, `_SelectorChip`) tercampur dengan `ChoiceChip`/`ActionChip` M3 tanpa `chipTheme` di `app_theme.dart`.
  * `monthly_comparison_chart_card.dart:71-73`: Tooltip grafik putih di atas kartu putih tanpa `tooltipBorder`.
* **Solusi:** Gunakan `TabularCurrencyText` / `FontFeature.tabularFigures()` secara menyeluruh; sertakan `fontFamily: AppTheme.fontFamilyName` dan `FontWeight.w700` di struk; ekstrak komponen reusable `TactileFilterChip` di `lib/core/widgets/` + atur `chipTheme` di `app_theme.dart`; tambahkan border 1px pada tooltip grafik.

---

### [M-03] Gesekan Alur UX, State Error/Loading Hilang, & Inkonsistensi Antar-Tab
* **Lokasi & Temuan:**
  1. ***Infinite Loading* saat `transactionsProvider` Error:** `foundation_workspace_screen.dart:187-188` + `unified_period_ledger_card.dart:134-139` meneruskan `valueOrNull` (`null` saat error) sehingga menampilkan `CircularProgressIndicator` tanpa henti.
  2. **Label Tombol Retry Menakutkan (`"Reset"`):** `foundation_workspace_screen.dart:181` dan `debt_directory_tab_view.dart:39` memberi label `l10n.reset` (*"Reset"*) pada tombol muat ulang saat error — di aplikasi keuangan, pengguna mengira tombol tersebut menghapus data.
  3. **Keyboard OS + `CustomNumpad` Muncul Bersamaan:** `debt_settlement_sheet.dart:398`, `wallet_form_sheet.dart:277`, `wallet_transfer_sheet.dart:287` tidak menyembunyikan numpad saat `MediaQuery.viewInsetsOf(context).bottom > 0`.
  4. **`OnboardingBalanceSheet` Bisa Ditutup Paksa:** `onboarding_balance_sheet.dart:18-26` hanya mengatur `isDismissible: false`, tanpa `enableDrag: false` maupun `PopScope(canPop: false)`.
  5. **State Kosong/Error/Loading Lainnya:** `settings_tab_view.dart:171-173` menampilkan ruang kosong saat error keamanan dan spinner `_isBusy` hanya muncul di baris OTA; `reports_tab_view.dart:25,41` tidak meng-`await ref.refresh(...)` dan tanpa tombol retry; `contact_detail_screen.dart:154` tanpa `RefreshIndicator` & retry; `LendingCapSheet._saveLimit` (`contact_and_cap_sheets.dart:292`) tanpa guard anti *double-tap*; `debt_directory_tab_view.dart:129` menampilkan *"Buku Hutang Masih Kosong"* saat hasil filter kosong meski kontak ada; `monthly_ledger_view.dart:112` tetap memutar chevron bulan kosong; `pin_lock_and_setup_views.dart:55,119` selalu menampilkan tombol biometrik dan gagal tanpa pesan.
  6. **Inkonsistensi Form & Modal:** Pemilihan kontak di `TransactionContextSelectors` memakai `Wrap` `ChoiceChip` (sulit diskalakan) sementara `SplitExpenseSection` memakai `DropdownButton` + `+ Kontak`; tidak ada tombol hapus (`×`) untuk `dueDate` yang sudah dipilih; handle drag & tombol tutup (`×`) antar modal sheet tidak seragam.
* **Solusi:** Tangani `AsyncError` secara eksplisit di `FlatPeriodLedgerBody`, tambahkan kunci ARB `"Coba Lagi"` / `"Retry"`, sembunyikan `CustomNumpad` saat keyboard terbuka di seluruh sheet, kunci drag/back pada onboarding, panggil `canCheckBiometrics()` di `PinLockOverlay`, seragamkan pemilih kontak serta anatomi modal bottom sheet, dan tambahkan tombol reset `dueDate`.

---

### [M-04] Traversing Fokus, *Focus Stealing* Otomatis, & Dukungan Keyboard Fisik
* **Kategori:** Aksesibilitas & UX (WCAG 2.1.1, 2.4.3)
* **Lokasi:**
  * `lib/core/presentation/foundation_workspace_screen.dart:115-127` (FAB belum berada dalam `FocusTraversalGroup` terurut)
  * `lib/features/transactions/presentation/widgets/transaction_form_sheet.dart:447-456` (memilih kategori langsung memanggil `_focusNoteField()` yang memaksa keyboard OS muncul & mencuri fokus pembaca layar)
  * `lib/features/transactions/presentation/widgets/transaction_note_field.dart:167-209` (rekomendasi catatan tanpa navigasi panah keyboard / pengumuman jumlah saran)
  * `lib/features/settings/presentation/widgets/pin_keypad_widgets.dart:41-144` (tidak mendukung input angka `0–9`/`Backspace` dari keyboard fisik)
* **Solusi:** Gunakan `FocusTraversalGroup(policy: OrderedTraversalPolicy())`; lewati auto-fokus `_focusNoteField()` bila `MediaQuery.accessibleNavigationOf(context)` aktif; tambahkan `KeyboardListener`/`Shortcuts` pada layar PIN; tambahkan `liveRegion` untuk jumlah rekomendasi catatan.

---

### [M-05] Kontras Border Kontrol Input Rendah (`1.10–1.29:1`) & Indikator Kalender Hanya Warna
* **Kategori:** Aksesibilitas (WCAG 1.4.11 & 1.4.1)
* **Lokasi:**
  * `lib/core/theme/app_colors.dart:13, 32` & `app_theme.dart:146-162`
  * `lib/features/transactions/presentation/widgets/calendar_ledger_view.dart:235-244` (titik biru 5x5 untuk hari bermutasi tanpa legenda/teks/semantik)
* **Solusi:** Tambahkan token border kontrol interaktif (`lightInputBorder: #8C8F96` = **3.28:1**, `darkInputBorder: #6B7280` = **3.88:1**) khusus untuk `InputDecorationTheme.enabledBorder`, chip tak terpilih, dan titik PIN kosong; tambahkan label semantik dan legenda kecil untuk indikator mutasi kalender.

---

### [M-06] Hilangnya Konfirmasi *Overdraft* saat Membatalkan `AUTO_NETTING` Berbasis Dompet
* **Kategori:** Logika Akuntansi & UX
* **Lokasi:** `lib/features/debts/presentation/contact_detail_screen.dart:65-79`
* **Temuan:** Dialog konfirmasi *overdraft* hanya memeriksa `settlementMethod == 'CASH' && paymentTrxType == 'RECEIVABLE_SETTLE'`. Padahal `AUTO_NETTING` berbasis dompet (`_nonCashOnly = false`) juga menarik saldo dari dompet saat dibatalkan di `cancelPaymentInTxn`, sehingga dapat membuat saldo minus tanpa konfirmasi.
* **Solusi:** Sertakan kondisi `(payment.settlementMethod == 'CASH' || (payment.settlementMethod == 'AUTO_NETTING' && payment.walletId != null))` pada pemeriksaan *overdraft*.

---

### [M-07] Kebocoran Orkestrasi Invalidation di Layer UI & Pengecualian Async Tak Tertangani
* **Kategori:** Arsitektur & Reliabilitas
* **Lokasi:**
  * `lib/features/wallets/providers/wallet_provider.dart:77-138`, `category_provider.dart:29-48` (vs refresh manual di `wallet_form_sheet.dart`, `wallet_transfer_sheet.dart`, `onboarding_balance_sheet.dart`, `category_management_sheet.dart`)
  * Callback async tanpa `try/catch`: `settings_tab_view.dart:125-130, 196-208, 243-254`, `category_management_sheet.dart:90-92`
* **Temuan:** Berbeda dengan `TransactionsNotifier` dan `DebtsDirectoryNotifier`, sinkronisasi lintas provider untuk dompet & kategori justru ditaruh di widget UI. Selain itu, beberapa aksi async di Pengaturan dan Kategori tidak membungkus `try/catch` sehingga error ditelan diam-diam oleh `PlatformDispatcher.instance.onError`.
* **Solusi:** Pindahkan sinkronisasi lintas provider ke dalam `WalletsNotifier` & `CategoriesNotifier`, serta bungkus seluruh callback mutasi UI dengan `_runWithFeedback` / `try/catch` + `SnackBar`.

---

### [M-08] Bottleneck Query SQLite, Kekurangan Index, & Rendering Daftar Transaksi Non-Lazy
* **Kategori:** Performa & Skalabilitas
* **Lokasi:**
  * `lib/features/transactions/data/transaction_query_repository.dart:34-44, 233-296` (4 *correlated subquery* per baris; 3 *full-table scan* di `getNoteSuggestions`)
  * `lib/features/reports/data/report_repository.dart:32-86` (menarik semua baris 6 bulan mentah lalu loop `6 * N` di Dart)
  * `lib/features/transactions/providers/transaction_provider.dart:149-192` (mengulang query `yearlySummaries` & `contacts` pada setiap geser bulan/filter dompet)
  * `lib/features/debts/data/debt_repository.dart:64-74` (muat seluruh `debt_payments` tanpa `LIMIT`)
  * `lib/features/transactions/presentation/widgets/unified_period_ledger_card.dart:167-179` (seluruh `dailyGroups` dirender sekaligus dalam `Column` di dalam `SliverToBoxAdapter`, bukan `SliverList.builder`)
  * `lib/core/presentation/foundation_workspace_screen.dart:106-114` (`IndexedStack` me-mount seluruh 4 tab dan menembakkan semua query SQLite sekaligus pada frame pertama)
* **Solusi:** Tambahkan index v3 (`transactions(category_id)` dan `transactions(trx_type, trx_date)`); gabungkan subquery `debt_payments` menjadi `LEFT JOIN` teragregasi; lakukan agregasi 6 bulan via `GROUP BY` SQL; pisahkan provider `contacts` & `yearlySummaries`; migrasi daftar harian ke `SliverList.separated`/`builder` untuk rendering lazy; pertimbangkan lazy-mount tab Laporan/Pengaturan.

---

### [M-09] Check-Then-Write Non-Atomik di CRUD Repository & Pelanggaran Batas 400 Baris (`AGENTS.md`)
* **Kategori:** Arsitektur & *Clean Code*
* **Lokasi:**
  * Non-atomik: `wallet_repository.dart:126-143, 169-189` (plus `updateWallet` tidak mengecek `is_archived = 0` atau `updatedRows == 0`), `debt_repository.dart:121-140, 153-178`, `category_repository.dart:46-63`.
  * File melebihi *hard limit* 400 baris (`AGENTS.md` §1):
    * `lib/features/transactions/presentation/widgets/transaction_form_sheet.dart` (**465 baris**)
    * `lib/core/database/database_helper.dart` (**411 baris** — mencampur skema, migrasi, default, dan 150 baris `seedDemoData`)
    * `lib/features/debts/presentation/widgets/debt_settlement_sheet.dart` (**409 baris**)
* **Solusi:** Bungkus check-then-write dalam `db.transaction` dan tambahkan guard `is_archived = 0` di `updateWallet`; ekstrak `DemoDataSeeder` dari `database_helper.dart`, serta pecah sub-komponen form pada `transaction_form_sheet.dart` dan `debt_settlement_sheet.dart`.

---

### [M-10] KDF PIN Kustom Lemah (4.096 Iterasi SHA-256), Lockout Jam Perangkat Mutable, & Fallback SQLite
* **Kategori:** Keamanan & Kriptografi
* **Lokasi:**
  * `lib/core/utils/pin_hash_helper.dart:11, 43-50, 102-170`
  * `lib/features/settings/data/app_security_service.dart:124-149, 174-185, 205-224`
* **Temuan:** Ruang kombinasi PIN 6 digit hanya 1.000.000 kemungkinan; 4.096 iterasi SHA-256 kustom dapat dibongkar <1 detik dengan GPU bila hash bocor (terutama saat jatuh ke fallback SQLite tak terenkripsi). Selain itu, `pin_lockout_until` memakai `DateTime.now()` yang mudah dilewati dengan memajukan jam perangkat, dan jalur biometrik tidak mengecek lockout maupun mereset `pin_failed_attempts`.
* **Solusi:** Ganti KDF ke **PBKDF2-HMAC-SHA256** (>=100.000–310.000 iterasi via `compute()` isolate) atau Argon2id dengan format versi `v2:...`; batasi fallback SQLite hanya untuk environment test; simpan counter/lockout di `FlutterSecureStorage` dengan tambahan delta `Stopwatch` monotonik; sinkronkan reset attempt pada sukses biometrik.

---

### [M-11] Celah Keamanan & UX pada OTA Update Service
* **Kategori:** Keamanan Jaringan & UX
* **Lokasi:** `lib/features/settings/data/ota_update_service.dart:36-45, 87-105` & `settings_tab_view.dart:124-130`
* **Temuan:**
  1. `openReleaseUrl()` dipanggil di luar `_runWithFeedback` dan mengabaikan nilai balik `bool` dari `launchUrl(...)`.
  2. `isTrustedReleaseUrl()` mengizinkan seluruh host `github.com` dan `*.github.com` tanpa memverifikasi prefix path repo `/${githubRepoOwner}/${githubRepoName}/releases/`.
  3. Status HTTP 403/429 (batas rate GitHub 60 req/jam) atau 404 semuanya ditampilkan sebagai error *"Pastikan perangkat terhubung ke internet"*.
* **Solusi:** Bungkus `openReleaseUrl` dengan error handling, periksa return value `launchUrl`, perketat allowlist URL ke path repositori resmi, serta bedakan pesan error rate-limit (403/429) vs tidak ada rilis (404).

---

### [M-12] Kelemahan Timezone DST, Izin Notifikasi Diabaikan, PII di Lock-Screen, & Re-Sync Bahasa
* **Kategori:** Notifikasi & Privasi
* **Lokasi:**
  * `lib/features/settings/data/notification_reminder_service.dart:23-79, 170-242`
  * `lib/features/settings/providers/settings_provider.dart:53-77, 92-97`
* **Temuan:**
  1. `_configureLocalTimezone()` hanya mencocokkan offset jam saat ini terhadap daftar IANA (bermasalah untuk zona waktu dengan DST di luar Indonesia) dan di-cache selamanya.
  2. Hasil `requestNotificationsPermission()` dan kegagalan `_scheduleAt()` diabaikan, sehingga `scheduledCount++` tetap melaporkan *"N pengingat dijadwalkan"* meski izin notifikasi ditolak Android 13+.
  3. Isi notifikasi menampilkan nama kontak dan nominal hutang pada *lock screen* secara publik bahkan saat Kunci PIN aktif.
  4. Mengubah bahasa (`saveLocale`) dan *cold-start* aplikasi tidak menyinkronkan ulang teks notifikasi terjadwal.
* **Solusi:** Gunakan `flutter_timezone` untuk IANA timezone asli; hitung hanya penjadwalan yang benar-benar sukses & beri peringatan bila izin ditolak; gunakan `NotificationVisibility.private` (atau redaksi konten saat App Lock aktif); panggil `syncIfEnabled()` saat ganti bahasa dan asinkron pasca startup.

---

### [M-13] Celah Hardening Android 12+ & Izin Workflow GitHub Actions Terlalu Luas
* **Kategori:** Konfigurasi Platform & DevSecOps
* **Lokasi:**
  * `android/app/src/main/AndroidManifest.xml:13-51`
  * `android/app/build.gradle.kts:53-61`
  * `.github/workflows/ci_and_release.yml:11-12`
* **Temuan:**
  1. Pada Android 12+ (API 31+), `allowBackup="false"` tidak mencegah transfer *Device-to-Device (D2D)* tanpa `android:dataExtractionRules`.
  2. `android:usesCleartextTraffic="false"` belum dideklarasikan eksplisit.
  3. `ScheduledNotificationBootReceiver` belum mendaftarkan `QUICKBOOT_POWERON`, dan `proguard-rules.pro` belum dibuat untuk R8 release shrinking.
  4. `ci_and_release.yml:11-12` menetapkan `permissions: contents: write` di tingkat root workflow (berlaku pula untuk semua PR/push biasa).
* **Solusi:** Tambahkan `res/xml/data_extraction_rules.xml` (mengecualikan `<database>` & `<sharedpref>` pada cloud & D2D), tambahkan `usesCleartextTraffic="false"`, tambahkan intent `QUICKBOOT_POWERON` + `proguard-rules.pro`, dan turunkan root permission CI ke `contents: read` dengan `contents: write` khusus pada job `release`.

---

### [M-14] Edge-Case Sanitasi Formula CSV, Allowlist Kolom JSON Restore, & Catatan Default Hardcoded ID
* **Kategori:** Keamanan Data & Lokalisasi
* **Lokasi:**
  * `lib/features/settings/data/backup_restore_service.dart:117-131, 148-198`
  * `lib/features/transactions/data/transaction_rollback_helper.dart:266-277`
  * `lib/features/debts/data/debt_repository.dart:254-258`, `debt_settlement_helper.dart:123`
  * `lib/features/wallets/data/wallet_repository.dart:259`
  * `lib/features/debts/presentation/contact_detail_screen.dart:369` & `overdraft_confirm_dialog.dart:121`
* **Temuan:**
  1. `_sanitizeCsvCell` tidak menangani spasi/newline di awal sebelum karakter formula (`" =CMD..."`), belum menyaring `trx_date`, serta header/fallback CSV hardcoded bahasa Indonesia.
  2. `restoreFromJsonString` melewatkan item non-Map secara diam-diam dan belum memakai allowlist kolom per tabel.
  3. Catatan default transaksi/pelunasan/transfer dan beberapa label (`'Auto-Netting'`, nama dompet di `OverdraftConfirmDialog`) tidak mengikuti bahasa Inggris.
* **Solusi:** Perkuat `_sanitizeCsvCell` dengan memeriksa `trimLeft()` & baris baru; tambahkan allowlist kolom & fail-fast pada JSON restore; lokalisasi header CSV, catatan default, dan label dompet di `OverdraftConfirmDialog`.

---

### [M-15] Dependensi Produksi Tak Terpakai & Penempatan `sqflite_common_ffi`
* **Kategori:** Kebersihan Proyek & Ukuran Binary
* **Lokasi:** `pubspec.yaml:38, 43, 44, 52, 59` & `lib/core/database/database_helper.dart:3, 31-34`
* **Temuan (terverifikasi pada seluruh impor `lib/` dan `test/`):**
  * `screenshot: ^3.0.0`: **0 impor** (struk memakai `RepaintBoundary` bawaan Flutter).
  * `collection: ^1.19.1`: **0 impor**.
  * `cupertino_icons: ^1.0.8`: **0 impor** (menambah ~250 KB aset font tak terpakai).
  * `sqflite_common_ffi: ^2.4.0+3`: berada di `dependencies` produksi, padahal target resmi adalah Android & iOS.
  * `intl: any`: tidak mengunci rentang versi.
* **Solusi:** Hapus `screenshot`, `collection`, dan `cupertino_icons`; pindahkan `sqflite_common_ffi` ke `dev_dependencies` (jika desktop tidak menjadi target produksi) dan ganti impor `database_helper.dart` ke `package:sqflite/sqflite.dart`; kunci rentang versi `intl`.

---

### [M-16] Celah Besar pada Cakupan Pengujian Otomatis
* **Kategori:** Kualitas & QA
* **Lokasi:** `test/` (16 file uji)
* **Temuan:**
  * **0 tes** untuk `SettingsNotifier` (`resetAllFinancialData`, `restoreFromBackupFile`, `unlockWithPin`, `unlockWithBiometrics`, `setAndSyncReminders`).
  * **0 tes widget** untuk `PinLockOverlay`, `PinVerifySheet`, dan `_AppSecurityGate` (termasuk penguncian ulang saat `AppLifecycleState.paused`).
  * Pengujian `AppSecurityService` tidak menginjeksi mock `FlutterSecureStorage`/`LocalAuthentication`, sehingga 100% hanya menguji jalur fallback SQLite; tes di `audit_stage2_security_backup_test.dart:63` berjudul *"upgrade legacy"* tetapi tidak pernah menguji PIN plaintext lama.
  * **0 tes** untuk `OtaUpdateService.checkLatestRelease()` (`HttpClient` dibuat inline tanpa DI).
  * **0 tes aksesibilitas** (`meetsGuideline(androidTapTargetGuideline / iOSTapTargetGuideline / labeledTapTargetGuideline / textContrastGuideline)`).
* **Solusi:** Tambahkan injeksi dependensi untuk `HttpClient` di `OtaUpdateService`; tambahkan suite tes untuk keamanan/restore/reset dengan mock Keystore & Biometrik; tambahkan `test/accessibility_guidelines_test.dart` untuk Light/Dark Mode & `TextScaler.linear(2.0)`.

---

## 6. Temuan Tingkat RENDAH (Low)

> Penyempurnaan detail, kebersihan kode (*housekeeping*), dan sinkronisasi dokumen.

### [L-01] Semantik Dekoratif, Heading, Tooltip Kontekstual, & `InkWell` Redundan
* **Lokasi:**
  * `lib/core/presentation/foundation_workspace_screen.dart:86-91, 117-127` (logo AppBar tanpa `excludeFromSemantics: true`; FAB tanpa `tooltip`)
  * `lib/core/widgets/tactile_card.dart:41-48` (memasang `InkWell` bahkan ketika `onTap == null`)
  * `lib/features/debts/presentation/contact_detail_screen.dart:330` (tombol batal cicilan memakai tooltip generik `l10n.delete`)
  * Judul seksi di `reports_tab_view.dart`, `settings_tab_view.dart`, `contact_detail_screen.dart`, `daily_transaction_group_card.dart` belum menggunakan `Semantics(header: true)`.
* **Solusi:** Tambahkan `excludeFromSemantics: true` pada ikon dekoratif, bungkus judul seksi dengan `Semantics(header: true)`, pasang `InkWell` di `TactileCard` hanya bila `onTap != null`, dan gunakan tooltip kontekstual.

---

### [L-02] Inkonsistensi Istilah EN, 25 Kunci ARB *Legacy*, & Warna Hex Hardcoded
* **Lokasi:**
  * `lib/l10n/app_en.arb:161` (`"+ Quick Record"` vs `"+ Quick Add"` di baris 55, 57, 140)
  * 25 kunci ARB tak terpakai di `app_id.arb` & `app_en.arb` (`phaseBadge`, `tabDebtPlaceholderTitle/Subtitle`, `tabSummaryPlaceholderTitle/Subtitle`, `switchThemeTooltip`, `switchLanguageTooltip`, `rescheduleRemindersBtn`, `backupExportedMsg`, dll.)
  * `lib/main.dart:32-41` (10 warna hex hardcoded alih-alih `AppColors.*`) & `lib/core/utils/category_icon_mapper.dart:51` (`Color(0xFF0F5247)` hardcoded).
* **Solusi:** Seragamkan label bahasa Inggris, bersihkan kunci ARB usang lalu jalankan ulang `flutter gen-l10n`, dan ganti konstanta warna hex mentah dengan token `AppColors`.

---

### [L-03] Kebersihan Kode Kecil, Edge-Case Kalkulator, & Diagnosa Error Rilis
* **Lokasi:**
  * `lib/features/transactions/data/transaction_rollback_helper.dart:37`: Parameter `bool allowTemporaryNegative = false` tidak pernah digunakan.
  * `lib/features/transactions/presentation/widgets/calendar_ledger_view.dart:150`: *Dead code* `if (lastDay.day > 0) const SizedBox.shrink()`.
  * `lib/features/transactions/presentation/widgets/daily_transaction_group_card.dart:118-171`: Header tanggal kurang `SizedBox(width: 8)` pemisah kiri-kanan.
  * `lib/features/transactions/data/transaction_repository.dart:14-21`: `getContacts()` membaca `trust_badge` tersimpan tanpa rekalkulasi keterlambatan terbaru.
  * `lib/core/utils/calculator_engine.dart:332-336`: Pengecekan `total < -0.5` sebelum `.round()` membuat hasil negatif kecil seperti `0.1 - 0.5 = -0.4` dibulatkan ke `0` alih-alih `CalculatorError.negativeResult`.
  * `lib/features/settings/data/ota_update_service.dart:44`: Pembacaan respons HTTP tanpa batas ukuran maksimum (*unbounded read*).
  * `lib/main.dart:13-21`: Pada mode rilis, error global ditelan total tanpa pencatatan lokal (*ring-buffer* diagnostik offline).
* **Solusi:** Hapus parameter & dead code yang tidak terpakai; ubah cek negatif kalkulator menjadi `total < 0`; batasi ukuran body respons OTA (mis. <= 1 MB); tambahkan *in-memory/local ring-buffer* log error terbatas (tanpa PII) agar kendala produksi tetap dapat didiagnosis.

---

### [L-04] Ketidaksinkronan Dokumentasi & Versi DB pada File Uji
* **Lokasi:**
  * `docs/user_manual.typ:497` (preview masih menulis `v1.1.1` sementara header menyebut `v1.2.0`)
  * `docs/prd_aplikasi_pencatat_keuangan_dan_hutang.md:89-101` (masih mencantumkan 3 Tab Utama, bukan 4 Tab)
  * `docs/spesifikasi_teknis_dan_arsitektur.md:15-23` (masih menyebut `google_fonts`, `screenshot`, `collection`)
  * `test/audit_stage2_security_backup_test.dart:39`, `audit_stage3_logic_reports_ota_test.dart:44`, `phase5_reports_settings_test.dart:38`, `phase6_e2e_qa_test.dart:36` (hardcode `version: 1` alih-alih `AppConstants.dbVersion`)
* **Solusi:** Sinkronkan seluruh dokumen dengan status v1.2.0 sesuai prosedur `.agents/skills/release-and-docs-sync/SKILL.md` dan gunakan `AppConstants.dbVersion` di seluruh file tes.

---

## 7. Peta Jalan Rekomendasi Perbaikan (Prioritas Bertahap)

| Tahap | Fokus Utama | Kode Temuan |
| :--- | :--- | :--- |
| **Tahap 1 — Hotfix Kritis** | Tutup bypass PIN (*fail-closed* + `MaterialApp.builder`), perbaiki keystore CI/CD, lindungi saldo dompet terarsip & Auto-Netting non-tunai, jaga kunci PIN saat backup/restore, tambah 3 dialog konfirmasi destruktif, perbaiki kontras tombol Dark Mode (`1.67:1`/`2.69:1`) & overflow `DebtSettlementSheet`. | `C-01` s/d `C-08` |
| **Tahap 2 — Aksesibilitas, UX & Lokalisasi** | Lengkapi `Semantics`/`tooltip`/`liveRegion` & deskripsi `fl_chart`, perluas target sentuh >=48dp, perbaiki warna kategori adaptif Dark Mode, perbaiki `TableCalendar`, bereskan seluruh kebocoran `rb`/`jt` & copy keliru, perbaiki UX hapus kontak/baris mutasi/scroll PIN, serta tangani error `FlatPeriodLedgerBody` & label tombol Retry. | `C-09`, `H-01` s/d `H-07`, `M-01` s/d `M-05` |
| **Tahap 3 — Akuntansi, Privasi & Platform** | Perbaiki edit dompet minus + `CustomNumpad`, rekalkulasi `late_count`, memoize `DatabaseHelper` & hapus nested `db.transaction`, jaga urutan FIFO saat edit, batalkan notifikasi saat reset data, tambah `FLAG_SECURE`/tirai privasi, bersihkan temp file, perketat validasi `.db`, tambah `NSFaceIDUsageDescription` iOS, sinkronkan versi `1.2.0+10` + semver, serta hardening Android 12+/OTA/KDF PIN. | `H-08` s/d `H-17`, `M-06` s/d `M-14` |
| **Tahap 4 — Performa, Pengujian & Housekeeping** | Optimasi query SQLite + index v3 + `SliverList.builder`, rapikan dependensi & batas 400 baris file, tambah suite tes keamanan/OTA/a11y (`meetsGuideline`), bersihkan 25 kunci ARB usang, dan sinkronkan dokumentasi `docs/`. | `M-08`, `M-09`, `M-15`, `M-16`, `L-01` s/d `L-04` |
