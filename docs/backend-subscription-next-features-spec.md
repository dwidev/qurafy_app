# Spesifikasi Backend: Subscription dan Fitur Qurafy Pro Berikutnya

**Status:** Target backend specification; belum membuktikan implementasi Go/backend tersedia atau aktif.  
**Dokumen handoff backend kanonis:** file ini. **API baseline saat ini:** `docs/api-contract.md` (tim backend memperbaruinya setelah menyepakati wire schema dari spesifikasi ini).  
**Status bukti:** workspace ini berisi aplikasi Flutter dan dokumen, bukan source backend Go. Semua entitlement dan endpoint baru/berubah dalam file ini adalah TARGET sampai backend membangun, menguji, dan merilisnya. Guide mobile lama bukan sumber policy atau kontrak backend yang otoritatif.

## 1. Tujuan dan status kebenaran

Dokumen ini menerjemahkan keputusan tier Free/Pro menjadi tanggung jawab backend: entitlement, validasi tiap operasi, perubahan response/API, penyimpanan, job, privasi, dan kriteria penerimaan. Dokumen ini tidak menggantikan `api-contract.md` sebagai tempat definisi endpoint, request, response, atau error.

Gunakan label berikut ketika merujuk fitur/API:

- **CURRENT CONTRACT:** tercantum pada kontrak/dokumen sekarang; keberadaan kontrak tidak membuktikan server production sudah menerapkannya.
- **TARGET CONTRACT:** policy/shape yang disetujui untuk perubahan berikutnya; implementasi masih diperlukan.
- **UNVERIFIED / NOT FOUND:** tidak ada source backend pada workspace ini untuk membuktikan status implementasi.

Jika ada perbedaan:

1. Keputusan bisnis Free/Pro mengikuti `docs/qurafy-subscription-strategy.md`.
2. Tanggung jawab dan perilaku server mengikuti spesifikasi backend ini.
3. Bentuk wire yang berlaku saat ini dibaca di `docs/api-contract.md`; perubahan target di bawah harus dimasukkan ke sana dan disetujui backend sebelum dianggap final/live.
4. Guide mobile lama hanya konteks migrasi. Jika berbeda, jangan ikuti guide tersebut; backend/client menyamakan implementasi setelah API contract diperbarui.

## 2. Entitlement matrix target

| Fitur/operasi | Free | Qurafy Pro | Enforce di server? | Status kontrak saat ini |
| --- | --- | --- | --- | --- |
| Baca Quran, reader, terjemahan dan transliterasi yang tersedia | Tersedia | Tersedia | Validasi akses konten/lisensi seperti biasa; jangan jadikan paywall subscription | CURRENT CONTRACT untuk Quran API |
| Active Khatam Plan dan progress plan aktif | Tersedia; satu perjalanan lengkap | Tersedia | Ya untuk ownership dan domain; jangan gate read model progress aktif | CURRENT CONTRACT untuk `/plans/active`, `/overview` |
| Smart Recovery akibat jadwal terlewat | Gratis tanpa kuota untuk semua paket | Tidak ada kuota produk | Counter per plan tetap dicatat, atomik, tetapi hanya telemetri | CURRENT CONTRACT (`api-contract.md` §3.6); `422 SMART_RECOVERY_LIMIT_EXCEEDED` dihapus |
| Ubah target tanggal biasa | Sesuai aturan domain plan | Sesuai aturan domain plan | Ya untuk validasi domain; tidak menyentuh counter Smart Recovery | `operation: target_change` |
| Mode Jeda | Maksimal 5 hari per jeda, 2 kali per plan, total shift maksimum 10 hari | Tanpa kuota produk pada durasi/jumlah/total shift | Ya; ownership, domain, idempotency, keamanan dan rate limit berlaku | CURRENT CONTRACT (`api-contract.md` §3.13); target Pro menggantikan 30/6/90 yang lama |
| Historical analytics | Tidak termasuk weekly/monthly/yearly analytics; progress aktif tetap Free | Weekly, monthly, calendar-year yearly | Ya, server-side | CURRENT response schema; Pro gating dan yearly response TARGET |
| Melihat daftar/detail archive | Gratis tanpa batas jumlah/usia | Tersedia | Ownership tetap wajib; tier tidak diperiksa | CURRENT CONTRACT |
| Export archive CSV | Tidak | Pro | Ya, sebelum menghasilkan/stream CSV | TARGET `ARCHIVE_EXPORT_PRO_REQUIRED` |
| Share summary archive | Tidak | Pro | Ya, sebelum mengembalikan summary | CURRENT CONTRACT target `ARCHIVE_SHARE_PRO_REQUIRED`; resolver backend belum terverifikasi |
| Pengingat daily | Ya, jam default server | Ya | Opt-in dan active-plan eligibility tetap berlaku | CURRENT CONTRACT |
| Custom jam kirim reminder | Tidak; memakai konfigurasi default server | Ya | Ya, setiap update dan saat penjadwalan | TARGET `REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED` |
| Quiet hours | Bisa dibaca/diubah | Bisa dibaca/diubah | Validasi yang sama pada seluruh tier | CURRENT CONTRACT; berlaku untuk semua tier sesuai policy terbaru |
| Weekend/behind reminders | Tidak | Ya | Ya; jenis reminder dan tier harus dicek saat update dan scheduling | CURRENT CONTRACT tier rules; resolver harus terverifikasi |
| Audio dasar pada reader | Ya | Ya | Tidak perlu entitlement backend baru bila reader memakai endpoint audio yang sudah ada | CURRENT Quran/audio contract; background playback tidak terbukti |
| Murottal background/lock-screen | Tidak | Benefit Pro | Umumnya native/client entitlement; backend content/audio URL yang ada dapat dipakai | Tidak ada kontrak background-service backend yang ditemukan |
| Weekly recap banner Senin | Tidak | Ya, banner in-app | Entitlement Pro pada GET aggregate; timezone-local week validation | TARGET GET API; dihitung on-demand, no push/job/dismissal persistence v1 |
| Group khatam | Free dapat bergabung melalui undangan ke group host Pro | Host dapat membuat/mengelola group; maksimum 50 anggota total termasuk host | Ya; host entitlement, membership, invite, cap, privacy, abuse controls | TARGET; API belum ada |
| Share-card styles untuk schedule/ayat | Tidak termasuk pilihan premium | Semua style yang tersedia | Rendering dapat di client; entitlement/style catalogue perlu sumber server yang tepercaya | TARGET; builder/API tidak ditemukan |
| Badge Pro | Tidak | Badge status aktif | UI mengikuti entitlement server/profile, bukan flag lokal | TARGET; profile entitlement belum ada |
| Prioritas feature-request review | Kanal feedback biasa | Review/triage lebih awal; bukan delivery/SLA | Bisa operasional tanpa API; entitlement/segment harus tervalidasi jika dijanjikan | TARGET; belum ada sistem request yang ditemukan |

