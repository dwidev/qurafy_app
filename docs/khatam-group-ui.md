# UI Guide: Khatam Bareng (Group Khatam)

**Rujukan aturan produk:** `docs/core/business-rules.md` §5.5 (`BR-GROUP-1` … `BR-GROUP-13`) & §7 (`BR-NOTIF-1`, `BR-NOTIF-14`). **Wire shape & endpoint:** `docs/features/khatam-group.md` §5–§6.

Dokumen ini **hanya membahas UI**: layar apa saja yang ada, apa yang ditampilkan di tiap layar, apa yang bisa dilakukan pengguna, dan aturan tampilan yang mengikat. Lapisan data, model Dart, wire shape, error register, dan test **tidak** dibahas di sini — lihat rujukan di atas.

---

## 1. Peta Layar

```text
[Halaman Khatam / Riwayat]
        │
        └──▶ [Daftar Khatam Bareng]
                 │
                 ├── [+ Buat grup]           ──▶ [Sheet: nama, mode, targetDate, target]
                 ├── [Gabung lewat tautan]   ──▶ [Sheet: konfirmasi + pilihan rencana pribadi]
                 │
                 └── Ketuk grup ──▶ [Detail grup]
                        ├── mode Estafet  ──▶ [Papan giliran] ──▶ [Relay]
                        └── mode Bersama  ──▶ [Progres bersama]
                 │
                 ├── [Kelola undangan]  (host)
                 ├── [Pengaturan grup]  ──▶ [Visibilitas & consent]
                 └── [Terarsip] ──▶ [Detail terarsip] ──▶ [Pulihkan]
```

| Layar                 | Siapa yang melihat | Satu kalimat tujuan                           |
| --------------------- | ------------------ | --------------------------------------------- |
| Daftar Khatam Bareng  | Semua anggota      | Melihat seluruh grup yang diikuti             |
| Sheet Buat grup       | Semua pengguna     | Membuat grup baru (pilih mode)                |
| Sheet Gabung          | Penerima tautan    | Masuk ke grup lewat token                     |
| Detail grup (Estafet) | Anggota            | Melihat giliran + porsi hari ini              |
| Papan giliran         | Anggota            | Melihat jadwal porsi & mengambil bagian relay |
| Detail grup (Bersama) | Anggota            | Melihat progres bersama + tujuan hari ini     |
| Kelola undangan       | Host               | Membagikan tautan & membatalkannya            |
| Pengaturan grup       | Anggota            | Consent visibilitas & keluar                  |
| Detail terarsip       | Anggota            | Memulihkan grup yang lama tidak aktif         |

---

## 2. Aturan Tampilan yang Mengikat

Berlaku di **semua** layar di atas. Ini bukan saran — ini aturan bisnis yang sudah dibekukan.

1. **Tidak ada peringkat.** Tidak ada daftar "paling lambat", tidak ada urutan anggota yang menyiratkan siapa lebih rajin, tidak ada teks "kamu tertinggal" (`BR-GROUP-3`).
2. **Anggota tersembunyi tampil sebagai tersembunyi.** Anggota yang belum memberi consent **tidak** menampilkan angka apa pun — bukan `0`, bukan progres palsu. Tampilkan label netral "Tersembunyi" (`BR-GROUP-1`).
3. **Kemajuan kelompok = angka agregat.** Di mode Bersama, yang tampil hanya "M dari N". **Jangan pernah** menampilkan daftar siapa yang sudah/belum membaca (`BR-GROUP-3`).
4. **Mode tidak bisa diubah.** Setelah grup dibuat, mode terkunci. Tidak ada aksi "ganti mode" (`khatam-group.md` §10).
5. **Konten pribadi tidak pernah tampil di grup.** Catatan tadabbur, refleksi, dan alasan jeda tidak ada di tampilan grup (`BR-GROUP-5`).
6. **Data grup terpisah dari data pribadi.** Jangan menggabungkan angka grup ke statistik pribadi atau sebaliknya (`BR-GROUP-12`).
7. **Keluar selalu bisa.** Selalu ada jalan keluar, dengan penegasan bahwa riwayat pribadi tidak hilang (`BR-GROUP-2`).
8. **Penyelesaian bukan tombol kosong.** CTA baca membuka reader; "selesai" dihitung dari sesi baca sungguhan. Jangan memberi tombol "tandai selesai" polos (`BR-GROUP-11`).
9. **Nama grup tampil di layar kunci** notifikasi — jadi saat membuat grup, jangan biarkan nama kosong.
10. **Tanpa perbandingan antar grup.** Daftar grup tidak menampilkan siapa lebih cepat dari siapa.

