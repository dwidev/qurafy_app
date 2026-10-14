# Mobile Implementation Guide: Smart Recovery — Free vs Pro

> **⚠️ SUPERSEDED (2026-09-28).** Dokumen ini **tidak lagi berlaku**. Keputusan
> produk terbaru: **Smart Recovery dibuka untuk semua paket tanpa kuota** (tidak
> ada gating Free/Pro). `docs/api-contract.md` §3.6 sudah mencerminkan ini —
> `operation` tetap wajib, tetapi `422 SMART_RECOVERY_LIMIT_EXCEEDED` dan feature
> `unlimited_recovery` **dihapus**. Kuota jeda juga naik: Free = 5 hari/jeda,
> 2x/rencana, total 10 hari (§3.13). Lihat
> `docs/smart-recovery-free-vs-pro-roadmap.md` untuk status implementasi terkini.
> Isi di bawah disimpan sebagai catatan historis.

Dokumen ini memandu implementasi **Smart Recovery** di aplikasi Qurafy (Flutter) dengan penekanan pada **pembedaan paket Gratis vs Pro**. Melengkapi `docs/smart-recovery.md` (alur dasar missed schedule & lock) dengan tiga hal yang belum ada di dokumen lama: field `operation` yang wajib, penanganan error `SMART_RECOVERY_LIMIT_EXCEEDED`, dan gating berbasis feature flag dari `GET /api/v1/me/entitlements`.

Rujukan kontrak: `docs/core/api-contract.md` §3.6 & §9.1.1. Rujukan aturan bisnis: `docs/core/subscription-feature-spec.md` §2, §3.1, §5, §10.2.

Backend sudah selesai dan teruji (`internal/khatam/usecase/regenerate.go`). Yang dibutuhkan dari sisi mobile: kirim `operation` yang benar, baca feature flag `unlimited_recovery`, dan tangani penolakan kuota dengan tenang.

---

## 1. Konsep Utama

Smart Recovery adalah **satu endpoint, dua operasi**. Server membedakan paket hanya di satu titik: kuota rolling 7 hari yang berlaku untuk Gratis saja.

| Aspek                               | Paket Gratis                                                 | Paket Pro                         |
| ----------------------------------- | ------------------------------------------------------------ | --------------------------------- |
| Kuota Smart Recovery                | 1x per rolling 7 hari kalender, per plan                     | Tanpa kuota produk (_unmetered_)  |
| Penolakan ke-2 dalam 7 hari         | `422 SMART_RECOVERY_LIMIT_EXCEEDED` + `data.nextAvailableAt` | Tidak pernah ditolak karena kuota |
| Counter `smartRecoveryCount`        | Naik (dipakai sebagai kuota)                                 | Naik (hanya untuk telemetri)      |
| `target_change` (ubah target biasa) | Bebas, tidak memakai kuota                                   | Bebas, tidak memakai kuota        |
| Penegakan                           | **Selalu di server**                                         | **Selalu di server**              |

Poin penting untuk mobile:

1. **Feature flag hanya mengatur tampilan, bukan pengaman.** Penegakan kuota selalu di server. Flag `unlimited_recovery` dipakai untuk memilih UI, bukan untuk memutuskan boleh/tidaknya request.
2. **`operation` wajib.** Request tanpa `operation` ditolak `400 INVALID_REQUEST`. Ini penyebab umum kegagalan di mobile yang masih memakai payload lama.
3. **Momen missed bukan momen jualan.** Saat pengguna Gratis ditolak kuota, mereka sedang dalam kondisi jadwal terlewat — dilarang menawarkan Pro/upgrade di titik ini (`subscription-feature-spec.md` §10.2).

### User flow