**Batas downgrade:** jangan hapus Quran access, active-plan progress, sessions, plan history, archive list/detail, atau file export yang telah dimiliki pengguna. Terapkan Free limits pada operasi baru setelah downgrade; fitur yang memerlukan Pro tidak dapat dipakai lagi jika entitlement berakhir. Jangan membatalkan plan aktif atau mengubah histori untuk menegakkan tier.

## 3. Entitlement dan subscription lifecycle

Semua bagian §3 menjelaskan TARGET BACKEND DESIGN, bukan endpoint/purchase flow yang sudah tersedia di workspace ini.

### 3.1 Source of truth

Backend adalah otoritas status subscription dan authorization. Client boleh menerima read model untuk menampilkan badge, paywall, atau status tombol, tetapi status lokal tidak boleh membuka endpoint atau melewati batas Free. Setiap protected operation harus memeriksa entitlement terbaru dari server-side state.

### 3.2 Model domain provider-neutral

Sebelum store/provider dipilih, gunakan konsep domain yang tidak bergantung pada nama API vendor. Backend minimal perlu melacak:

- user ID Qurafy;
- entitlement/tier (`free` atau `pro`) dan kumpulan feature keys yang aktif;
- status subscription (`active`, `grace`, `expired`, `refunded`, `revoked`, atau `unknown` sesuai model domain final);
- periode berlaku (`startedAt`, `expiresAt`), renewal/cancel state, provider reference/token yang disimpan aman, dan environment (sandbox/production);
- waktu terakhir validasi/sinkron dan sumber perubahan;
- idempotency/event ID untuk notifikasi pembelian eksternal.

Jangan menyimpan payment-card data. Jangan menerima klaim tier dari client sebagai bukti pembelian. Pilih provider, product IDs, pajak, mata uang, grace period, refund, dan storefront setelah keputusan komersial/teknis terpisah; spesifikasi ini tidak mengasumsikan provider atau harga tertentu.

### 3.3 Purchase lifecycle yang wajib dirancang

Sebelum rilis subscription, backend dan client harus mendukung:

