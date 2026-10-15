# Roadmap Fitur Qurafy Pro Berikutnya

**Status:** Roadmap produk/backend target; tidak membuktikan fitur atau enforcement sudah tersedia. Policy tier: `docs/qurafy-subscription-strategy.md` §2. Wire schemas: `docs/api-contract.md`. Backend design: `docs/backend-subscription-next-features-spec.md`.  
**Tujuan:** Memetakan paket Free/Pro yang diusulkan, status tiap fitur saat ini, gap implementasi, urutan prioritas, dan risiko bisnis.

## Ringkasan penilaian

Pembagian yang kamu usulkan lebih jelas sebagai freemium: **Free membantu pengguna membaca dan menyelesaikan rencana yang sedang berjalan**, sedangkan **Pro membuka wawasan historis, fleksibilitas tanpa batas kuota produk, dukungan konsistensi, dan alat berbagi/komunitas**. Ini menjaga fungsi inti ibadah tetap dapat dipakai tanpa membayar sekaligus memberi alasan berulang untuk Pro.

Dua risiko utama yang perlu dijaga:

1. Mengunci semua analytics bisa terasa seperti mengunci data aktivitas pribadi. Progress rencana aktif harus tetap cukup informatif di Free. Saya menyarankan satu ringkasan status/periode berjalan tetap terlihat di active plan; tab statistik historis weekly/monthly/yearly dapat menjadi Pro. Alternatifnya, berikan preview terbatas tanpa membuka seluruh analitik.
2. “Unlimited” harus berarti **tidak ada kuota paket** pada jeda/recovery, bukan request tanpa rate limit atau hak untuk mengubah/menghapus histori. Tetap perlu perlindungan abuse, validasi backend, dan transparansi saat jadwal diperbarui.

Group khatam dengan 50 anggota berpotensi menjadi diferensiasi kuat dan viral loop, tetapi kompleksitas produk, privasi, moderasi, dan backend-nya jauh lebih tinggi dibanding banner recap atau share card. Policy target: host Pro, anggota Free boleh bergabung lewat invitation, maksimum 50 anggota termasuk host. Bangun setelah entitlement foundation dan aturan group (target/kontribusi, host expiry/transfer, moderation) difinalkan.

## 1. Rancangan tier yang disepakati

| Paket | Fitur |
| --- | --- |
| **Free** | Progress pada active plan; membaca Quran dan menjalankan satu plan sampai selesai; Smart Recovery dasar dan jeda dengan batas kuota; fitur reader dasar dan murottal dasar sesuai implementasi/lisensi. |
| **Qurafy Pro** | Analytics retrospektif weekly/monthly/yearly; export dan share archive khatam; reminder akhir pekan dan saat tertinggal; custom jam kirim notifikasi; unlimited jeda dan penggunaan Smart Recovery sesuai policy; group khatam sampai 50 anggota; background murottal; weekly recap banner setiap Senin pagi; prioritas evaluasi feature request; badge Pro di profile; pilihan style share card tanpa batas untuk berbagi bacaan schedule/ayat dari reader. |

Semua item selain implementasi yang dinyatakan di bawah harus diperlakukan sebagai **sasaran produk**, bukan benefit yang boleh dijanjikan di store/paywall sebelum benar-benar siap.

## 2. Pemetaan fitur dan gap implementasi

Status dalam tabel merujuk kode/dokumen repository yang ditinjau, bukan penilaian backend di luar workspace.

