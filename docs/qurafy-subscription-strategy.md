# Strategi Subscription Qurafy: Free dan Pro

**Status:** Kebijakan produk kanonis Free/Pro dan analisis bisnis; bukan bukti billing/entitlement sudah diimplementasikan  
**Sumber rujukan:** Dokumen ini adalah sumber tier produk. Kontrak API dan panduan fitur teknis harus diselaraskan dengannya.  
**Tujuan:** Menetapkan paket Free/Pro, menilai kelayakan subscription, dan memetakan validasi sebelum rilis berbayar.

---

## Ringkasan eksekutif

Qurafy punya dasar positioning yang lebih kuat daripada Quran reader generik: membantu orang **menyelesaikan khatam dengan target, jadwal harian, pencatatan bacaan, dan penyesuaian rencana**. Model freemium berlangganan masuk akal secara produk karena kebiasaan membaca berlangsung berulang, tetapi kelayakan finansialnya belum dapat dipastikan tanpa data retensi, willingness-to-pay, biaya layanan, dan konversi.

Rekomendasi inti: **Free harus tetap memberi pengalaman khatam yang utuh dari mulai sampai selesai**. Pro sebaiknya meningkatkan fleksibilitas saat hidup mengganggu jadwal dan memberi wawasan/pengingat yang lebih personal. Jangan meminta bayaran untuk akses Quran, rencana pertama, bacaan harian inti, penyelesaian jadwal, atau riwayat dasar—semua itu membentuk kepercayaan dan janji utama Qurafy.

Aturan tier sudah didokumentasikan untuk beberapa pengingat dan share arsip, tetapi policy terbaru di sini juga mengubah limit Mode Jeda, analytics, archive export, dan custom jam kirim. Billing dan entitlement belum tampak sebagai sistem lengkap di aplikasi; panduan arsip menyebut resolver Pro backend belum tersedia dan akses Pro fail-closed. Jadi policy ini **belum berarti subscription siap dijual**.

## 1. Posisi produk dan asumsi analisis

PRD MVP mendefinisikan Qurafy sebagai aplikasi untuk merencanakan bacaan, bukan sekadar menampilkan Quran. Pertanyaan produk intinya adalah: “Hari ini saya harus membaca sampai mana agar target khatam saya tercapai?” Itu berarti nilai komersial paling defensible adalah membantu pengguna mempertahankan dan menyesuaikan perjalanan khatam, bukan menahan konten kitab suci.

Analisis ini membedakan tiga status:

- **Sudah ada di aplikasi:** ditemukan pada kode Flutter yang dibaca.
- **Sudah dispesifikasikan:** disebut dalam dokumen atau kontrak, tetapi layanan entitlement/pembelian mungkin belum siap.
- **Rekomendasi:** peluang produk yang perlu diuji; bukan klaim fitur sudah tersedia.

Tidak ada data dalam repo tentang harga, conversion, retensi cohort, churn, biaya infra, ukuran pasar, atau hasil riset willingness-to-pay. Karena itu dokumen ini tidak menetapkan harga, masa trial, proyeksi pendapatan, atau klaim pasar.

## 2. Usulan paket

