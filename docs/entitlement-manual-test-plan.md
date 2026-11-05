# Test Manual: Status PRO/FREE

**Tujuan:** memverifikasi klien mengetahui status Pro/Free dengan benar, menghemat request, dan tidak pernah membocorkan status antar akun.
**Rujukan:** `docs/entitlement-approach.md`.
**Prasyarat:** build dengan logging aktif (lihat §A), dua akun uji (satu Pro, satu Free), akses ke admin grant/revoke di backend.

---

## A. Persiapan

### A.1 Akun uji

| Kode | Jenis | Cara menyiapkan |
| --- | --- | --- |
| `PRO-A` | Pro aktif, `expiresAt` jauh (> 30 hari) | admin grant 60 hari |
| `PRO-B` | Pro aktif, `expiresAt` dekat (< 3 hari) | admin grant 2 hari |
| `FREE-A` | Free murni | akun baru |
| `FREE-B` | Free (bekas Pro yang di-revoke) | grant PRO-A lalu revoke |

Catat `userId` masing-masing — dibutuhkan untuk memeriksa isi cache.

### A.2 Alat bantu

- **Log jaringan:** Flutter DevTools → Network, atau `flutter run --verbose`. Yang dicari: `GET /api/v1/me/entitlements`.
- **Isi `SharedPreferences`:** Android `adb shell run-as <package> cat /data/data/<package>/shared_prefs/FlutterSharedPreferences.xml`; iOS lihat file plist di container aplikasi. Kunci yang dicari: `entitlements_cache_<userId>`.
- **Kontrol jam perangkat:** setelan tanggal/waktu manual (jangan otomatis).

### A.3 Cara membaca hasil

Setiap kasus punya **Hasil yang diharapkan**. Jika berbeda, itu temuan — catat nomor kasusnya.

---

## B. Login & Cache Awal

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| B1 | Fresh install. Login `FREE-A`. | **1×** `GET /me/entitlements`. UI menampilkan Free. Cache `entitlements_cache_<FREE-A>` tercipta. |
| B2 | Force stop. Buka lagi (masih `FREE-A`). | **0×** request entitlement. Langsung Free. |
| B3 | Logout. Login `PRO-A`. | **1×** request. UI menampilkan Pro. Cache `PRO-A` tercipta, `FREE-A` **hilang**. |
| B4 | Force stop. Buka lagi (`PRO-A`). | **0×** request. Langsung Pro, **tanpa kedip Free**. |
| B5 | Periksa isi cache `PRO-A`. | Ada `cachedAt`, `tier: "pro"`, `status: "active"`, `expiresAt`, `features`, `limits`. **Tidak ada** token/email. |

---

## C. TTL & Kedaluwarsa

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| C1 | Login `PRO-B` (expires < 3 hari). Periksa `cachedAt`. | Cache dibuat. TTL efektif = `expiresAt` (lebih pendek dari 7 hari). |
| C2 | Login `PRO-A` (expires > 30 hari). | TTL efektif = **7 hari** sejak `cachedAt`, bukan 30 hari. |
| C3 | Login `PRO-A`. Majukan jam perangkat 8 hari. Buka app. | Cache dianggap basi → **1×** request. |
| C4 | Login `PRO-A`. Majukan jam melewati `expiresAt`. Buka app **dalam keadaan offline**. | UI **turun ke Free**. Tidak menampilkan Pro. |
| C5 | Keadaan C4, matikan mode pesawat, buka app. | Server ditanya; hasil server yang dipakai. |

> **C4 adalah kasus paling penting.** Ini menutup celah "Pro abadi di perangkat yang tidak pernah bisa menghubungi server".

---

## D. Hemat Request (Inti Perubahan)

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| D1 | Login `PRO-A`, tunggu settle. Buka-tutup layar 5×. | **0×** request setelah login. |
| D2 | Tekan Home lalu buka app (resumed) 5× dalam 2 menit. | **0×** request — cache masih segar. |
| D3 | Tekan Home lalu buka app 20× berturut-turut. | **0×** request. Tidak ada badai request. |
| D4 | Login `FREE-A`. Buka-tutup app 5×. | **0×** request setelah login. |
| D5 | Login di perangkat **tanpa jaringan** (fresh install, pesawat aktif, paksa login via cache sesi). Lalu buka-tutup app 5× dalam 2 menit. | Maksimal **1×** percobaan request. Tidak menembak server tiap `resumed`. |
| D6 | Layar Langganan → tekan tombol coba-lagi. | **1×** request (memang diminta eksplisit). |