| Fitur | Tier sasaran | Status saat ini | Bukti di repo | Gap utama / catatan |
| --- | --- | --- | --- | --- |
| Progress active plan | Free | **Tersedia** | `lib/features/home/`, `lib/features/khatam/`; `lib/features/home/presentation/widgets/home_analytics_tile.dart`, `quick_reading_card.dart` | Jaga agar pengguna dapat melihat bacaan aktual, target berikutnya, dan status rencana tanpa membuka Analytics berbayar. |
| Analytics weekly/monthly | Pro | **Tersedia; tier belum diterapkan** | `lib/features/analytics/presentation/pages/analytics_page.dart`, `lib/features/analytics/presentation/bloc/analytics_ui_mapper.dart`, `lib/features/analytics/domain/`, `docs/api-contract.md` §8 | Policy Pro sudah disepakati. Perlu entitlement gating server dan UI/paywall; preview Free dan endpoint historical analytics perlu konsisten dengan active-plan progress yang tetap terbuka. |
| Analytics yearly | Pro | **Target backend/API; belum ada UI** | `docs/api-contract.md` §8.2 target `GET /api/v1/analytics/yearly?year=:year`; tab `year` belum ada pada `analytics_page.dart` | Tahun kalender (`year`), timezone `X-Timezone`, 12 bucket bulanan; bulan masa depan `isAvailable:false` dengan metrics `null`. Perlu backend aggregation/enforcement dan UI/mobile parser. All-time bukan yearly. |
| Smart Recovery / regenerate | Free penuh (semua paket) | **Tersedia; tanpa gating** | `lib/features/khatam/presentation/widgets/recovery_plan_sheet.dart`, `lib/features/khatam/domain/usecases/regenerate_plan_use_case.dart`, `docs/smart-recovery.md`, `docs/flutter-smart-recovery-plan.md` | Keputusan terbaru: Smart Recovery gratis tanpa kuota untuk semua paket (`docs/api-contract.md` §3.6). `operation` wajib; counter hanya telemetri. Tidak ada gating tier. |
| Mode Jeda | Free: 5 hari/jeda, 2 kali/plan, total 10 hari; Pro tanpa kuota produk | **Tersedia; tier berbeda** | `lib/features/khatam/presentation/widgets/pause_plan_sheet.dart`, `lib/features/khatam/domain/usecases/pause_plan_use_case.dart`, `docs/mode-jeda.md`, `docs/api-contract.md` §3.13 | Policy kanonis mempertahankan limit Free (5/2/10). Aturan Pro lama 30 hari/6 kali/90 hari perlu diganti di backend/API. Tetap validasi tanggal, security, rate limit, dan downgrade tanpa menghapus history. |
| Reminder akhir pekan (`weekend`) | Pro | **Tersedia/terintegrasi; entitlement perlu diuji** | `lib/features/reminders/`, `docs/reminders.md`, `docs/api-contract.md` §4 | Jenis dan tier Pro dispesifikasikan serta ada UI. Pastikan resolver tier benar-benar mendukung pembelian aktif/expired, bukan hanya state tampilan. |
| Reminder saat tertinggal (`behind`) | Pro | **Tersedia/terintegrasi; entitlement perlu diuji** | `lib/features/reminders/`, `docs/reminders.md`, `docs/api-contract.md` §4 | Sama seperti weekend; validasi frekuensi, relevansi, quiet hours, opt-out, dan guardrail agar bahasa tidak menyalahkan. |
| Custom jam kirim notifikasi | Pro | **Setting tersedia; tier gating belum diterapkan** | `lib/features/reminders/presentation/widgets/send_hour_tile.dart`, `lib/features/reminders/domain/entities/reminder_settings.dart`, `docs/reminders.md`, `docs/api-contract.md` §4 | Policy: Free memakai jam default dan tetap dapat mengatur quiet hours; Pro memilih jam custom. Perlu implementasi marker/entitlement, default saat downgrade, dan gating server-side. |
| Archive khatam: export CSV | Pro | **UI tersedia; entitlement belum aktif** | `lib/features/khatam/presentation/pages/khatam_archive_page.dart`, `lib/features/khatam/presentation/pages/khatam_archive_detail_page.dart`, `docs/archive-khatam.md` §1/§4.3, `docs/api-contract.md` §3.17 | Policy Pro sudah ditetapkan dan dokumentasi tier diselaraskan. Backend `ARCHIVE_EXPORT_PRO_REQUIRED` serta UI gating masih harus diimplementasikan; akses arsip dasar Free dan downgrade tidak menghapus data. |
| Archive khatam: share summary | Pro | **UI/route terdokumentasi; entitlement backend belum terverifikasi** | `lib/features/khatam/presentation/pages/khatam_archive_detail_page.dart`, `docs/archive-khatam.md` §4.4, `docs/api-contract.md` §3.18 | Target backend `ARCHIVE_SHARE_PRO_REQUIRED`; perlu resolver entitlement serta restore/expiry test. Gunakan field allowlist; jangan mengirim private text. |
| Group khatam, maksimal 50 anggota termasuk host | Host Pro; member Free/Pro boleh join via invitation | **Target backend/API; belum ada implementasi** | `docs/api-contract.md` §8.3 target routes; `docs/backend-subscription-next-features-spec.md` §5.6 | Backend perlu create/invite/join/list/detail/progress/leave/remove/transfer-host, atomic cap, ownership/roles, invite expiry/revoke, privacy/consent, rate limits, report/block/moderation. Target/kontribusi dan host expiry policy masih perlu diputuskan. |
| Murottal playback | Free dasar | **Tersedia** | `lib/core/services/audio/quran_audio_player_service.dart`, `lib/features/quran/presentation/bloc/audio/`, `lib/features/settings/presentation/widgets/audio_murottal_section.dart`, `docs/audio.md` | Playback ayat dan pilihan qari sudah ada. Jaga fitur playback dasar tetap Free bila yang Pro adalah background playback. |
| Murottal di background | Pro | **Parsial / perlu validasi platform** | Player menggunakan `just_audio`; `pubspec.yaml` memuat `just_audio`, tetapi service yang ditinjau tidak menunjukkan konfigurasi background audio service atau media notification OS | Perlu uji iOS/Android saat layar terkunci, app background/terminated, kontrol lock screen/headset, audio focus, interruption, battery, queue persistence, dan izin/deklarasi native. Belum boleh dipasarkan sebagai tersedia. |
| Prioritas user = prioritas evaluasi feature request | Pro | **Belum ada; dapat mulai sebagai proses operasional** | Tidak ditemukan portal/fitur request atau entitlement terkait | Prioritas berarti review/triage lebih awal, bukan janji delivery/SLA. Bisa dimulai tanpa API; jika entitlement dikonsumsi backend/client, gunakan feature key `priority_feature_review` dari entitlement snapshot target. |
| Badge Pro di profile | Pro | **Belum ditemukan / profile surface belum tampak** | Tidak ditemukan file profile khusus; target entitlement snapshot di `docs/api-contract.md` §8.5 | UI harus membaca entitlement server authoritative; badge mengikuti expiry/refund dan tidak boleh membuka fitur sendiri. Tidak ada endpoint profile baru jika entitlement snapshot menyediakan `pro_badge`. |
| Share card bacaan schedule/ayat, beragam style | Pro | **Belum ditemukan** | Tidak ditemukan share-card builder; berbeda dari archive summary endpoint | MVP dapat render card lokal dari allowlisted verse/schedule payload. Gating style menggunakan `share_card_styles`; jangan membuat public URL atau menyertakan reflection/note/pause reason/account detail. Backend endpoint baru belum dibutuhkan kecuali kelak dipilih template katalog server-side. |
| Weekly recap banner Senin pagi | Pro; in-app, bukan push v1 | **Target API, client UI belum ada** | `docs/api-contract.md` §8.4 dan `docs/backend-subscription-next-features-spec.md` §5.7 | Fetch recap aggregate on-demand dengan `weekStart` Senin lokal dan `X-Timezone`; client dismiss lokal. Tidak ada job push atau push opt-in untuk v1. |
| Subscription, checkout, restore, entitlement | Semua tier | **Belum ditemukan sebagai alur lengkap** | `pubspec.yaml` tidak menunjukkan dependency in-app purchase; penawaran Pro pada `reminder_settings_page.dart`; `docs/archive-khatam.md` mengatakan resolver belum tersedia | Fondasi wajib sebelum mengunci fitur: katalog plan, verifikasi transaksi server-side, restore/manage purchase, cancel/refund/expiry/grace, sinkron antarperangkat, event telemetry, dan state unknown/failure. |