---

## 3. Daftar Khatam Bareng

**Menampilkan:** seluruh grup yang diikuti, terbaru di atas.

Tiap kartu grup berisi:

- **Nama grup**
- **Badge mode** — `Estafet` atau `Khatam Bersama`
- **Tanggal target** + sisa hari
- **Jumlah anggota** (mis. "5 anggota")
- **Bilah progres kolektif** (persentase)

**Keadaan layar:**

| Keadaan        | Tampilan                                                                                           |
| -------------- | -------------------------------------------------------------------------------------------------- |
| Loading        | Skeleton kartu — bukan data contoh                                                                 |
| Kosong         | Penjelasan singkat "apa itu Khatam Bareng" + dua tombol: **Buat grup** dan **Gabung lewat tautan** |
| Ada isi        | Daftar kartu; grup aktif dulu, grup arsip di bagian terpisah                                       |
| Error jaringan | Pesan + tombol coba lagi; daftar yang sudah tampil dipertahankan                                   |

Grup berstatus **arsip** dikelompokkan ke bagian **"Terarsip"** di bawah — bukan disembunyikan.

**Aksi di layar ini:** dua tombol utama — **Buat grup** dan **Gabung lewat tautan**.

---

## 4. Sheet: Buat Grup

Form berurutan:

1. **Nama grup** (wajib; ini yang muncul di notifikasi & layar kunci)
2. **Mode** — dua pilihan bervisual jelas dengan deskripsi singkat:
   - **Estafet** — "Bacaan dibagi rata — tiap orang bagiannya sendiri."
   - **Khatam Bersama** — "Satu bagian yang sama, dibaca bersama."
   - Sertakan catatan kecil: _"Mode tidak bisa diubah setelah grup dibuat."_
3. **Tanggal target** (pemilih tanggal)
4. **Zona waktu** (default dari perangkat)
5. **Rentang target** — **hanya muncul jika mode = Khatam Bersama**. Pemilih surah & ayat mulai, surah & ayat selesai. Di mode Estafet, field ini **disembunyikan** (porsi otomatis khatam penuh).

**Tombol:** **Buat grup**.

**Setelah sukses:** langsung masuk ke **Detail grup** (sesuai mode yang dipilih). Karena grup masih kosong, tampilkan papan kosong dengan satu ajakan: **"Undang anggota."**

---

## 5. Sheet: Gabung Lewat Tautan

Dibuka dari deep link (`https://qurafy.site/join/<token>`) atau tempel tautan manual.

Isi sheet:

- **Info grup** — nama & mode (bila tersedia; jika tidak, tampil setelah masuk)
- **Pilihan perlakuan rencana pribadi** (muncul hanya bila pengguna punya rencana pribadi aktif):
  - **Tetap jalan** (bawaan)
  - **Jeda**
- **Wording info** untuk pilihan Jeda — wajib muncul **sebelum** pengguna memilih:
  > _"Menjeda rencana pribadimu akan dihitung sebagai jeda dan memakai kuota jeda paketmu."_

**Tombol:** **Gabung**.

**Setelah sukses:** masuk ke **Detail grup**. Bila porsi dibagi ulang karena kedatangan pengguna, tampilkan **snackbar netral**: _"Pembagian porsi diperbarui."_ — tanpa push, cukup di halaman grup.