```
[Plan Detail / Dashboard: hasMissedSchedule == true]
        │
        ▼
[Bottom sheet Smart Recovery]
  - tampilkan sisa ayat & posisi aktual terakhir
  - pilih targetDate (Opsi A undur tanggal / Opsi B target tetap)
  - JIKA Gratis: tampilkan info kuota "1x per 7 hari"
  - JIKA Pro: sembunyikan info kuota (unmetered)
        │
        ▼
POST /plans/:id/regenerate  { targetDate, operation: "smart_recovery" }
        │
   ┌────┴──────────────────────────────┐
   │ 422 SMART_RECOVERY_LIMIT_EXCEEDED │──YES──▶ [Pesan tenang + nextAvailableAt]
   └────┬──────────────────────────────┘         TANPA CTA upgrade (§10.2)
        │ 200
        ▼
[Refresh: hasMissedSchedule -> false, isLocked -> false]
  snackbar "Jadwal berhasil disesuaikan!"
```

---

## 2. Membaca Paket Pengguna

### 2.1 Sumber: `GET /api/v1/me/entitlements`

Endpoint ini adalah **satu-satunya** sumber kebenaran untuk memutuskan tampilan Free vs Pro. Jangan pakai `tier` langsung dari response lain, dan jangan menebak dari ada/tidaknya error.

```http
GET /api/v1/me/entitlements
Authorization: Bearer <token>
X-App-Key: <key>
X-App-Secret: <secret>
```

Response `200 OK` untuk Pro:

```json
{
  "tier": "pro",
  "status": "active",
  "expiresAt": "2027-01-01T00:00:00Z",
  "cancelAtPeriodEnd": false,
  "features": [
    "analytics_history",
    "archive_export",
    "archive_share",
    "reminder_weekend",
    "reminder_behind",
    "reminder_custom_send_hour",
    "unlimited_pause",
    "unlimited_recovery",
    "group_khatam_host",
    "weekly_recap",
    "background_audio",
    "share_card_styles",
    "pro_badge",
    "priority_feature_review"
  ]
}
```

Response untuk Gratis: `tier` bernilai `"free"`, `status` bernilai `"none"`, dan `features` adalah array kosong.

### 2.2 Baca `features`, bukan `tier`

Kontrak (`api-contract.md` §9.1.1) menyatakan `features` berisi daftar feature key yang **aktif**, dan itulah yang dibaca klien — bukan `tier` — supaya penambahan kemampuan baru tidak memerlukan perubahan klien.

```dart
class Entitlements {
  final String tier; // "free" | "pro" — jangan dipakai untuk gating
  final String status;
  final DateTime? expiresAt;
  final bool cancelAtPeriodEnd;
  final Set<String> features;

  Entitlements({
    required this.tier,
    required this.status,
    this.expiresAt,
    required this.cancelAtPeriodEnd,
    required this.features,
  });

  factory Entitlements.fromJson(Map<String, dynamic> json) {
    return Entitlements(
      tier: json['tier'] as String? ?? 'free',
      status: json['status'] as String? ?? 'none',
      expiresAt: json['expiresAt'] != null
          ? DateTime.parse(json['expiresAt'] as String)
          : null,
      cancelAtPeriodEnd: json['cancelAtPeriodEnd'] as bool? ?? false,
      features: Set<String>.from(
        (json['features'] as List<dynamic>? ?? const []).cast<String>(),
      ),
    );
  }

  /// Satu-satunya cara memutuskan tampilan Smart Recovery Free vs Pro.
  bool get hasUnlimitedRecovery => features.contains('unlimited_recovery');

  /// Selalu sediakan fallback aman: apa pun yang salah, anggap Gratis.
  static const Entitlements freeFallback = Entitlements(
    tier: 'free',
    status: 'none',
    expiresAt: null,
    cancelAtPeriodEnd: false,
    features: {},
  );
}
```

**Aturan fallback (wajib):** bila `GET /me/entitlements` gagal, belum dimuat, atau `features` kosong/pincang, gunakan `hasUnlimitedRecovery == false`. Salah menganggap Gratis hanya menyembunyikan info kuota Pro; salah menganggap Pro bisa membuat pengguna Gratis menekan tombol yang ditolak server. Selalu condong ke sisi aman.

### 2.3 Kapan mengambil entitlements