## 3. Dokumen otoritatif dan status

`docs/backend-subscription-next-features-spec.md` adalah dokumen handoff untuk implementasi backend. `docs/qurafy-subscription-strategy.md` menetapkan policy produk Free/Pro. `docs/api-contract.md` adalah wire baseline yang perlu difinalisasi oleh backend dari spesifikasi tersebut. Bagian roadmap ini hanya merangkum urutan fitur dan status implementasi yang ditemukan di repository; ia bukan sumber policy atau schema API.

Jangan menganggap entitlement atau API berlabel target sebagai live sebelum backend dan mobile mengintegrasikan serta menguji kontrak final.

## 4. Roadmap prioritas

### Tahap 0 — Product policy dan billing foundation

1. Satukan definisi Free/Pro menjadi katalog entitlement server-side dengan key stabil, misalnya `analytics_history`, `archive_export`, `archive_share`, `reminder_weekend`, `reminder_behind`, `custom_reminder_time`, `unlimited_pause`, `group_khatam`, `background_audio`, `weekly_recap`, `share_card_styles`. (Smart Recovery sudah gratis untuk semua — tidak ada key `unlimited_recovery`; lihat `docs/api-contract.md` §3.6.)
2. Putuskan aturan pembelian/restore/cancel/refund/expiry/grace/downgrade dan siapa sumber kebenaran status entitlement.
3. Tentukan aturan kompatibilitas untuk akun Free yang pernah memakai fitur Pro dan state saat status entitlement tidak diketahui.
4. Dokumentasikan kontrak API dan error tier sebelum UI diberi paywall. Fail closed boleh untuk akses Pro, tetapi tidak boleh menghalangi reader, active plan, atau histori dasar.

### Tahap 1 — Tier-gate fitur yang sudah ada