1. Validasi transaksi terhadap sumber tepercaya yang dipilih, termasuk verifikasi signature/receipt/token dan environment.
2. Idempotent processing untuk event purchase/renewal/cancel/refund/revoke/expiry; event yang sama tidak boleh memperpanjang entitlement atau mengubah tier dua kali.
3. Restore/sync entitlement setelah login, pergantian perangkat, reinstalasi, atau account recovery.
4. Pembatalan renewal yang tidak langsung mematikan akses jika periode berbayar belum habis; perilaku grace/expired/refund harus ditentukan dalam policy billing.
5. Reconciliation job untuk menyelesaikan event hilang/out-of-order dan mencegah entitlement stale.
6. State `unknown`/dependency outage yang tidak memberi akses Pro dengan mengandalkan cache client. Pertahankan akses Free dan data pengguna, tampilkan kondisi yang dapat dipahami dan sediakan retry/support path.
7. Audit log minimal untuk perubahan entitlement tanpa menyimpan data pribadi/reflection atau rahasia transaksi yang tidak dibutuhkan.

### 3.4 Entitlement read model untuk client

Kontrak client target mengekspos `tier`, status, masa berlaku yang relevan, dan daftar/key entitlement efektif melalui `GET /api/v1/entitlements` di `api-contract.md` §8.5. Endpoint ini hanya untuk UI; authorization setiap feature endpoint tetap membaca entitlement authoritative sendiri.

Server tetap memvalidasi endpoint secara mandiri meski client menerima entitlement snapshot. Cache harus mempunyai aturan invalidasi saat purchase/expiry/refund/logout/account switch.

### 3.5 Error dan fail-safe target

- Protected Pro endpoint mengembalikan error fitur spesifik (`ANALYTICS_PRO_REQUIRED`, `ARCHIVE_EXPORT_PRO_REQUIRED`, `ARCHIVE_SHARE_PRO_REQUIRED`, `REMINDER_TIER_REQUIRED`, atau `REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED`) saat status entitlement berhasil dipastikan Free.
- `503 ENTITLEMENT_UNAVAILABLE` hanya untuk operasi Pro/read entitlement ketika sumber entitlement tidak bisa diverifikasi; response harus memakai standard error envelope. Jangan mengubah outage menjadi tier Pro atau menyimpan keputusan Pro dari flag client.
- Operasi Free tidak bergantung pada resolver Pro. Active-plan progress, membaca/completion yang diizinkan, melihat archive, dan konfigurasi quiet hours tetap berjalan saat purchase provider/resolver outage.
- Quota errors jeda (`PAUSE_*_EXCEEDED`) hanya berlaku setelah user/plan/tier tervalidasi dan limit Free tercapai. Error teknis 5xx/503 tidak boleh menaikkan/mengurangi counter. (`SMART_RECOVERY_LIMIT_EXCEEDED` sudah dihapus — Smart Recovery bebas untuk semua paket.)

## 4. Authorization dan transaksi domain

Urutan enforcement yang disarankan untuk protected mutations/reads:

1. Validasi API security headers dan access token.
2. Muat resource serta cek ownership; jangan bocorkan resource milik akun lain.
3. Ambil entitlement authoritative yang berlaku untuk request.
4. Terapkan feature gate/tier dan limit domain yang spesifik.
5. Lakukan counter/quota mutation secara atomik di dalam transaction/conditional update.
6. Mutasikan domain, simpan audit/event yang diperlukan, commit, lalu kirim response.

Jangan mengurangi kuota jika request gagal validasi, tidak memiliki ownership, gagal domain rule, atau transaction rollback. Retry/double tap harus aman dengan `requestId` atau kunci idempotency per aksi; jangan membuat ID aksi baru untuk retry yang sama.

## 5. Spesifikasi target untuk endpoint existing

### 5.1 Smart Recovery dan target change

**Endpoint existing:** `POST /api/v1/tracker/khatam/plans/:id/regenerate` (`api-contract.md` §3.6).  
**Perubahan target:** body wajib memiliki `operation`:

- `smart_recovery`: pemulihan karena missed schedule. **Bebas tanpa kuota untuk semua paket** (Gratis maupun Pro); counter hanya telemetri.
- `target_change`: perubahan target tanggal biasa. Tidak mengurangi counter Smart Recovery; semua validasi tanggal dan aturan plan tetap berlaku.

Counter Smart Recovery boleh tetap disimpan per user/plan dan hanya untuk aksi `smart_recovery` sebagai **telemetri**; operasi increment dan regenerate harus atomic. **Tidak ada kuota produk** untuk Smart Recovery — semua paket bebas, jadi jangan kembalikan `422 SMART_RECOVERY_LIMIT_EXCEEDED` (dihapus dari kontrak, `api-contract.md` §3.6). Tetap terapkan rate limit teknis. Simpan reading sessions dan history; jadwal masa depan boleh diregenerate sesuai kontrak domain.

### 5.2 Mode Jeda

**Endpoint existing:** `POST .../plans/:id/pause`, `POST .../plans/:id/resume` (§3.13–§3.14).