- Saat aplikasi dibuka dan sesi login selesai.
- Setelah kembali dari App Store / Play Store setelah pembelian atau pemulihan pembelian.
- Setelah `GET /me/entitlements` terakhir umurnya melewati ambang cache internal (mis. per sesi), atau saat pertama kali membuka layar Smart Recovery.
- **Selalu** segarkan state tampilan setelah request regenerate ditolak dengan `SMART_RECOVERY_LIMIT_EXCEEDED` — ini indikasi kuat cache entitlement di perangkat sudah basi (pengguna baru downgrade) atau kuota memang sudah terpakai.

---

## 3. Integrasi API

### 3.1 Melakukan Smart Recovery

```http
POST /api/v1/tracker/khatam/plans/{planId}/regenerate
Content-Type: application/json
```

```json
{
  "targetDate": "2026-10-15",
  "operation": "smart_recovery"
}
```

- `targetDate`: format **`YYYY-MM-DD` saja**. Jangan kirim ISO8601 dengan jam (`2026-10-15T00:00:00Z`) — server menolaknya sebagai format salah (`400 INVALID_REQUEST`).
- `operation`: **wajib**. Nilai sah: `"smart_recovery"` atau `"target_change"`.
  - `"smart_recovery"`: dipakai saat membuka gembok karena jadwal terlewat. Inilah yang **memakai kuota** pada paket Gratis.
  - `"target_change"`: dipakai saat pengguna mengubah target tanggal sebagai keputusan biasa (bukan karena missed). **Tidak** memakai kuota Smart Recovery.

> Dokumen lama (`mobile-implementation-smart-recovery.md` §3.2) menampilkan payload **tanpa** `operation`. Itu sudah tidak berlaku — payload tanpa `operation` selalu ditolak `400`. Selalu sertakan `operation`.

### 3.2 Kapan mengirim `smart_recovery` vs `target_change`

| Konteks di UI                                                        | `operation`      | Memakai kuota Gratis? |
| -------------------------------------------------------------------- | ---------------- | --------------------- |
| Tombol "Atur Ulang Jadwal" pada banner/modal missed schedule         | `smart_recovery` | Ya                    |
| Menyetujui dialog "Jadwal Terlewat Ditemukan" (tombol baca terkunci) | `smart_recovery` | Ya                    |
| Edit target tanggal dari Plan Detail (tanpa missed)                  | `target_change`  | Tidak                 |

Jangan gunakan `target_change` untuk mem-bypass kuota saat membuka gembok missed — itu melanggar aturan produk, dan server tetap memperlakukan pembukaan gembok sebagai pemulihan jadwal. Pembukaan gembok dari kondisi missed **wajib** `smart_recovery`.

### 3.3 Response `200 OK`

Sama seperti kontrak regenerate: `plan` (dengan `smartRecoveryCount`, `lastSmartRecoveryAt`, `lastRegeneratedAt`) dan `schedules` baru.

```json
{
  "code": "200",
  "message": "success",
  "data": {
    "plan": {
      "id": "f8c3b2a1-1234-5678-90ab-cdef12345678",
      "targetDate": "2026-10-15T00:00:00Z",
      "lastRegeneratedAt": "2026-09-15T09:12:00Z",
      "smartRecoveryCount": 2,
      "lastSmartRecoveryAt": "2026-09-15T09:12:00Z"
    },
    "schedules": []
  }
}
```

Catatan: pada backend saat ini `smartRecoveryCount` dikirim untuk **semua** paket (Free dan Pro), bukan hanya Free. Jangan menganggap kehadiran field ini berarti pengguna Gratis.

Setelah sukses, minimum yang harus disegarkan: `GET /plans/active` (atau `/overview`), daftar `schedules`, dan `today`.

### 3.4 Error yang mungkin diterima

