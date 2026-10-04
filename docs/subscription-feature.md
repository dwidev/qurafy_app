# Mobile Implementation Roadmap: Subscription & Qurafy Pro

**Dokumen Rujukan Otoritatif:**

- `docs/core/subscription-feature-spec.md` — Spesifikasi Fungsional, Garis Merah `MR-1` s/d `MR-21`, & Matriks Free vs Pro
- `docs/core/api-contract.md` — Single source of truth seluruh kontrak request, response, dan error sentinels
- `docs/postman/qurafy-api.postman_collection.json` — Koleksi Postman lengkap untuk pengujian manual

---

## 1. Urutan Implementasi Mobile (Peta Fase)

Implementasi di Flutter dibagi menjadi **4 fase logis**. Urutan ini dirancang agar fondasi status langganan (_entitlement_) selesai lebih dulu sebelum layar-layar fitur dibangun atau digembok:

```
┌────────────────────────────────────────────────────────────────────────┐
│ Fase 1: Fondasi Entitlement & Client-Side Gate Engine                  │
│ - Model Entitlement & Integrasi GET /api/v1/me/entitlements           │
│ - EntitlementCubit / Bloc global di root aplikasi                      │
│ - Komponen UI reusable: ProBadge, ProGateModal / PaywallBottomSheet    │
│ - Error Interceptor penangkap 422 Pro Sentinels                        │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│ Fase 2: Penyesuaian Fitur Eksisting (Server-Gated Enhancements)        │
│ - Smart Recovery: kirim operation, tangani SMART_RECOVERY_LIMIT_EXCEEDED│
│ - Arsip Khatam: Gating Ekspor CSV & Share Summary (Pro action)         │
│ - Pengingat: Custom Send Hour picker & disable weekend/behind di Free  │
│ - Analytics: Kunci tab Analytics retrospektif untuk pengguna Free      │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│ Fase 3: Fitur Baru — Analytics Tahunan & Rekap Mingguan (Pro)          │
│ - Layar Yearly Analytics: 12 bucket bulan kalender & null metrics      │
│ - In-app banner Weekly Recap setiap Senin pagi (breakdown 7 hari)      │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                                    ▼
┌────────────────────────────────────────────────────────────────────────┐
│ Fase 4: Integrasi Store & Pembelian (In-App Purchase / RevenueCat)     │
│ - Integrasi Google Play Billing & Apple StoreKit                       │
│ - Layar Paywall / Katalog Paket (Bulanan, Tahunan + Trial, Lifetime)  │
│ - Alur Restore Purchases & sinkronisasi dengan GET /me/entitlements    │
└────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Fase 1: Fondasi Entitlement & Client-Side Gate Engine

### 2.1 Model Data Dart (`lib/features/subscription/data/models/entitlements_model.dart`)

Sesuai respons autoritatif `GET /api/v1/me/entitlements`:

```dart
enum SubscriptionTier { free, pro }

enum SubscriptionStatus { none, active, grace, expired, refunded, revoked }

/// Batas produk per paket (respons `limits`). `0` = tanpa batas.
class EntitlementLimits {
  final int maxDaysPerPause;
  final int maxPausesPerPlan;
  final int maxTotalShiftDays;
  final int maxRemindersPerDay;
  // ...default 5/2/10/1 sebagai jaring pengaman bila response lama belum memuatnya
}

class Entitlement {
  final SubscriptionTier tier;
  final SubscriptionStatus status;
  final DateTime? expiresAt;
  final bool cancelAtPeriodEnd;
  final List<String> features;
  final EntitlementLimits limits;

  bool get isPro => tier == SubscriptionTier.pro;

  bool hasFeature(String featureKey) => isPro && features.contains(featureKey);
}