| Area | Free | Qurafy Pro | Status dasar |
| --- | --- | --- | --- |
| Quran reader dan bacaan | Akses Quran, reader, terjemahan/transliterasi yang tersedia, serta pembacaan ayat/schedule tetap terbuka | Seluruh akses Free | Reader adalah fungsi inti; jangan paywall ayat atau penyelesaian bacaan. Ketersediaan konten mengikuti lisensi dan API. |
| Khatam Plan aktif | Progress active plan, satu rencana aktif, jadwal, membaca, merekam sesi, menyelesaikan jadwal, dan melihat langkah berikutnya | Seluruh kemampuan Free | Core MVP menurut `docs/prd-mvp.md`. Active-plan progress harus cukup informatif tanpa Analytics historis. |
| Smart Recovery | Gratis tanpa kuota untuk semua paket | Tidak ada gating tier | Keputusan produk terbaru: Smart Recovery bebas untuk semua (`api-contract.md` §3.6). Counter hanya telemetri; perubahan target biasa (`target_change`) tetap terpisah. |
| Mode Jeda | Maksimal 5 hari per jeda, 2 kali per plan, total pergeseran 10 hari | Tanpa kuota produk untuk durasi/jumlah/total pergeseran | Policy Free sesuai `docs/api-contract.md` §3.13 & `docs/mode-jeda.md`; kuota Pro sebelumnya 30 hari/6 kali/90 hari sedang diganti dalam kontrak teknis. Unlimited bukan tanpa validasi keamanan. |
| Analytics retrospektif | Tidak ada tab statistik historis penuh; ringkasan active plan tetap tersedia | Weekly, monthly, yearly | Policy Pro sudah ditetapkan. Weekly/monthly/all-time API/UI ada tanpa gating; yearly view dan enforcement tier server masih perlu implementasi. All-time bukan pengganti laporan yearly. |
| Archive khatam | Melihat arsip dasar dan ringkasan tiap plan selesai | Export CSV seluruh riwayat dan share summary | UI export/share sudah ada. Policy kanonis menetapkan keduanya Pro; API dan panduan teknis sedang diselaraskan dari aturan export gratis sebelumnya. Arsip tetap dapat dilihat Free. |
| Pengingat bacaan | Daily reminder pada jam default; pengguna tetap dapat mengatur quiet hours | Reminder `weekend`/`behind`, custom jam kirim, dan quiet hours | Weekend/behind sudah dispesifikasikan Pro. Custom `sendHour` tersedia di API lama; kontrak target kini membatasinya untuk Pro dan menambahkan marker jam custom pada response. |
| Mode audio | Playback murottal dasar saat menggunakan reader | Pemutaran di background | Playback/qari tersedia; dukungan background/lock-screen belum terkonfirmasi end-to-end. Jangan menjanjikannya sebelum uji platform selesai. |
| Weekly recap | Tidak termasuk recap historis otomatis; active plan tetap menunjukkan status berjalan | Banner setiap Senin pagi tentang bacaan minggu sebelumnya | Belum ditemukan sebagai fitur. Perlu agregasi, timezone, opt-out, dan perlindungan data pribadi. |
| Group khatam | Dapat bergabung sebagai anggota (rekomendasi) | Host membuat/mengelola group sampai 50 anggota | Belum ditemukan. Rekomendasi: host Pro dan anggota Free boleh bergabung agar undangan tidak terhambat paywall. |
| Share card reader | Gaya ayat: kertas, zamrud, malam, duaNada, sunyi, bingkai. Tilawah: ringkas, sorot, tengah, lajur | 9 gaya ayat lain (termasuk relief, naskah, cahaya) dan 8 susunan tilawah | Builder ada di `lib/features/share_card`. Peta gratis/Pro: `ShareCardProCatalog` + §2.1. Gradasi, latar foto, dan font gratis untuk semua tier. UI penanda sudah ada; enforcement masih flag lokal (`userIsPro = false`), belum dari `/me/entitlements`. |
| Badge dan feature request | Profile tanpa badge Pro; kanal feedback biasa | Badge Pro dan permintaan fitur diprioritaskan untuk review/triage | Keduanya belum ditemukan sebagai fitur. Prioritas review bukan janji implementasi atau SLA. |

**Batas Free yang disarankan:** batasi insight retrospektif dan kemudahan/keluwesan premium, bukan kemampuan membaca atau menyelesaikan rencana aktif. Jangan mengunci ayat, sesi bacaan, progress active plan, atau akses ke arsip dasar. Seluruh perubahan tier harus ditegakkan server-side dan dijelaskan sebelum pengguna menemui batas.

### 2.1 Peta share card Free vs Pro

Free harus tetap menghasilkan kartu yang layak dibagikan: resolusi, watermark, dan tombol ekspor sama untuk semua tier. Pro hanya menambah variasi visual.

| Dimensi | Gratis | Pro |
| --- | --- | --- |
| Gaya kartu ayat | kertas, zamrud, malam, duaNada, sunyi, bingkai | mushaf, mihrab, geometri, potret, kaca, lajur, relief, naskah, cahaya |
| Susunan kartu tilawah | ringkas, sorot, tengah, lajur | pita, lapis, malam, ornamen, meterai, hilal, sinar, sahifah |
| Gradasi latar | semua gradasi (palet Qurafy + 10 warna lain) | — |
| Latar foto | semua latar | — |
| Font ayat | Uthmani, IndoPak, Amiri, Scheherazade | — |

Gaya Pro tetap bisa dipratinjau user Free dan diberi badge `PRO`; menekan tombol bagikan pada gaya terkunci membuka paywall. Urutan kartu: gaya gratis tampil lebih dulu, lalu gaya Pro — urutan ini sama untuk semua tier. Rasio, sudut, warna huruf, elemen kartu, dan fitur transparan tetap gratis.

## 3. Apa yang dapat mendorong upgrade

Nilai Pro yang paling masuk akal bagi pengguna Qurafy adalah manfaat yang kembali terasa selama rencana berjalan:

1. **Lebih tahan terhadap jadwal yang berubah.** Jeda dan Smart Recovery tanpa kuota paket membantu pengguna menghadapi sakit, perjalanan, atau periode sibuk tanpa membuat mereka kehilangan riwayat. Free tetap mendapat recovery dan jeda dasar dengan batas yang jelas.
2. **Pengingat yang lebih tepat guna.** Pengingat akhir pekan, saat tertinggal, dan custom jam kirim memberi dukungan sesuai rutinitas tanpa sekadar menambah jumlah notifikasi.
3. **Pemahaman perjalanan yang lebih kaya.** Analytics historis weekly/monthly/yearly dan insight yang actionable membantu pengguna mengenali pola bacaan, selama data serta interpretasinya akurat.
4. **Berbagi dan kebersamaan.** Export/share arsip, style share card, dan group khatam memberi cara merayakan progres. Share saja mungkin terlalu jarang untuk menopang langganan; manfaat sosial dan insight yang rutin berpotensi memperkuat nilai berulang.

Karena itu Pro sebaiknya dijual sebagai **paket dukungan konsistensi dan fleksibilitas**, bukan koleksi paywall. Fitur share lebih cocok sebagai bonus di dalam paket dengan nilai rutin.

## 4. Apakah model bisnis subscription bagus untuk Qurafy?

**Penilaian sementara: cocok secara strategi produk, belum terbukti secara ekonomi.**

**Alasan mendukung:**

- Perjalanan khatam dan pengingat memiliki penggunaan berulang, sehingga manfaat dapat hadir dari bulan ke bulan.
- Core value Qurafy adalah proses dan kebiasaan, bukan transaksi satu kali.
- Reminder Pro dan Mode Jeda Pro berhubungan langsung dengan hambatan yang muncul sepanjang perjalanan.
- Paket gratis yang bermanfaat dapat menjadi jalur akuisisi organik; hasil khatam juga berpotensi dibagikan.

**Risiko dan kelemahan:**

- Banyak pengguna mungkin hanya membuat satu rencana jangka pendek, sehingga retensi berbayar dapat rendah setelah target selesai.
- Pengguna dapat memandang pengingat, statistik, atau penyesuaian jadwal sebagai kebutuhan dasar, bukan alasan berlangganan.
- Mengunci fungsi inti atau memberi tekanan lewat rasa bersalah dapat merusak kepercayaan, terutama untuk produk ibadah.
- Kualitas rekomendasi Pro bergantung pada data dan pengiriman notifikasi yang akurat; notifikasi berlebih dapat menyebabkan opt-out.
- Siklus penggunaan mungkin musiman (misalnya menjelang Ramadhan); model bulanan saja berisiko churn tinggi. Paket tahunan atau jeda langganan patut diteliti, bukan diasumsikan.
- Biaya layanan, dukungan, pembayaran app store, pajak, refund, dan pengelolaan entitlement belum dihitung.

**Kesimpulan bisnis:** layak diuji dengan eksperimen terbatas setelah entitlement/pembelian siap, tetapi jangan menganggap freemium otomatis menghasilkan pendapatan. Bukti yang menentukan adalah retensi dan konversi incremental tanpa penurunan keberhasilan menyelesaikan khatam di Free.

## 5. Prioritas produk yang disarankan

### Prioritas A — rapikan proposisi Free/Pro dan entitlement

- Pertahankan progress active plan, pembacaan Quran, serta Smart Recovery/jeda dasar Free; tegakkan batas Free/Pro di server.
- Terapkan entitlement untuk Analytics historis, archive export/share, reminder weekend/behind, custom jam kirim, unlimited pause/recovery, dan fitur Pro lainnya.
- Policy kanonis ditetapkan di dokumen ini dan panduan/API terkait sedang diselaraskan. Backend, UI, serta lifecycle pembelian masih perlu implementasi dan verifikasi sebelum paywall dirilis.
- Jangan tampilkan upgrade prompt sebelum manfaatnya jelas atau pada momen relevan, misalnya memilih pengingat Pro atau mencapai batas Free.

### Prioritas B — validasi nilai Pro yang berulang

- Uji weekly recap, insight analytics, share card, dan manfaat group secara bertahap; mulai dari prototype/concierge bila backend belum siap.
- Wawancarai pengguna yang berhasil dan yang berhenti di tengah rencana; cari hambatan yang mereka alami dan fitur yang mereka anggap pantas dibayar.
- Uji pesan “lebih fleksibel menjaga rencana dan memahami perjalanan” dibanding daftar fitur panjang.
- Pertimbangkan bundel tahunan/bulanan dan trial hanya setelah mengetahui willingness-to-pay, pola musim, serta kebijakan pembayaran/refund. Jangan memilih nominal dari asumsi internal saja.