---

## E. Ganti Akun (Bug yang Baru Diperbaiki)

> Ini skenario `422` yang dilaporkan. **Wajib** diuji semua.

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| E1 | Login `PRO-A`. **Logout**. Login `FREE-A` — **tanpa** force stop. | UI Free. Cache `PRO-A` hilang. **Tidak ada** request Pro yang ditolak `422`. |
| E2 | Ulangi E1, lalu langsung buka **Analytics**. | Muncul paywall/overlay, **tanpa** `GET /analytics` yang dibalas `422`. |
| E3 | Ulangi E1, lalu langsung buka layar **Weekly Recap** (kalau ada jalur notifikasi). | Tidak ada request `/recaps/weekly` untuk akun Free. |
| E4 | Login `PRO-A`. **Force stop saat Pro aktif**. Buang cache akun via ganti akun manual (hapus file prefs `PRO-A`), login `FREE-A`. | Free. Cache akun lain dibuang oleh `start()`. |
| E5 | Login `PRO-A` → logout → login `PRO-A` lagi. | **1×** request saat login kedua (cache dihapus saat logout). |
| E6 | Login `PRO-A` → logout → login `FREE-A` → logout → login `PRO-A`. | Tidak ada cache yang saling bocor; setiap login menampilkan tier akun yang benar. |
| E7 | Login `PRO-A`. Pergi ke **Settings** (bukan Home). Logout dari sana. Login `FREE-A`. | UI Free. Cache `PRO-A` terhapus. Lihat catatan di bawah. |

> **E1 adalah regresi utama.** Sebelum perbaikan, `EntitlementListener` melewatkan logout karena `AuthBloc` melewati `AuthLoading`, sehingga state Pro bertahan dan memicu `422`.

> **Catatan untuk E7.** `EntitlementListener` hanya terpasang di `HomePage`, bukan di seluruh aplikasi. Logout dari Settings karena itu **tidak** memicu `EntitlementCubit.clear()` di memori. Cache di penyimpanan tetap terhapus oleh `LogoutUseCase`, dan state kemudian tertimpa `start()` saat login berikutnya — jadi gejalanya seharusnya tidak terlihat. Tetap diuji untuk memastikan. Bila ternyata menimbulkan `422`, perbaikannya adalah memasang listener di root (di atas router), bukan di satu halaman.

---

## F. Offline & Kegagalan Server

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| F1 | Login `PRO-A` (cache terisi). Matikan jaringan. Buka app. | **Pro tetap tampil**. Tidak ada penurunan ke Free. |
| F2 | Keadaan F1, buka paksa halaman yang butuh API Pro. | UI Pro tetap, request gagal karena jaringan (bukan `422`). |
| F3 | Fresh install, jaringan mati, login. | UI **Free** (fail-closed). Tidak crash. |
| F4 | Login `PRO-A`. Rusak isi cache (jadikan `cachedAt` = `"not-a-date"`). Buka app. | Cache diabaikan; **1×** request; Pro tampil benar. |
| F5 | Login `PRO-A`. Hapus sebagian JSON cache (potong setengah). Buka app. | Cache diabaikan; app tetap jalan; Pro tampil benar. |

---

## G. Refund / Pencabutan

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| G1 | Login `PRO-A`, cache terisi. Revoke Pro dari admin. Force stop, buka app. | Cache masih segar → mungkin **masih Pro**. Ini **diterima** (batas TTL). |
| G2 | Lanjut G1: majukan jam 8 hari, atau hapus cache, lalu buka app. | Turun ke **Free**. |
| G3 | Login `PRO-A`. Keluar ke Home lalu kembali setelah > 15 menit dengan cache dibuat basi. | Menangkap pencabutan tanpa perlu reinstall. |