1. Gating server-side untuk analytics retrospektif, archive export/share, reminder Pro, custom send time, dan limit pause.
2. Pertahankan active plan progress dan recovery/jeda dasar di Free.
3. Tambahkan upgrade surfaces kontekstual dan restore purchase; hindari upsell berulang di tiap layar.
4. Verifikasi analytics Free tidak menyembunyikan informasi minimum untuk mengambil tindakan pada plan aktif.

### Tahap 2 — Benefit Pro ringan dengan penggunaan berulang

1. **Weekly recap** sebagai banner in-app Senin pagi: privacy-safe, timezone-aware, mudah ditutup, punya deep link ke recap. V1 menggunakan `GET /api/v1/recaps/weekly` on-demand dan dismissal lokal; tidak ada push recap atau endpoint dismissal server.
2. **Share-card styles** untuk ayat/schedule: MVP beberapa template yang dipoles, bukan langsung “unlimited” desain yang belum tervalidasi. Pro membuka seluruh style dan variasi yang benar-benar tersedia.
3. **Background audio** setelah pengujian native platform, lock-screen controls, interruption, dan lifecycle lolos.

### Tahap 3 — Social differentiator: Group khatam

Mulai desain produk/backend sebelum UI. Tentukan:

- pemilik/admin, anggota, kode undangan/link, private/public discovery (default sebaiknya private/invite-only);
- aturan plan bersama: target individu atau target kolektif, atribusi kontribusi, zona waktu, anggota yang keluar, dan perubahan target;
- batas keras 50 anggota di server, rate-limit undangan, pencegahan spam, report/block/moderation;
- visibility bacaan individual; jangan membocorkan posisi/progres personal tanpa kontrol yang jelas;
- Policy tier tetap: **host Pro, anggota Free/Pro boleh bergabung gratis via invitation**, agar undangan tidak terhambat paywall; tentukan izin kontribusi/visibility terpisah;
- aturan ketika host kehilangan Pro, membatalkan langganan, atau menghapus akun.

### Tahap 4 — Benefit status dan komunitas

1. Profile badge Pro sebagai status entitlement, bukan fitur bernilai utama.
2. Priority feature-request review sebagai program feedback yang transparan dan berkapasitas terbatas; jelaskan bahwa prioritas berarti dibaca/ditriase lebih awal, bukan jaminan dibangun.
3. Evaluasi fitur baru berdasarkan retention/usage dan beban moderasi/support.

## 5. Tambahan yang saya rekomendasikan

- **Ringkasan active plan yang tetap berguna di Free.** Jika semua Analytics dipindah ke Pro, pastikan dashboard Free menjawab “saya di mana, target hari ini apa, dan apa langkah selanjutnya?” Ini bukan full historical analytics.
- **Preview analytics Pro.** Tampilkan satu contoh insight atau periode terkunci yang jujur tanpa menyembunyikan status plan dan tanpa membuat data palsu.
- **Entitlement & purchase management.** Restore purchase, status langganan, kelola/cancel subscription, dan penjelasan tanggal renewal/expiry adalah kebutuhan produk wajib, bukan bonus Pro.
- **Actionable insight, bukan dashboard lebih padat.** Insight berbayar sebaiknya memberi saran yang dapat diterapkan (misalnya pola waktu membaca yang sering berhasil), dengan bahasa yang tidak menghakimi.
- **Group recap yang menjaga privasi.** Rekap total kontribusi kelompok bisa menjadi benefit komunitas tanpa menampilkan data refleksi pribadi atau membandingkan anggota secara memalukan.

## 6. Risiko dan guardrail

| Risiko | Guardrail |
| --- | --- |
| Free tidak dapat memahami progress aktif setelah Analytics dipaywall | Active plan tetap menunjukkan progres, jadwal berikutnya, histori minimal yang relevan, dan CTA recovery. |
| “Unlimited pause/recovery” membuat tanggal target terus bergeser atau memicu abuse | Tanpa kuota produk untuk Pro, tetapi tetap gunakan validasi/rate limit teknis; konfirmasi setiap pergeseran target; jangan menghapus reading history atau memblokir membaca. |
| Weekly recap membuka data sensitif atau terasa menghakimi | In-app banner ringan, opt-out, hanya agregat bacaan; tidak memuat reflection/note/alasan pause; hindari streak shame. |
| Grup membocorkan posisi ibadah/aktivitas individu | Invite-only secara default, granular visibility, consent sebelum share, block/report, minimalisasi data. |
| Fitur sharing menyebarkan data privat | Allowlist payload; tanpa reflection, catatan bookmark, alasan pause, atau identitas personal tanpa persetujuan eksplisit. |
| Badge/feature priority dianggap jaminan layanan | Tulis benefit secara presisi; badge mengikuti server entitlement; feature request hanya prioritas review, bukan delivery promise. |
| Paywall menurunkan completion Free | Ukur completion dan retention Free sebagai guardrail sebelum dan sesudah rollout. |
| Berjanji background audio padahal player berhenti saat app background | Uji iOS/Android, lock screen, audio focus, dan notification controls sebelum ditampilkan sebagai benefit. |