| HTTP  | Code                            | Arti untuk UI                                                                                                                                           |
| ----- | ------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `400` | `INVALID_REQUEST`               | Body bukan JSON valid, `targetDate` bukan `YYYY-MM-DD`, atau `operation` hilang/tidak dikenal. Periksa payload — ini bug klien, bukan kondisi pengguna. |
| `404` | `KHATAM_PLAN_NOT_FOUND`         | Plan tidak ada atau bukan milik user.                                                                                                                   |
| `422` | `SMART_RECOVERY_LIMIT_EXCEEDED` | Pengguna **Gratis** meminta Smart Recovery dalam kurun 7 hari dari pemakaian terakhir pada plan yang sama. Membawa `data.nextAvailableAt`.              |

### 3.5 Penanganan `SMART_RECOVERY_LIMIT_EXCEEDED`

Response error 422 membawa struktur (lihat `api-contract.md` §10):

```json
{
  "code": "SMART_RECOVERY_LIMIT_EXCEEDED",
  "message": "smart recovery is available once per 7 rolling days on free tier",
  "data": {
    "nextAvailableAt": "2026-09-22T09:12:00Z"
  }
}
```

Perilaku yang benar di mobile:

1. Tangkap `422` dengan `code == "SMART_RECOVERY_LIMIT_EXCEEDED"`.
2. Baca `data.nextAvailableAt` (RFC3339 UTC).
3. Tutup state loading; **jangan** hapus perubahan yang belum dikirim (form targetDate tetap terisi).
4. Tampilkan pesan tenang yang menyebut tanggalnya, mis.:

   > "Smart Recovery pada paket Gratis bisa dipakai sekali per 7 hari. Kamu bisa menyesuaikan jadwal lagi setelah 22 Sep 2026."

5. **Jangan** arahkan ke halaman langganan / paywall. Lihat §6.
6. Segarkan entitlements (§2.3) untuk memastikan tampilan Free vs Pro akurat.

Field `nextAvailableAt` **hanya** ada di response error. Untuk menampilkan "kapan recovery berikutnya tersedia" **sebelum** pengguna menekan tombol, hitung dari `plan.lastSmartRecoveryAt` (§5.2).

---

## 4. Lapisan Data di Mobile

```dart
enum RegenerateOperation {
  smartRecovery('smart_recovery'),
  targetChange('target_change');

  const RegenerateOperation(this.wire);
  final String wire;
}

class RegenerateResult {
  final KhatamPlan plan;
  final List<PlanSchedule> schedules;

  RegenerateResult({required this.plan, required this.schedules});
}

abstract class KhatamRepository {
  Future<RegenerateResult> regenerate({
    required String planId,
    required DateTime targetDate,
    required RegenerateOperation operation,
  });
}
```

Implementasi Dio:

```dart
@override
Future<RegenerateResult> regenerate({
  required String planId,
  required DateTime targetDate,
  required RegenerateOperation operation,
}) async {
  final response = await _dio.post(
    '/api/v1/tracker/khatam/plans/$planId/regenerate',
    data: {
      'targetDate': _dateOnly(targetDate), // YYYY-MM-DD, tanpa jam
      'operation': operation.wire,
    },
  );

  final data = response.data['data'] as Map<String, dynamic>;
  return RegenerateResult(
    plan: KhatamPlan.fromJson(data['plan'] as Map<String, dynamic>),
    schedules: (data['schedules'] as List<dynamic>? ?? const [])
        .map((e) => PlanSchedule.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

String _dateOnly(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';
```

Petakan error ke tipe domain supaya UI tidak mengurai JSON mentah:

```dart
class SmartRecoveryLimitReached implements Exception {
  final DateTime nextAvailableAt;
  SmartRecoveryLimitReached(this.nextAvailableAt);
}

// Di interceptor / catch DioException:
if (e.response?.statusCode == 422 &&
    e.response?.data?['code'] == 'SMART_RECOVERY_LIMIT_EXCEEDED') {
  final raw = e.response!.data['data']?['nextAvailableAt'] as String?;
  throw SmartRecoveryLimitReached(
    raw != null ? DateTime.parse(raw) : DateTime.now(),
  );
}
```

---

## 5. UI: Membedakan Gratis vs Pro