> **G1 bukan bug.** Selama dalam TTL, cache memang dipercaya. Yang penting G2 membuktikan pencabutan akhirnya terlihat.

---

## H. Gating Server-Side

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| H1 | Login `FREE-A`, buka fitur Pro (Analytics historis / export arsip). | **Tidak ada** request yang dikirim (dicegah klien). |
| H2 | Paksa request Pro dari klien (mis. lewat proxy/curl dengan token Free). | Server menolak `422 *_PRO_REQUIRED`. |
| H3 | Login `FREE-A`, buka Weekly Recap. | Banner upsell muncul, **tanpa** `GET /recaps/weekly`. |
| H4 | Login `PRO-A`, buka Weekly Recap. | `GET /recaps/weekly` dikirim, isi recap tampil. |
| H5 | Setelah `422` terjadi (paksa H2), kembali ke app. | Klien menyinkronkan ulang statusnya (`refreshNow`). |

---

## I. Regresi Fungsional

Pastikan perubahan cache tidak merusak alur yang sudah ada:

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| I1 | Splash → dashboard sebagai Pro. | Navigasi **tidak** tertahan menunggu jaringan. Muncul cepat. |
| I2 | Splash → dashboard sebagai Free. | Sama, tidak tertahan. |
| I3 | Login pertama kali, onboarding lokasi belum selesai. | Diarahkan ke halaman izin lokasi (perilaku `OnboardingGateCubit` tidak berubah). |
| I4 | Badge Pro di Home & Settings. | Muncul untuk Pro, hilang untuk Free, dan **berubah** setelah ganti akun tanpa restart. |
| I5 | Layar Langganan sebagai Pro. | Menampilkan status aktif, bukan tombol beli. |
| I6 | Layar Langganan sebagai Free. | Menampilkan tombol beli & harga. |

---

## J. Kasus Tepi

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| J1 | Login `PRO-A`, lalu ubah **zona waktu** perangkat. | Tidak ada penurunan/peningkatan status palsu (perbandingan memakai UTC). |
| J2 | Login `PRO-A`, majukan jam ke masa depan melewati `expiresAt`, lalu **mundurkan** lagi. | Setelah dikembalikan, Pro kembali tampil (cache masih tersimpan). |
| J3 | Hot restart (bukan force stop) saat Pro. | Status Pro tetap benar; **tidak** turun ke Free. |
| J4 | Dua akun bergantian 3× berturut-turut tanpa restart. | Setiap login menampilkan tier yang benar; tidak ada kebocoran. |

> **J3** menguji perbaikan "identitas dibaca dari sesi tersimpan, bukan field cubit". Sebelum perbaikan, hot restart membuat cubit lupa `userId` dan diam-diam menampilkan Free.

---

## K. Ringkasan Prioritas

Kalau waktu terbatas, jalankan ini lebih dulu — masing-masing mewakili satu perbaikan kritis:

| Prioritas | Kasus | Yang dibuktikan |
| --- | --- | --- |
| 1 | **E1, E2** | Bug `422` setelah logout → login akun Free |
| 2 | **D1, D2** | Cache-first: cache segar = nol request |
| 3 | **C4** | Pro tidak abadi saat offline melewati `expiresAt` |
| 4 | **F1** | Offline tidak menurunkan Pro ke Free |
| 5 | **J3** | Hot restart tidak membuat status hilang |
| 6 | **E5** | Logout benar-benar membersihkan cache |
| 7 | **E7** | Logout dari Settings (bukan Home) tetap aman |

---

## L. Formulir Pencatatan

```
Build: ____________  Tanggal: ____________  Perangkat/OS: ____________

| Kasus | Lulus/Gagal | Catatan (jumlah request, isi cache, dll) |
|-------|-------------|------------------------------------------|
| B1    |             |                                          |
| B2    |             |                                          |
| ...   |             |                                          |
```

Hal yang berguna dicatat pada setiap kegagalan:
- Jumlah `GET /me/entitlements` yang benar-benar terkirim.
- Isi `entitlements_cache_<userId>` sebelum & sesudah.
- `userId` aktif saat kejadian.
- Apakah kegagalan hilang setelah force stop (petunjuk state di memori).