- Free: maksimum 5 hari inklusif per jeda, 2 jeda per plan, total shift target 10 hari.
- Pro: tidak ada kuota produk untuk panjang/jumlah/total shift.
- `PAUSE_DURATION_EXCEEDED`, `PAUSE_COUNT_EXCEEDED`, `PAUSE_TOTAL_SHIFT_EXCEEDED` berlaku untuk batas Free. Pro masih wajib melewati ownership, active-plan, date, idempotency, concurrency, validasi teknis, dan rate limit.
- Perpanjangan jeda dihitung sebagai aksi/jeda baru untuk counter Free.
- Saat downgrade, jangan membatalkan jeda yang sedang aktif atau menghapus history. Aturan Free diterapkan ke aksi pause berikutnya; perilaku terhadap jeda aktif yang sudah melewati limit Free perlu ditangani hingga resume secara aman.
- Pause reason note adalah plain text: jangan kirim ke logs/analytics, Pro recap, group, archive export/share, atau push. Resume tetap membaca posisi terakhir server yang benar-benar terekam.

### 5.3 Historical analytics

**Endpoint existing:** `GET /api/v1/analytics` (§8). Target policy Pro mencakup weekly/monthly/yearly historical analytics; `/plans/active` dan `/overview` tetap Free untuk active-plan progress.

- Terapkan `422 ANALYTICS_PRO_REQUIRED` di server sebelum mengembalikan historical payload kepada Free; jangan mengandalkan hanya paywall mobile.
- Weekly/monthly schema existing dipertahankan kecuali perubahan eksplisit disetujui.
- Yearly berarti satu **tahun kalender**: target `GET /api/v1/analytics/yearly?year=YYYY`; `X-Timezone` menentukan batas tanggal lokal. Response target perlu bulanan 12 bucket, total year, period boundaries, serta metrik yang tersedia konsisten dengan summary/weekly/monthly. Jangan menyamakan all-time dengan yearly.
- Validasi `year` (rentang yang didukung ditentukan backend; tidak menerima masa depan di atas tahun lokal berjalan kecuali data/produk mengizinkan). Tentukan batas historis, pagination, timeout/query budget, dan cache key mencakup user, tahun, timezone, tier/data version.
- Jangan memasukkan reflection text, bookmark notes, pause reason notes, atau private free text dalam aggregates. Status paused bukan missed; streak dan kalender mengikuti aturan pause yang ada.
- Tahun kalender partial/current year harus melaporkan period start/end dan bucket masa depan secara jelas (tidak boleh menampilkan future days sebagai missed).

### 5.4 Arsip khatam

- List/detail (`GET /plans?status=completed`, `GET /plans/:id/archive`) tetap Free tanpa batas jumlah/usia; ownership checks tetap wajib.
- `GET /plans/archive/export` dan `GET /plans/:id/archive/share` memerlukan Pro. Return masing-masing `ARCHIVE_EXPORT_PRO_REQUIRED` dan `ARCHIVE_SHARE_PRO_REQUIRED` untuk non-Pro/entitlement unavailable, dengan envelope/error style yang sama dengan API contract. Terapkan authorization sebelum query/streaming payload.
- CSV tetap response `text/csv`, tidak dipaginasi, mempertahankan ordering/kolom yang terdokumentasi, formula-injection neutralization dan escaping. Jangan ekspor reflection/catatan/alasan pause/private notes.
- Share summary tetap allowlist field dari kontrak; jangan menyertakan free-text plan name, identity, reflection, note, pause reason atau data kelompok. Mobile menyusun native share card/text; server tidak membuat public URL.
- Rate-limit/size cap export yang sesuai dibolehkan sebagai technical safeguards tanpa mengubah benefit Pro yang disetujui sebagai full archive export.
- Downgrade menghentikan operasi export/share baru, bukan viewing archive atau menghapus file yang telah diekspor.

### 5.5 Reminders

**Endpoints existing:** `/api/v1/reminders` GET/PATCH, disable, devices, opened (§4).