### 5.1 Aturan tampilan

| Elemen                                              | Paket Gratis      | Paket Pro                                |
| --------------------------------------------------- | ----------------- | ---------------------------------------- |
| Info kuota di bottom sheet ("sisa X, reset Y hari") | Tampilkan         | **Sembunyikan**                          |
| Tombol "Atur Ulang Jadwal" pada banner missed       | Tampilkan         | Tampilkan                                |
| Siap menangani `422 SMART_RECOVERY_LIMIT_EXCEEDED`  | Wajib             | Tetap wajib (jaring pengaman cache basi) |
| CTA upgrade setelah penolakan kuota                 | **Dilarang** (§6) | Tidak relevan                            |

```dart
Widget buildRecoverySheet(Entitlements ent) {
  final isUnlimited = ent.hasUnlimitedRecovery;

  return Column(
    children: [
      // ... pilihan targetDate (Opsi A / Opsi B), sisa ayat, posisi terakhir
      if (!isUnlimited) const RecoveryQuotaHint(), // hanya Gratis
      // ... tombol konfirmasi
    ],
  );
}
```

### 5.2 Info kuota untuk Gratis (dihitung dari plan)

`/me/entitlements` tidak memuat sisa kuota. Sisa kuota **dihitung dari `plan.lastSmartRecoveryAt` + 7 hari** (window sama dengan server).

```dart
const _recoveryWindow = Duration(days: 7);

/// Kapan Smart Recovery Gratis berikutnya tersedia; null jika sudah tersedia.
DateTime? nextRecoveryAvailableAt(KhatamPlan plan) {
  final last = plan.lastSmartRecoveryAt;
  if (last == null) return null; // belum pernah → tersedia sekarang
  final next = last.toUtc().add(_recoveryWindow);
  return next.isAfter(DateTime.now().toUtc()) ? next : null;
}
```

Tampilkan informasinya dengan nada netral, mis. saat masih terkunci kuota:

> "Smart Recovery paket Gratis bisa dipakai lagi setelah 22 Sep 2026."

Saat sudah tersedia, jangan tampilkan apa-apa (hilangkan noise). Jangan menampilkan hitungan mundur yang menakut-nakuti (`subscription-feature-spec.md` §10.3 poin 4).

### 5.3 Setelah penolakan kuota

```
┌─────────────────────────────────────────────┐
│  Smart Recovery belum tersedia              │
│                                             │
│  Paket Gratis bisa menyesuaikan jadwal      │
│  sekali per 7 hari. Kamu bisa melakukannya  │
│  lagi setelah 22 Sep 2026.                  │
│                                             │
│                        [ Mengerti ]         │
└─────────────────────────────────────────────┘
```

- Tanpa tombol upgrade, tanpa banner Pro, tanpa harga (`§6`).
- Satu tindakan saja: tutup. Jangan tampilkan retry yang pasti gagal.

---

## 6. ⚠️ Larangan: Jangan Tawarkan Pro saat Momen Missed

`docs/core/subscription-feature-spec.md` §10.2 menetapkan:

> **Dilarang menawarkan langganan saat pengguna sedang menjalani hari terlewat (_missed_)**, saat pengguna baru saja menjeda rencananya, atau saat pengguna sedang membuka catatan dan refleksinya.

Kasus `SMART_RECOVERY_LIMIT_EXCEEDED` **selalu** terjadi pada momen yang dilarang: pengguna Gratis sedang menghadapi jadwal terlewat dan belum bisa pulih. Karena itu, di seluruh alur Smart Recovery:

- **Tidak boleh** ada paywall, banner upgrade, atau ajakan berlangganan.
- **Tidak boleh** mengubah pesan penolakan menjadi "upgrade untuk unlimited recovery".
- Pesan penolakan cukup tenang, menyebut kapan kuota kembali, dan memberi kendali penuh ke pengguna.
- Feature flag `unlimited_recovery` **boleh** dipakai untuk menyembunyikan info kuota bagi Pro, tetapi **tidak boleh** dipakai untuk memunculkan ajakan upgrade bagi Gratis.