### Prioritas C — ukur hasil dan guardrail

Metrik inti yang disarankan:

- **Activation:** persentase pengguna baru yang membuat plan dan memulai sesi bacaan.
- **Habit/value:** hari aktif membaca, sesi selesai, dan penyelesaian plan per cohort.
- **Reminder:** opt-in harian, tingkat buka notifikasi per jenis, mute/disable, serta uninstall/retensi pasca-notifikasi.
- **Monetisasi:** tampilan paywall → mulai checkout → pembelian berhasil, conversion Free-to-Pro, trial-to-paid bila trial dipakai, renewal, refund, dan churn.
- **Guardrail:** completion rate dan retensi pengguna Free tidak turun; pengguna Free tetap memahami active plan dan langkah berikutnya. Riwayat dasar tidak dihapus atau ditahan setelah downgrade; melihat arsip tetap gratis, sedangkan export/share memerlukan Pro.

Bandingkan cohort/eksperimen dengan kontrol. Jangan optimalkan conversion paywall tanpa mengamati penyelesaian perjalanan dan kualitas pengalaman Free.

## 6. Kesiapan implementasi dan gap

1. **Billing belum tampak di aplikasi.** `pubspec.yaml` tidak memuat dependency in-app purchase/billing, dan pencarian kode tidak menemukan implementasi subscription, checkout, atau pengelola entitlement. Ini bukan bukti bahwa backend eksternal tidak ada, tetapi integrasi client belum terlihat.
2. **Entitlement backend belum siap menurut dokumen.** `docs/archive-khatam.md` menyebut resolver Pro belum tersedia dan endpoint Pro menggunakan fail-closed. Status “Pro” pada banner UI tidak boleh menjadi otoritas pemberian akses.
3. **Penawaran Pro UI belum menyelesaikan pembelian.** `ReminderSettingsPage` memiliki banner/upgrade sheet, tetapi CTA yang diperiksa hanya menampilkan informasi/menutup sheet, bukan menginisiasi checkout.
4. **Sumber kebenaran harus server-side.** Backend perlu memverifikasi pembelian/renewal/refund dari store atau provider resmi sebelum membuka endpoint/limit Pro. Jangan mengandalkan flag lokal atau status yang mudah dimanipulasi.
5. **Aturan tier tersebar.** Angka jeda, jenis pengingat, dan share arsip ada pada beberapa dokumen. Satukan daftar fitur, limit, entitlement key, perilaku expiry/downgrade, dan error API sebagai satu kontrak kanonis.
6. **Lifecycle belum ditentukan.** Perlu aturan eksplisit tentang pembatalan, masa tenggang pembayaran, refund, restore purchase, akun ganti perangkat, logout, downgrade, serta data yang dibuat ketika Pro aktif.
7. **Privasi harus dijaga.** Refleksi terenkripsi, catatan tadabbur, alasan jeda, dan data sensitif tidak boleh ikut payload sharing/analytics monetisasi. Arsip/share summary yang dispesifikasikan sudah mengecualikan konten pribadi; pertahankan batas ini.
8. **Persyaratan komersial belum ada.** Tentukan dukungan negara/mata uang, pajak, kebijakan refund, disclosure auto-renewal, kontak support, serta rekonsiliasi app store sebelum peluncuran.

Sebelum rilis berbayar, minimal tetapkan katalog entitlement server, validasi receipt/purchase lifecycle, restore flow, mapping plan ke fitur/limit, event analytics yang menghormati privasi, dan fallback saat status langganan tidak diketahui. Perilaku error harus transparan dan tidak menghilangkan akses ke konten atau riwayat.

## 7. Risiko keputusan tier dan mitigasi