- Free: `daily`; server memilih configured default send hour. User Free dapat mengatur timezone dan `quietHours` pada semua tier.
- Pro: `weekend`, `behind`, dan explicit custom `sendHour`. Pro response mengembalikan `sendHourIsCustom: true`; Free default false. Jangan menetapkan `20:00` sebagai nilai global kecuali itu memang source config backend yang disetujui; contoh response mobile bukan keputusan konfigurasi server.
- GET response mengembalikan `tier`, `maxPerDay`, per-kind `requiresPro`/`availableInTier`, `sendHour`, `sendHourIsCustom`, `effectiveSendTime`, `shifted`, `timezone`, dan quiet-hours yang tersimpan. Bentuk schema harus identik dengan guide mobile.
- PATCH: Free tidak boleh mengubah jam kirim custom. `sendHour` yang identik dengan default boleh diperlakukan idempotently; nilai custom ditolak `422 REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED`. Quiet hours tetap dapat diubah Free/Pro.
- `weekend`/`behind` Free ditolak `422 REMINDER_TIER_REQUIRED`. Server juga cek tier ketika menghitung job/push, bukan hanya ketika preference diubah.
- Downgrade behavior target: custom hour kembali ke configured Free default, `sendHourIsCustom=false`; pertahankan quiet hours dan opt-in `daily`. Reminder Pro types tidak dikirim; preferensi yang disimpan dapat tetap disabled/pending selama entitlement Free, tetapi response harus menjelaskan availability dan tidak menghapus intent tanpa keputusan produk eksplisit. Sinkronkan ini dengan mobile guide sebelum implementasi.
- Tetap satu jam bersama semua jenis, paling banyak satu reminder per hari sesuai `maxPerDay` policy yang existing, timezone-local scheduling, quiet-hours shift validation, explicit opt-in, pause suppression, dan resume reminder behavior. Jangan mengirim private text ke FCM.

### 5.6 API group khatam — target baru (belum live)

Group belum memiliki API contract existing atau backend implementation yang diverifikasi. Endpoint berikut adalah target wire minimum; backend dan mobile perlu mengunci final schema di `api-contract.md` sebelum implementasi.

- `POST /api/v1/tracker/khatam/groups`: Pro host membuat group, target date opsional setelah domain group plan disetujui; return group ID, role host, member count/max, target dan aggregate progress.
- `GET /api/v1/tracker/khatam/groups`: list group yang caller ikuti.
- `GET /api/v1/tracker/khatam/groups/:groupId`: detail metadata/progress hanya untuk member.
- `POST /api/v1/tracker/khatam/groups/:groupId/invitations`: host membuat invitation opaque, expiry terbatas, dan max uses.
- `POST /api/v1/tracker/khatam/groups/join`: Free/Pro menerima invitation.
- `POST /api/v1/tracker/khatam/groups/:groupId/leave`: member keluar.
- `DELETE /api/v1/tracker/khatam/groups/:groupId/members/:userId`: host/admin remove member.
- `POST /api/v1/tracker/khatam/groups/:groupId/transfer-host`: transfer host ke active member Pro.
- `GET /api/v1/tracker/khatam/groups/:groupId/progress`: aggregate group progress dan kontribusi yang disetujui untuk dibagikan.

Aturan backend:

- Hanya host yang harus memiliki entitlement `group_khatam_host`; anggota Free boleh menerima invitation, bergabung, melihat aggregate yang dibagikan dan berkontribusi.
- Kapasitas maksimum **50 active members termasuk host**. Invitation acceptance melakukan cek kapasitas dan penambahan membership secara atomik; invitation accepted berulang oleh member yang sudah bergabung idempoten.
- Grup invite-only pada v1. Token invitation high entropy, simpan hash saja, expiry/revocation/max-use/rate limit ditegakkan server-side.
- Saat host downgrade/expire, jangan hapus group atau putuskan membership Free; host tidak dapat membuat/mengelola group-host-only operations sampai Pro aktif atau host ditransfer. Detail expiry/transfer/grace perlu keputusan sebelum production.
- Authorization memvalidasi group membership dan role untuk setiap request; sediakan leave, remove, transfer host, report/block/moderation sebelum public discovery dipertimbangkan.
- Jangan ubah individual KhatamPlan source of truth atau membuat completion palsu dari aggregate group. Jangan tampilkan posisi/progres personal anggota kecuali anggota memberi consent.
- Jangan kirim reflection, bookmark notes, pause reason/note, token/device IDs atau private free text ke group payload.

Target error HTTP mapping harus sinkron dengan `api-contract.md` §10: `400 GROUP_INVITE_INVALID`; `403 GROUP_HOST_PRO_REQUIRED`, `GROUP_MEMBERSHIP_REQUIRED`, `GROUP_ROLE_REQUIRED`; `404 GROUP_NOT_FOUND`; `409 GROUP_MEMBER_ALREADY_JOINED`, `GROUP_HOST_TRANSFER_REQUIRED`; `410 GROUP_INVITE_EXPIRED`; `422 GROUP_MEMBER_LIMIT_REACHED`.

Group target/assignment/contribution semantics, host close/delete policy, invitation expiry/maxUses defaults, dan moderation workflow perlu disetujui sebelum backend implementasi; endpoint di atas bukan live.

### 5.7 Weekly recap — target banner in-app, bukan push (belum live)

Weekly recap adalah Pro banner dalam aplikasi pada Senin pagi lokal. Kontrak v1 target hanya satu read endpoint; tidak ada push, scheduler recap, persistence recap, atau server dismissal endpoint.