**Keadaan gagal:**

| Keadaan                         | Tampilan                                                                  |
| ------------------------------- | ------------------------------------------------------------------------- |
| Token tidak valid / kedaluwarsa | Pesan generik + minta tautan baru                                         |
| Grup penuh                      | "Grup sudah penuh" — tanpa tombol coba lagi                               |
| Undangan ditutup (lewat 7 hari) | "Undangan sudah ditutup" — jelaskan window 7 hari                         |
| Jeda melampaui kuota            | Tampilkan pesan dari server apa adanya + tawarkan pilihan **Tetap jalan** |

---

## 6. Detail Grup — Mode Estafet

**Header:** nama grup · badge `Estafet` · tanggal target · sisa hari.

**Kemajuan kolektif:** bilah progres + teks `X / 6236 ayat`.

**Bagian "Giliran hari ini"** (bila hari ini giliran pengguna): kartu menonjol dengan rentang ayat hari ini dan tombol utama **"Mulai baca porsi ini"** → membuka reader pada rentang tersebut.

**Daftar anggota:** setiap anggota satu baris — nama + peran (Host/Anggota) + progres **bila consent diberikan**. Anggota tanpa consent → label **"Tersembunyi"**. **Tanpa urutan peringkat.**

**Tombol menuju Papan giliran:** **"Lihat semua giliran"**.

**Aksi host** (hanya host): **Undang anggota** · **Kelola undangan** · **Batalkan token**.

---

## 7. Papan Giliran (Estafet)

Timeline jadwal porsi. **Selalu urut waktu** (hari → jam), **tidak pernah** dikelompokkan per anggota.

Tiap baris menampilkan:

- **Hari** (nomor hari + tanggal)
- **Slot jam** (mis. "05:00 – 14:00")
- **Rentang ayat** (mis. "Al-Baqarah 21 – 141")
- **Status** — `Terjadwal` / `Sedang berjalan` / `Selesai` / `Terlewat`
- **Pemegang porsi** — nama bila consent, **"Tersembunyi"** bila tidak, atau **"Belum dipegang"** bila kosong

**Tombol relay:** baris dengan porsi **terbuka untuk relay** menampilkan **"Ambil bagian ini"**. Setelah diambil, papan dimuat ulang.

**Aturan:** jangan memberi label negatif pada porsi `Terlewat` (bukan "gagal", bukan "kamu lalai") — cukup keadaan netral.

---

## 8. Detail Grup — Mode Khatam Bersama

**Header:** nama grup · badge `Khatam Bersama` · **rentang target** · tanggal target · sisa hari.

**Kemajuan kolektif:** bilah progres + teks `X / total ayat target`.

**Bagian "Tujuan hari ini"**: rentang ayat hari ini + status, dengan tombol **"Mulai baca"**.

**Bagian "Progres bersama":** **hanya** angka agregat, contoh teks:

> _"7 dari 10 anggota sudah menuntaskan bacaan hari ini"_

Boleh menambah keadaan **"selesai bersama"** bila seluruh anggota tuntas.

**Dilarang di bagian ini:** daftar nama penyelesai/penunggak, avatar per anggota, atau apa pun yang menunjuk siapa belum baca.

**Daftar anggota:** sama seperti mode Estafet — tanpa peringkat, anggota tersembunyi tetap "Tersembunyi".

---

## 9. Kelola Undangan (Host)

**Menampilkan:**

- **Tautan undangan** yang bisa disalin/dibagikan
- **Masa berlaku** — jelas menyebut bahwa undangan berlaku sampai **7 hari setelah grup mulai** (bukan 7 hari sejak token dibuat)

**Aksi:**

- **Bagikan tautan** → native share sheet. Token hanya tampil sekali; salin ke clipboard untuk aksi ini saja.
- **Batalkan token** — mencabut token yang masih aktif.

**Aturan:**