Ini bukan sekadar soal UX — melanggar §10.2 adalah pelanggaran aturan produk yang otoritatif.

### 6.1 Momen yang diizinkan untuk menawarkan Pro

Baru boleh menawarkan setelah pengguna **berhasil** pulih dan kembali normal, misalnya setelah menyelesaikan target hariannya (`§10.1`). Bukan di tengah alur recovery, bukan di dalam modal yang sama dengan penolakan kuota.

---

## 7. Kasus Tepi

| Kasus                                                        | Perilaku yang benar di mobile                                                             |
| ------------------------------------------------------------ | ----------------------------------------------------------------------------------------- |
| Payload tanpa `operation`                                    | Ditolak `400 INVALID_REQUEST`. Selalu sertakan `operation`.                               |
| `targetDate` dikirim ISO8601 penuh                           | Ditolak `400`. Kirim `YYYY-MM-DD` saja.                                                   |
| Cache entitlements mengatakan Pro, tapi server menolak `422` | Pengguna baru downgrade. Tampilkan penanganan kuota Gratis (§3.5), segarkan entitlements. |
| Cache entitlements gagal dimuat                              | Default ke Gratis (§2.2); tetap tangani `422` karena flag bukan pengaman.                 |
| Pengguna Pro menekan recovery berkali-kali                   | Server tidak menolak; counter tetap naik untuk telemetri. Jangan tampilkan info kuota.    |
| Double-tap tombol konfirmasi                                 | Nonaktifkan tombol selama request berjalan.                                               |
| Penolakan kuota saat bottom sheet masih terbuka              | Jangan tutup form; tampilkan pesan dan biarkan targetDate tetap terisi.                   |
| `smartRecoveryCount > 0` pada pengguna Pro                   | Normal (telemetri). Jangan dipakai untuk menghitung sisa kuota Pro.                       |
| `lastSmartRecoveryAt` null                                   | Belum pernah recovery → kuota tersedia. Jangan tampilkan info kuota.                      |

---

## 8. Checklist QA Mobile

- [ ] Request regenerate **selalu** memuat `operation` (`smart_recovery` atau `target_change`).
- [ ] Pembukaan gembok dari kondisi missed mengirim `smart_recovery`, bukan `target_change`.
- [ ] Ubah target biasa (tanpa missed) mengirim `target_change` dan **tidak** memakai kuota.
- [ ] `targetDate` terkirim sebagai `YYYY-MM-DD` tanpa komponen jam.
- [ ] Pengguna Pro: info kuota "1x per 7 hari" **tidak** muncul.
- [ ] Pengguna Gratis: info kuota muncul saat masih terkunci, hilang saat sudah tersedia.
- [ ] Pengguna Gratis yang recovery ke-2 dalam 7 hari menerima pesan tenang + tanggal `nextAvailableAt`.
- [ ] Pesan penolakan **tidak** menyertakan paywall, harga, atau ajakan upgrade.
- [ ] Setelah `422`, entitlements disegarkan; tampilan Free/Pro akurat.
- [ ] Setelah sukses: snackbar sukses, `hasMissedSchedule -> false`, tombol baca terbuka.
- [ ] Setelah sukses: plan aktif, schedules, dan today disegarkan.
- [ ] Gagal memuat entitlements → UI default Gratis, alur tetap berjalan.
- [ ] Tidak ada teks yang menyalahkan pengguna pada seluruh alur.

---

## 9. Di Luar Cakupan Versi Ini

- **Expose sisa kuota eksplisit dari server.** Saat ini sisa kuota dihitung klien dari `plan.lastSmartRecoveryAt`. Bila backend kelak menambah field kuota terstruktur di response sukses, mobile dapat beralih ke nilai server.
- **Calendar-week reset.** Window saat ini rolling 7 hari, bukan reset mingguan kalender (`internal/khatam/usecase/regenerate.go`).
- **Telemetri Smart Recovery di analytics.** Belum dibahas di dokumen ini.