- `GET /api/v1/recaps/weekly?weekStart=YYYY-MM-DD` memakai `X-Timezone`; `weekStart` wajib Senin lokal untuk minggu yang sudah selesai. Minggu aktif/mendatang ditolak `400 INVALID_REQUEST`. `weekEnd` response adalah Senin berikutnya (exclusive).
- Data dibentuk on-demand dari weekly aggregate yang sudah ada; server tidak membuat row recap terpisah. Non-Pro menerima `422 ANALYTICS_PRO_REQUIRED` agar satu error entitlement canonical dipakai.
- Response memuat `weekStart`, `weekEnd`, `timezone`, `generatedAt`, `hasReadingActivity`, `totalReadingSeconds`, `totalPagesRead`, `totalVersesRead`, `activeDays`, dan `completedSchedules`. Empty week mengembalikan `hasReadingActivity:false` dan aggregate numerik `0`.
- Dismissal disimpan client lokal per user + `weekStart`; tidak ada endpoint dismiss atau dismissal state di backend v1.
- Tidak ada push job/FCM payload atau scheduler recap untuk v1. Client mengambil recap saat app open Senin atau saat entry point recap dibuka.
- Payload hanya aggregate. Exclude reflection content, bookmark notes, pause reason/note, exact verse position, group ranking, dan data personal sensitif.

### 5.8 Client/operational Pro benefits tanpa backend API baru atau belum diverifikasi

| Benefit | Kebutuhan backend |
| --- | --- |
| Background murottal | Tidak perlu endpoint baru jika audio/recitation URLs yang ada cukup. Pastikan policy akses content kompatibel; background service, lock-screen controls, audio focus dan lifecycle utamanya kerja native/mobile. |
| Share-card style ayat/schedule | Dapat dirender di client dari data ayat/schedule yang sudah diizinkan. Gating style memakai entitlement snapshot tetapi API data yang dibutuhkan tetap mengikuti ownership/boundary; jangan masukkan private reflection/note. |
| Pro badge | Memerlukan entitlement/profile read model authoritative yang sama dengan gating, bukan membaca tier reminder secara kebetulan. |
| Priority feature-request review | Dapat dimulai sebagai workflow operasional support/product tanpa endpoint publik. Copy menyatakan prioritas triage, bukan SLA/garansi feature delivery. Jika nanti ada intake API, desain auth/privacy/rate limit terpisah. |

## 6. Data ownership, indexes, privacy, and jobs

Backend implementer harus mendesain schema/migration final setelah model DB tersedia. Minimum data concepts (nama tabel tidak dipaksakan):

- entitlement/subscription state dengan provider reference encrypted/hashed seperlunya, status/periode, environment, last verified time dan event id;
- transaction/event inbox unique constraint untuk dedupe provider notifications;
- Smart Recovery counter per `user_id + plan_id` dan operation count; pause usage dapat dihitung dari pause history atau counter materialized yang atomik;
- group, membership, invite token hash/expiry/revocation, contribution aggregates dan moderation events;
- Weekly recap v1 dihitung on-demand dari aggregate analytics; cache optional keyed by user, local week, timezone dan data version. Jangan simpan recap/dismissal state atau copy private reflection.

Data controls:

- Ownership scope wajib pada setiap query/mutation. Group data hanya dibaca member yang berhak.
- Index entitlement by user/status/expiry; recovery by user+plan; pause by plan/date; group membership/invite; recap cache by user+period+timezone.
- Protect idempotency counters from concurrent calls with transaction, row lock, serializable/conditional update, or equivalent invariant-enforcing design.
- Do not log purchase tokens, FCM token unnecessarily, pause free-text reason, reflection ciphertext/plaintext, bookmark note, or full export contents.
- Export/share/recap/group read models use allowlists and least data. Audit tier decisions with request/user/feature/result metadata without private content.
- Scheduled tasks use IANA timezone and date-only period boundaries; DST and timezone changes need deterministic policy and tests.

## 7. Entitlement keys target

Use stable server-side keys (exact naming can be finalized in backend implementation, but mobile/API docs must use the same final map):

| Key target | Protects |
| --- | --- |
| `analytics_history` | Weekly/monthly/yearly historical analytics |
| `archive_export` | Full CSV archive export |
| `archive_share` | Archive share summary |
| `reminder_weekend` | Weekend reminders |
| `reminder_behind` | Behind-schedule reminders |
| `reminder_custom_send_hour` | Custom reminder send time |
| `unlimited_pause` | Pause without product quota |
| `group_khatam_host` | Create/manage hosted groups (members may be Free) |
| `weekly_recap` | In-app weekly recap |
| `background_audio` | UI/native background playback controls |
| `share_card_styles` | Pro templates/style selection |
| `pro_badge` | Profile badge |
| `priority_feature_review` | Earlier feature-request triage |