- Setelah window 7 hari lewat, tombol membuat tautan **dinonaktifkan** dengan teks: _"Undangan ditutup — 7 hari pertama sudah lewat."_
- **Tidak ada tombol "keluarkan anggota" (kick)** di versi ini.

---

## 10. Pengaturan Grup

Berisi:

- **Visibilitas kemajuan** — sakelar **"Tampilkan kemajuanku ke grup"** (bawaan: **mati**). Menyala → anggota lain melihat progres; mati → progres tampil "Tersembunyi" bagi anggota lain.
- **Keluar grup** — dengan konfirmasi: _"Kamu bisa keluar kapan saja. Riwayat bacaan pribadimu tidak terhapus."_

---

## 11. Grup Terarsip & Pemulihan

- Grup yang **90 hari** tanpa kegiatan otomatis menjadi **arsip**.
- Di **daftar**, grup arsip tampil di bagian **"Terarsip"**.
- Di **detail grup arsip**: banner _"Grup ini terarsip karena lama tidak aktif."_ + tombol **"Pulihkan"**.
- Setelah dipulihkan, detail dimuat ulang dan grup kembali aktif. Riwayat kemajuan tetap utuh.

---

## 12. Notifikasi Kelompok (Tampilan)

Kegiatan grup memakai satu **kategori pemberitahuan "Kelompok"** di pusat pemberitahuan (kategori ke-5).

**Jenis notifikasi yang tampil:**

| Kejadian                                 | Muncul di pusat pemberitahuan            |
| ---------------------------------------- | ---------------------------------------- |
| Giliran hari ini (Estafet)               | Ya                                       |
| Porsi dibuka untuk relay                 | Ya (tanpa menyebut siapa yang bolos)     |
| Anggota baru bergabung                   | Ya                                       |
| Undangan diterima                        | Ya (untuk host)                          |
| Kelompok selesai                         | Ya                                       |
| Pembagian porsi diperbarui (rekalkulasi) | **Tidak** — cukup tampil di halaman grup |

**Sakelar:** satu sakelar kategori **"Notifikasi Kelompok"** di pengaturan notifikasi (bawaan **menyala**, tersedia untuk semua paket). Ini satu sakelar untuk seluruh kategori — bukan per jenis.

**Aturan wajib:**

- Jam tenang tetap dipatuhi.
- Tidak ada notifikasi yang menyoroti anggota tertinggal atau menampilkan perbandingan.

---

## 13. Kriteria Selesai UI

- [ ] Entri "Khatam Bareng" dan layar **Daftar grup** tampil dengan loading/kosong/isi/error + bagian "Terarsip".
- [ ] Sheet **Buat grup** dengan pemilih mode; field **Rentang target hanya muncul di mode Bersama**; catatan "mode terkunci" tampil.
- [ ] Sheet **Gabung** menampilkan pilihan rencana pribadi + wording info kuota jeda sebelum memilih.
- [ ] **Detail Estafet**: giliran hari ini, daftar anggota tanpa peringkat, dan tombol ke papan giliran.
- [ ] **Papan giliran**: urut waktu, tanpa pengelompokan anggota, tombol relay hanya pada porsi terbuka.
- [ ] **Detail Bersama**: tujuan hari ini + progres "M dari N" **tanpa** daftar identitas.
- [ ] Anggota tanpa consent tampil **"Tersembunyi"**, bukan `0`.
- [ ] **Kelola undangan (host)**: masa berlaku `startDate + 7 hari`; tombol buat token **nonaktif** setelah window lewat; tidak ada tombol kick.
- [ ] **Pengaturan grup**: sakelar visibilitas + aksi keluar dengan penegasan riwayat aman.
- [ ] **Grup terarsip**: banner + aksi pulihkan.
- [ ] Pusat pemberitahuan punya kategori **"Kelompok"** + satu sakelar kategori.
- [ ] Tidak ada tampilan yang memeringkat, membandingkan, atau menyoroti yang tertinggal.