class EntitlementsModel extends Entitlement {
  factory EntitlementsModel.fromJson(Map<String, dynamic> json) {
    return EntitlementsModel(
      tier: (json['tier'] as String?) == 'pro' ? SubscriptionTier.pro : SubscriptionTier.free,
      status: _parseStatus(json['status'] as String?),
      expiresAt: json['expiresAt'] != null ? DateTime.tryParse(json['expiresAt'] as String) : null,
      cancelAtPeriodEnd: json['cancelAtPeriodEnd'] as bool? ?? false,
      features: (json['features'] as List<dynamic>? ?? const []).map((e) => e.toString()).toList(),
      limits: _parseLimits(json['limits'] as Map<String, dynamic>?),
    );
  }

  static SubscriptionStatus _parseStatus(String? raw) {
    switch (raw) {
      case 'active': return SubscriptionStatus.active;
      case 'grace': return SubscriptionStatus.grace;
      case 'expired': return SubscriptionStatus.expired;
      case 'refunded': return SubscriptionStatus.refunded;
      case 'revoked': return SubscriptionStatus.revoked;
      default: return SubscriptionStatus.none;
    }
  }

  static const freeDefault = EntitlementsModel(
    tier: SubscriptionTier.free,
    status: SubscriptionStatus.none,
    expiresAt: null,
    cancelAtPeriodEnd: false,
    features: [],
  );
}
```

> **`limits` (§9.1.1).** Angka batas produk **tidak di-hardcode** di klien; dibaca dari response dan dipakai sebagai batas UX di sheet jeda — `0` berarti tanpa batas. Field yang hilang jatuh ke default 5/2/10/1 supaya response lama tetap aman. Sumber kebenaran tetap `pkg/entitlement/limits.go` di server.

### 2.2 Feature Keys Server (`lib/core/constants/feature_keys.dart`)

```dart
class FeatureKeys {
  static const analyticsHistory = 'analytics_history';
  static const archiveExport = 'archive_export';
  static const archiveShare = 'archive_share';
  static const reminderWeekend = 'reminder_weekend';
  static const reminderBehind = 'reminder_behind';
  static const reminderCustomSendHour = 'reminder_custom_send_hour';
  static const unlimitedPause = 'unlimited_pause';
  static const groupKhatamHost = 'group_khatam_host';
  static const weeklyRecap = 'weekly_recap';
  static const backgroundAudio = 'background_audio';
  static const shareCardStyles = 'share_card_styles';
  static const proBadge = 'pro_badge';
  static const priorityFeatureReview = 'priority_feature_review';
}
```

### 2.3 Global EntitlementCubit (`lib/features/subscription/presentation/cubit/entitlement_cubit.dart`)

- **Kapan dipanggil:**
  1. Saat aplikasi selesai login / token refresh berhasil.
  2. Saat aplikasi kembali aktif dari background (_app lifecycle resume_).
  3. Setelah proses restore purchase atau checkout paket selesai.
- **Tanggung jawab:** Menyimpan state `EntitlementsModel` aktif dan membagikannya ke seluruh tree widget via `BlocProvider`.

### 2.4 Komponen Reusable UI

1. **`ProBadge`**: Label kecil "PRO" berwarna aksen emas/hijau, muncul di profil (`proBadge`) dan di samping tombol fitur Pro.
2. **`ProGateModal` / `PaywallBottomSheet`**: BottomSheet penawaran elegan saat fitur Pro diketuk oleh pengguna Free. Dilarang menampilkan kata-kata ancaman kehilangan data (MR-21).
3. **`ProFeatureWrapper`**: Widget pembungkus untuk mematikan interaksi atau menampilkan ikon gembok jika `entitlement.hasFeature(key)` bernilai false.

### 2.5 Error Interceptor (Dio / Http Client)

Tangkap error HTTP 422 khusus Pro sentinels secara terpusat:

- `ANALYTICS_PRO_REQUIRED`
- `ARCHIVE_EXPORT_PRO_REQUIRED`
- `ARCHIVE_SHARE_PRO_REQUIRED`
- `REMINDER_CUSTOM_SEND_HOUR_PRO_REQUIRED`
- `WEEKLY_RECAP_PRO_REQUIRED`
- `GROUP_KHATAM_HOST_PRO_REQUIRED`

Aksi: Picu event global untuk memunculkan `PaywallBottomSheet` dengan konteks pesan yang sesuai, tanpa meng-crash UI atau memicu dialog error teknis yang membingungkan pengguna.

---

## 3. Fase 2: Penyesuaian Fitur Eksisting

### 3.1 Smart Recovery vs Target Change (`POST /plans/:id/regenerate`)

1. **Payload Request Baru:**
   - Wajib menambahkan field `operation`:
     ```json
     {
       "targetDate": "2026-10-20",
       "operation": "smart_recovery" // atau "target_change"
     }
     ```
   - **Tombol "Atur Ulang Jadwal Terlewat" (Recovery):** Kirim `operation: "smart_recovery"`.
   - **Tombol "Ubah Target Tanggal" di Pengaturan Plan:** Kirim `operation: "target_change"`.
2. **Error `SMART_RECOVERY_LIMIT_EXCEEDED`:** **Sudah tidak berlaku.** Smart Recovery kini gratis tanpa kuota untuk semua paket (`api-contract.md` §3.6); endpoint regenerate hanya mengembalikan `400 INVALID_REQUEST` untuk payload salah. Tidak ada dialog kuota maupun penawaran Pro di alur ini.

### 3.2 Arsip Khatam (`/tracker/khatam/plans/archive`)

1. **List & Detail:** Tetap gratis selamanya, tanpa lock (`GET /plans?status=completed` dan `GET /plans/:id/archive`).
2. **Ekspor CSV (`GET /plans/archive/export`):**
   - Beri ikon Pro pada tombol "Ekspor CSV".
   - Jika Free memencet tombol, buka `ProGateModal`. Jika lolos ke server dan mendapat `422 ARCHIVE_EXPORT_PRO_REQUIRED`, buka bottomsheet paywall.
3. **Bagikan Pencapaian (`GET /plans/:id/archive/share`):**
   - Hanya panggil endpoint jika user Pro (`hasFeature(FeatureKeys.archiveShare)`).
   - Tampilkan kartu share sheet visual menggunakan payload ringkasan dari server.

### 3.3 Pengingat Harian (`/reminders`)

1. **Custom Send Hour:**
   - Ambil `sendHourIsCustom` dari `GET /api/v1/reminders`.
   - Di pengaturan jam kirim: Jika pengguna Free, beri penanda bahwa jam default server (misal 20:00) yang digunakan. Mengubah jam kirim memicu dialog penawaran Pro.
2. **Jenis Pengingat (`weekend` & `behind`):**
   - Cek `availableInTier` atau `requiresPro` pada daftar `kinds`.
   - Kunci switch toggle pengingat weekend dan behind bagi user Free.
3. **Jam Tenang (`quietHours`):**
   - Tetap terbuka untuk semua pengguna (Free & Pro).

### 3.4 Retrospektif Analytics (`GET /api/v1/analytics`)

1. **Dashboard Home (Active Plan Progress):** Tetap terbuka penuh untuk Free (`/plans/active` dan `/overview`).
2. **Tab Riwayat & Statistik:**
   - Jika Free: Jangan biarkan layar kosong karena error 422. Tampilkan ilustrasi pratinjau statistik dengan banner edukasi Pro (_Paywall Placeholder View_).
   - Jika Pro: Muat data dari `GET /api/v1/analytics`.

---

## 4. Fase 3: Fitur Baru — Analytics Tahunan & Rekap Mingguan

### 4.1 Analytics Tahunan Kalender (`GET /api/v1/analytics/yearly?year=YYYY`)

1. **Header Wajib:** Kirim `X-Timezone` (IANA format, misal `Asia/Jakarta`).
2. **Parameter:** `year` (integer, default tahun berjalan). Sediakan pemilih tahun (misal: 2026, 2025). Jangan izinkan memilih tahun depan di UI.
3. **Model Parsing:**
   - Respons memiliki `totals` dan array `months` tepat **12 elemen** (Januari s/d Desember).
   - **Penting:** Untuk bulan dengan `isAvailable == false`, nilai metrik adalah `null`. Tampilkan kartu bulan tersebut dengan status abu-abu/belum berjalan (_upcoming_), **jangan anggap sebagai hari terlewat / nol pencapaian**.

### 4.2 Weekly Recap In-App Banner (`GET /api/v1/recaps/weekly?weekStart=YYYY-MM-DD`)

1. **Waktu Panggil:**
   - Dipanggil saat user membuka aplikasi pada hari Senin (waktu lokal), jika pengguna memiliki status Pro (`hasFeature(FeatureKeys.weeklyRecap)`).
2. **Parameter:** `weekStart` wajib hari Senin (misal: `2026-09-28`).
3. **Logika Tampilan:**
   - Jika `isEmpty == true`: Tampilkan banner ramah bahwa pekan lalu belum ada catatan bacaan.
   - Jika data terisi: Tampilkan kartu ringkasan 7 hari dengan status harian:
     - `completed`: Ikon ceklis hijau (ada durasi / halaman dibaca).
     - `paused`: Ikon jeda kuning/biru (berada dalam jendela pause — bukan kegagalan).
     - `missed`: Ikon silang / abu-abu (terlewat tanpa bacaan dan tanpa pause).
     - `today` / `upcoming`: Untuk minggu berjalan parsial.
4. **State Dismiss:** Simpan tanggal `weekStart` yang sudah dilihat di lokal (_SharedPreferences_) agar banner tidak terus-menerus muncul mengganggu di hari yang sama.

---

## 5. Fase 4: Integrasi Store & Pembelian

### 5.1 Katalog Paket & Pricing

Tampilkan 3 opsi paket sesuai spesifikasi:

| Paket                          | Harga Rekomendasi                 | Copy Pendukung                                                          |
| ------------------------------ | --------------------------------- | ----------------------------------------------------------------------- |
| **Tahunan (Best Value)**       | Rp199.000 / tahun (~Rp16.600/bln) | **Penawaran Utama**. Disertai uji coba gratis 7 hari. Diskon 43%.       |
| **Bulanan**                    | Rp29.000 / bulan                  | Fleksibel, batalkan kapan saja.                                         |
| **Lifetime (Anggota Pendiri)** | Rp699.000 sekali bayar            | Kuota terbatas (2.000 pertama). Badge khusus Anggota Pendiri selamanya. |

### 5.2 Alur Pembelian & Sinkronisasi

```
[User Ketuk Beli di Paywall]
              │
              ▼