The entitlement catalog is the access source, while user-facing copy/limit tables remain anchored in the canonical strategy doc. The server may resolve multiple keys from one Pro subscription.

## 8. Wire contract updates required before implementation

`docs/api-contract.md` is the only wire schema source. Its new fields, endpoints and errors must be tagged target until backend + Flutter are both migrated. Required updates:

1. **Regenerate:** `operation` required with `smart_recovery|target_change`; Free counter 2 only for smart_recovery; Pro unmetered product quota; define transaction/idempotency.
2. **Pause/resume:** errors are Free-limit errors; Pro no product caps; preserve current active pause on downgrade; clarify if an active pause may exceed Free limits after entitlement expires.
3. **Archive export:** Pro gate plus `ARCHIVE_EXPORT_PRO_REQUIRED`; preserve response bytes/CSV metadata. Archive list/detail remain Free.
4. **Reminder:** `sendHourIsCustom`, default-hour source, custom Pro authorization, quiet hours all tiers, downgrade and existing weekend/behind behavior.
5. **Analytics:** Pro error, yearly endpoint calendar-year buckets and timezone, current-year partial periods, active progress Free.
6. **Entitlement read:** choose one response location/endpoint; provide tier, state/expiry, effective keys and unknown/loading semantics without becoming authorization source.
7. **Group:** request/response/error schemas and event ordering for create/invite/join/member limits, role checks, host Pro/member Free.
8. **Weekly recap:** GET read model derived on-demand from weekly aggregate; define local-week boundaries and empty state. Banner dismissal is client-local; no server acknowledgement/dismissal endpoint or push in v1.
9. **Standard Error table / endpoint summary:** add all final error names/endpoint paths exactly once and remove contradictory legacy package language.

Do not wire the same operation to multiple speculative endpoint paths. Product/backend owners should choose canonical endpoint/payload once, then update mobile models/guides to byte-for-byte equivalent names and semantics.

## 9. Security, abuse prevention, and nonfunctional requirements

- Server-side entitlement/ownership enforcement is mandatory for every protected route; UI hiding is not authorization.
- Use rate limits for all mutations and exports; unlimited Pro means no business quota only. Bound concurrent export size/CPU and group invitation/member actions.
- Entitlement and group quota enforcement must be atomic under concurrency.
- Verify provider events cryptographically and deduplicate; reject replay/out-of-order events safely and reconcile.
- Validate `X-Timezone` IANA values or apply documented fallback; do not accept arbitrary offset strings for period scheduling.
- Preserve idempotency semantics for pause/resume/recovery/group invite actions.
- No public sharing URLs by default. User chooses what schedule/verse share card contains. Never include private free-text fields.
- Group defaults invite-only; implement block/report, leave/remove, host transfer and abuse response before public discovery.
- Failures must not result in unauthorized Pro access, but billing-provider outage must not delete data or prevent Free reading/active plan work.

## 10. Rollout and migration order

### Phase A — decision/schema freeze

- Finalize provider, product IDs, period/grace/refund rules, configured Free send-hour source, active pause behavior at downgrade, yearly response fields/retention range, and group host transfer/expiry policy. Recap dismissal is client-local in v1.
- Review API error naming and group/recap/entitlement paths with mobile owner; then freeze request/response examples.

### Phase B — entitlement foundation and current endpoint gating

- Purchase validation/reconciliation and entitlement read model.
- Gate archive share/export, reminder kinds/custom send hour, historical analytics.
- Enforce pause and recovery counters; keep core reads and history accessible.
- Add tests for Free, Pro, expiry, refund, unknown, cross-device restore, races, ownership, idempotent retry.

### Phase C — new backend products

- Yearly calendar analytics aggregation.
- Weekly recap in-app GET aggregate endpoint, local timezone validation, on-demand computation/cache; no scheduled push/job or dismissal persistence in v1.
- Group khatam APIs, membership/roles/invites/cap/privacy/abuse protections.
- Feature request review remains operational first; no delivery SLA API.

### Phase D — mobile/native completion and rollout

- Update Flutter model/client/BLoC/UI gates from the frozen contract.
- Implement background audio and share cards primarily in native/client, using the canonical entitlement read model.
- Roll out gradually with monitoring; compare Pro conversion and retention while guarding Free completion and reading engagement.

## 11. Acceptance and test matrix

### Entitlement/billing

- Purchase/renewal/refund/cancel/expiry/grace events are signature-verified, deduped, and reconciled.
- Restore on another device resolves the same server entitlement; client flags alone never unlock protected APIs.
- Expired/refunded/unknown entitlement gives stable documented error/state; active-plan read and archive viewing stay accessible.

### Existing feature tiers