| Risiko | Dampak | Mitigasi |
| --- | --- | --- |
| Paywall menghalangi menyelesaikan khatam | Merusak janji produk dan kepercayaan | Satu perjalanan khatam aktif harus bisa dirampungkan di Free; jadwal, sesi, active-plan progress, dan akses melihat arsip dasar tidak dikunci. |
| Pro bernilai sekali pakai | Churn setelah share/fitur digunakan | Jadikan export/share sebagai bagian paket; bangun nilai berulang melalui analytics, fleksibilitas, recap, dan dukungan konsistensi yang tervalidasi. |
| Notifikasi terasa mengganggu | Opt-out, uninstall, reputasi buruk | Opt-in eksplisit, satu pengiriman paling relevan per hari seperti kontrak, jam tenang, ukur mute/retensi. |
| Perbedaan entitlement client/server | Akses salah atau pengalaman Pro gagal | Server sumber kebenaran, kontrak tier kanonis, uji unknown/expired/refund dan fail-closed yang memberi UX jelas. |
| Downgrade menghilangkan akses ke hasil lama | Pengguna merasa kehilangan progress atau kepemilikan data | Jangan hapus riwayat; bedakan akses melihat arsip dari operasi export/share yang memerlukan Pro. |
| Klaim produk tidak sesuai implementasi | Pengguna membayar fitur yang tidak tersedia | Label fitur roadmap dan fitur aktif secara internal; listing/paywall hanya menjanjikan yang sudah tersedia. |
| Monetisasi data pribadi | Hilang kepercayaan dan risiko privasi | Jangan memakai refleksi/catatan/alasan pause untuk targeting, sharing, atau upsell. |

## 8. Keputusan paket yang direkomendasikan

- **Free:** akses Quran/reader; progress active plan; satu perjalanan khatam aktif yang lengkap; sesi dan penyelesaian bacaan; Smart Recovery dan Mode Jeda dasar dengan limit; pengingat harian; akses melihat arsip khatam.
- **Pro:** analytics retrospektif weekly/monthly/yearly; export dan share archive; pengingat akhir pekan, saat tertinggal, dan custom jam kirim; unlimited pause dan Smart Recovery tanpa kuota produk; group khatam sampai 50 anggota; murottal di background; weekly recap banner Senin; prioritas evaluasi feature request; badge Pro; pilihan style share card schedule/ayat tanpa batas.
- **Jaga di Free:** membaca Quran, target/jadwal aktif yang diperlukan untuk membaca, progress active plan, penyelesaian jadwal, recovery/jeda dasar, serta melihat arsip dasar. Jangan memakai paywall pada ayat, sesi, atau data refleksi pribadi.
- **Batas makna Pro:** “Unlimited” tidak menghapus validasi keamanan, rate limit teknis, konfirmasi perubahan target, atau aturan penyimpanan history. Prioritas feature request berarti prioritas review/triage, bukan janji fitur dibuat atau SLA.
- **Fitur yang belum siap:** weekly recap, group khatam, background playback, badge, share-card builder, yearly analytics, dan feature-request program harus dilabeli roadmap hingga tersedia dan diuji.
- **Keputusan harga dan trial:** tunda hingga ada riset willingness-to-pay, data retensi cohort, serta biaya pembayaran/layanan.
- **Go/no-go subscription:** lanjutkan setelah entitlement backend dan lifecycle store dapat diuji end-to-end, benefit Pro tersedia sungguhan, kontrak tier diselaraskan, serta eksperimen menunjukkan minat membayar tanpa merusak metrik keberhasilan Free.

## 9. Dasar repository yang ditinjau

- `docs/prd-mvp.md` — positioning “Plan the reading”, alur MVP, batasan bahwa subscription/payment adalah non-goal awal, dan roadmap subscription Phase 5.
- `docs/reminders.md` — daily reminder Free; `weekend` dan `behind` Pro; limit satu pengiriman paling relevan per hari.
- `docs/mode-jeda.md` — batas durasi/jumlah jeda Free dan Pro.
- `docs/archive-khatam.md` — melihat arsip/detail tetap gratis; policy menetapkan export CSV dan share summary Pro. Resolver Pro backend masih menjadi gap.
- `docs/api-contract.md` — target kontrak tier untuk recovery, pause, analytics, archive export/share, dan reminders; backend masih perlu menerapkan entitlement sesuai policy.
- `docs/analytics-implementation-roadmap.md`, `lib/features/analytics/presentation/pages/analytics_page.dart`, dan `lib/features/analytics/presentation/bloc/analytics_ui_mapper.dart` — statistik minggu, bulan, sepanjang waktu, riwayat, insight kecepatan, dan data khatam selesai; tidak ditemukan aturan paywall analytics dalam sumber yang ditinjau.
- `lib/features/reminders/presentation/pages/reminder_settings_page.dart` — banner Pro dan entry point untuk reminder Pro; CTA yang diperiksa belum menghubungkan billing.
- `pubspec.yaml` — dependency aplikasi saat ini; tidak ditemukan package billing/in-app purchase.

Panduan archive sebelumnya merujuk `docs/core/qurafy-subs-pro.md`, tetapi direktori `docs/core/` dan file itu tidak ditemukan di workspace yang ditinjau. Rujukan tersebut kini diganti ke dokumen policy ini; isi file yang hilang tidak diasumsikan sebagai kebijakan aktif.