[In-App Purchase Native (Play Billing / StoreKit)]
              │
              ├────────── Gagal / Batal ──▶ [Tutup Modal, Kembalikan UI]
              │
              ▼
[Transaksi Berhasil di Store]
              │
              ▼
[Store Kirim Receipt / Webhook ke Backend Qurafy]
              │
              ▼
[Mobile panggil await entitlementCubit.refresh()]
              │
              ▼
[GET /api/v1/me/entitlements]
              │
              ▼
[State Berubah Menjadi Pro -> Buka Akses Fitur Seketika]
```

### 5.3 Tombol "Pulihkan Pembelian" (Restore Purchases)

Wajib disediakan di layar paywall dan pengaturan akun (persyaratan App Store Review):

- Memanggil `restorePurchases()` dari library IAP.
- Setelah receipt diverifikasi toko, panggil `GET /api/v1/me/entitlements` untuk memperbarui hak akses pengguna.

---

## 6. Daftar Pantangan Mobile (Garis Merah MR)

1. **Dilarang Mengunci Mushaf:** Teks Al-Qur'an, terjemahan, dan audio seluruh qari tidak boleh diberi badge Pro atau dihalangi paywall.
2. **Dilarang Menghapus Cache Catatan:** Jika masa Pro berakhir, data catatan/tadabbur lama tetap wajib dapat dibaca.
3. **Dilarang Merusak Active Plan Saat Downgrade:** Plan yang sedang jeda (pause) tetap berjalan sampai tanggal `pausedUntil` selesai, tidak boleh di-resume paksa oleh client.
4. **Dilarang Membandingkan di UI Rekap:** Rekap mingguan hanya menampilkan metrik personal pengguna, tanpa membandingkan dengan rata-rata pengguna lain atau leaderboards.