- Free can read, use active plan, view archive, configure quiet hours, and receive opted-in daily reminder at default hour.
- Free third Smart Recovery is rejected without increment/race leak; `target_change` does not consume recovery counter.
- Free pause duration/count/total limits exactly match 3 days/2 actions/6 total shift; Pro has no product quota; Pro still cannot bypass validation/rate limit.
- Free archive list/detail work; export/share reject with their own correct error. Pro CSV headers/content/privacy and share allowlist match contract.
- Free custom `sendHour` is rejected; Free quiet hours persist. Pro custom sendHour works and effective time reflects quiet hours. Downgrade behavior matches decided contract.
- Free `/analytics` rejected for historical data; active plan progress remains available. Yearly results have 12 local calendar-month buckets and correct partial current year.

### New features/privacy

- Group host Free cannot create/manage Pro-host-only resources; Pro host can create with exactly 50 members including host; Free invited users join; 51st active member race is rejected atomically.
- Unauthorized group reads fail without leaking group existence; invite tokens expire/revoke; leave/host transfer rules tested.
- Recap accepts only a completed local week, returns explicit no-data, is in-app-only in v1, and excludes private fields; dismissal stays local to client.
- Share cards reuse only approved schedule/verse fields; no notes/reflections/reason text.
- Pro badge follows server entitlement expiration; feature-request priority copy has no delivery/SLA claim.

## 12. Paket dokumen handoff backend

Bawa dokumen berikut ke tim backend. Policy dan wire contract sengaja dipisah agar tidak ada dua daftar entitlement/API yang bersaing.

### Wajib untuk implementasi dan review

1. **`docs/backend-subscription-next-features-spec.md` (file ini)** — spesifikasi backend kanonis untuk entitlement, aturan domain, target endpoint, transaksi/quotas, privacy/security, rollout dan acceptance tests.
2. **`docs/qurafy-subscription-strategy.md`** — otoritas policy bisnis Free/Pro, limit dan benefit yang disetujui.
3. **`docs/api-contract.md`** — kontrak wire baseline sekarang, termasuk bagian berlabel TARGET yang perlu backend finalisasi/update sebelum implementasi live.

### Referensi pendukung, bukan otoritas tier atau wire schema

- `docs/qurafy-pro-next-features.md` — prioritas/status fitur dan konteks produk.
- `docs/mode-jeda.md`, `docs/smart-recovery.md`, `docs/reminders.md`, `docs/archive-khatam.md`, `docs/analytics-implementation-roadmap.md`, `docs/audio.md` — konteks client/UX existing; bila tier, endpoint, payload, atau error berbeda, gunakan policy kanonis dan api-contract yang sudah difinalisasi.
- `docs/reflections.md` dan `docs/prd-bookmarks-favorites-backend.md` — batas privasi reflection/bookmark: data pribadi tidak boleh masuk analytics monetisasi, recap, group, export atau share payload.
- `docs/prd-mvp.md` — prinsip bahwa Quran dan perjalanan khatam inti tidak dipaywall.

### Urutan handoff

1. Backend review §13 dan tutup keputusan terbuka yang mengubah schema/domain.
2. Finalisasi request/response/error target di `docs/api-contract.md` berdasarkan policy §2 dan spesifikasi backend ini.
3. Implementasi entitlement/purchase validation serta tier gates pada API existing; lalu quotas recovery/pause.
4. Implementasi API baru/changed untuk yearly analytics, entitlement snapshot, weekly recap, dan groups setelah schema disetujui.
5. Sinkronkan guide Flutter ke contract final. Jangan treat guide lama sebagai API spec.
6. Jalankan acceptance/security/privacy/concurrency tests §11 sebelum rollout.

**Single source:** strategy doc = policy; dokumen ini = backend behavior/handoff; `api-contract.md` = wire shape. Guide mobile adalah referensi consumer dan tidak override tiga sumber tersebut.

## 13. Open implementation decisions

These must be resolved before backend implementation; this spec deliberately does not invent them:

- Billing provider/store, product identifiers, pricing, currency, storefront/tax/refund disclosures, grace and billing retry policy.
- Exact default Free reminder hour source/value. Existing client sample is illustrative, not canonical server config.
- Behavior when Pro expires during an active pause beyond Free product limits.
- Final entitlement read endpoint/placement/schema versioning and policy for non-`active` states.
- Yearly analytics retention window and final aggregate fields (calendar year + timezone and 12 monthly buckets are decided).
- Whether users can opt out of the in-app recap banner; it remains in-app-only with client-local dismissal and no server dismissal endpoint in v1.
- Group target/contribution semantics, invite expiry/use count, host transfer, group close/delete and consequences when host expires. Host Pro/member Free and 50 total including host are decided.
- Whether group progress displays personal contributions and what consent controls are required.

Do not mark this document or API target sections as implemented until backend tests/deployment and mobile contract integration verify them.