## 7. Metrik validasi

- **Subscription:** paywall impression → checkout start → purchase success; restore success; conversion; renewal; refund; churn; status entitlement yang gagal sinkron.
- **Free guardrails:** active-plan engagement, schedule completion, plan completion, recovery usage, dan retensi dibanding cohort sebelum gating.
- **Analytics:** Pro tab views, insight opened/actioned, upgrade setelah preview, serta pengguna Free yang masih mengerti target aktif.
- **Reminder/recap:** opt-in, delivered/opened, recap dismissed, disable/mute, dan retensi; pantau complaint rate.
- **Sharing:** card creation/share completion, template popularity, dan repeat use; jangan menghitung teks privat sebagai telemetry.
- **Group:** invite acceptance, group activation, kontribusi berulang, anggota keluar, report/block, serta retention host dan member Free.
- **Priority feature request:** jumlah request, waktu sampai review, backlog, dan fulfillment rate tanpa menjanjikan delivery individual.

## 8. File dan bagian repo yang menjadi dasar

- `docs/backend-subscription-next-features-spec.md` — handoff backend kanonis untuk entitlement, endpoint target, persistence/privacy, rollout, dan acceptance tests.
- `docs/qurafy-subscription-strategy.md` — sumber policy bisnis Free/Pro; roadmap ini bukan wire-contract source.
- `docs/prd-mvp.md` — positioning Qurafy sebagai workflow khatam dan status subscription sebagai non-goal MVP awal.
- `lib/features/analytics/presentation/pages/analytics_page.dart` — tab weekly, monthly, all-time yang sudah ada; tidak tampak yearly tab.
- `lib/features/home/presentation/widgets/home_analytics_tile.dart`, `quick_reading_card.dart` dan feature `lib/features/khatam/` — progress active plan.
- `lib/features/khatam/presentation/widgets/recovery_plan_sheet.dart`, `lib/features/khatam/domain/usecases/regenerate_plan_use_case.dart`, `docs/smart-recovery.md` — alur recovery/regenerate yang sudah ada.
- `lib/features/khatam/presentation/widgets/pause_plan_sheet.dart`, `lib/features/khatam/domain/usecases/pause_plan_use_case.dart`, `docs/mode-jeda.md` — implementasi dasar jeda dan kuota tier saat ini.
- `lib/features/reminders/`, `docs/reminders.md`, `docs/api-contract.md` §4 — pengingat, pilihan jam kirim, quiet hours, dan jenis weekend/behind.
- `lib/features/khatam/presentation/pages/khatam_archive_page.dart`, `khatam_archive_detail_page.dart`, `docs/archive-khatam.md`, `docs/api-contract.md` §3.17–§3.18 — archive list/detail/export/share sudah ada di UI; policy menetapkan export/share Pro, tetapi entitlement server masih pending.
- `lib/core/services/audio/quran_audio_player_service.dart`, `lib/features/quran/presentation/bloc/audio/`, `lib/features/settings/presentation/widgets/audio_murottal_section.dart`, `docs/audio.md` — player, audio ayat, pilihan qari; background service OS belum terkonfirmasi dari pemeriksaan ini.
- `docs/reflections.md`, `docs/prd-bookmarks-favorites-backend.md` — data/refleksi privat dan simpanan ayat yang harus dikecualikan dari fitur sharing/rekap tanpa consent.
- `lib/features/reminders/presentation/pages/reminder_settings_page.dart` dan `pubspec.yaml` — entry point/banner Pro ada; integrasi billing/entitlement penuh tidak ditemukan pada sumber mobile yang diperiksa.

## Keputusan ringkas

Saya menilai arah paketmu masuk akal dan lebih kuat jika Pro menjadi **paket insight + konsistensi + komunitas + kreasi berbagi**, bukan hanya membuka statistik. Prioritaskan **entitlement/aturan tier → gating fitur yang sudah ada → weekly recap/share cards/background audio → group khatam → badge/feature-request program**. Sebelum coding tier, sinkronkan keputusan baru ke kontrak API/backend, khususnya analytics Pro, archive export Pro, custom send time Pro, dan unlimited pause/recovery Pro.