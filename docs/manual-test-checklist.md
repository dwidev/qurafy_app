# Checklist Uji Manual — Rilis Android

Untuk memverifikasi perubahan hasil hardening 5 Des 2026 di perangkat nyata.
Semua langkah di bawah **tidak bisa dibuktikan unit test**, karena menyangkut OS,
perangkat, dan waktu.

Build yang dipakai:

```
fvm flutter run --flavor uat --dart-define-from-file=.env.uat
```

Catat **lulus / gagal / tidak yakin** per nomor. Kalau gagal, tulis merek
perangkat dan versi Android — beberapa perilaku notifikasi berbeda antar OEM.

---

## 1. Startup & izin notifikasi

Prasyarat: app belum pernah dibuka setelah install (hapus data app dulu).

1. Buka app dari keadaan mati.
2. Perhatikan layar pertama.
3. Tutup app, buka lagi.
4. Kalau memakai onboarding: selesaikan onboarding.

**Harus:** layar pertama muncul **sebelum** dialog izin notifikasi. Dialog
muncul sekali setelah frame pertama (atau setelah onboarding), tidak menimpa
dialog lain, dan tidak muncul lagi pada pembukaan berikutnya.

---

## 2. Cold start dari notifikasi

Prasyarat: sudah login dan sudah menerima minimal satu push.

1. Matikan app total (swipe dari recents).
2. Kirim satu push dari server atau tunggu jadwalnya.
3. Ketuk notifikasi itu.

**Harus:** app terbuka ke tujuan yang benar (bukan layar kosong atau dashboard
polos), dan isi notifikasi tetap tampil di daftar.

---

## 3. Zona waktu & alarm (paling berisiko)

1. Catat jam sholat berikutnya dan satu pengingat habit (jam berapa).
2. Ubah zona waktu perangkat manual, mis. Jakarta → Kairo.
3. Background app, lalu buka lagi (resume, jangan force close).
4. Cek jadwal sholat dan jam pengingat habit.
5. Resume sekali lagi tanpa mengubah zona.

6. Buka daftar alarm waktu sholat di app, lalu bandingkan jamnya dengan
   zona baru.

**Harus:** setelah resume, jadwal mengikuti zona baru; pada resume kedua tanpa
perubahan zona, jadwal **tidak bergeser**. Alarm yang sudah terjadwal tidak
berbunyi di jam aneh. Langkah 6 ini yang menangkap bug resync: sebelumnya alarm
tidak pernah dijadwalkan ulang karena provider tidak ditemukan.

---

## 4. Bahasa & kanal notifikasi

1. Ganti bahasa app id → en.
2. Buka Pengaturan Android → Notifikasi → Qurafy.
3. Jangan buka layar Habit. Tunggu satu pengingat habit (atau ubah jamnya
   sebentar supaya cepat).
4. Ganti bahasa kembali ke id.

**Harus:** nama dan deskripsi kanal sholat serta habit ikut bahasa baru,
**tidak ada kanal duplikat** (jumlah kanal tetap), dan teks pengingat habit yang
berbunyi sudah bahasa baru tanpa harus membuka layar Habit.

---

## 5. Zikir

1. Hitung beberapa kali.
2. Tekan home (background), lalu buka app lagi.
3. Hitung sekali lagi, lalu **swipe app dari recents** (force close).
4. Buka app lagi.
5. Ulangi tapi tanpa mengetuk apa pun setelah hitungan terakhir.

**Harus:** hitungan terakhir tetap ada di kedua skenario. Yang mungkin hilang
hanya ketukan dalam <400 ms sebelum proses dibunuh paksa — itu batas platform.

---

## 6. Sesi berakhir

1. Dalam keadaan login, cabut sesi dari perangkat lain (atau hapus sesi di
   server).
2. Di app, lakukan aksi apa pun yang memanggil API (mis. buka Analitik).

**Harus:** app kembali ke layar masuk, bukan menampilkan error bertebaran sambil
tetap terlihat login.

---

## 7. Share kartu ayat

1. Buka Inspiration → kategori **Taubat** → ayat **3:89**.
2. Ketuk share pada ayat itu.
3. Coba satu ayat dari kategori lain yang teksnya panjang.

**Harus:** teks Arab tanpa bulatan bertitik. Bagian tanggal/domain di header
kartu tidak terpotong di tengah kata.

---

## 8. Snackbar porsi grup

Prasyarat: dua akun, satu grup, satu akun host.

1. Host membuka tab Bareng.
2. Akun kedua bergabung lewat kode.
3. Di perangkat host, perhatikan setelah data grup berubah.

**Harus:** muncul satu snackbar "porsi dibagikan ulang" **sekali saja**, tidak
berkedip berulang saat layar di-scroll atau di-rebuild. Membuka grup yang sudah
ada tidak memunculkan snackbar itu.

---

## 9. Label ganda di analitik & hapus grup

1. Buka Detail Grup → Analitik. Lihat footer ringkasan kalender.
2. Buka Pengaturan grup → hapus grup (jangan konfirmasi).

**Harus:** footer menampilkan angka sekali lalu label "menit baca" (bukan
"840 menit baca" di bawah "840"). Dialog hapus: label "Hapus permanen" dan
subtitle penjelasan, bukan kalimat yang sama dua kali.

---

## 10. Avatar

1. Buka Detail Grup → Analitik dengan anggota banyak, scroll cepat.
2. Buka Pengaturan profil.
3. Perbesar ukuran teks sistem (Aksesibilitas → font besar), ulangi langkah 1.

4. Buka kartu share ayat dengan ukuran font sistem **sangat besar** (mis.
   ​1,6x), perhatikan header tanggal/domain.

**Harus:** foto tajam, tidak tersendat, inisial muncul benar saat foto gagal
dimuat, dan header kartu share memotong teks dengan elipsis, bukan meluber ke
luar kartu, pada skala teks besar.

---

## 11. Audio pertama setelah startup

1. Matikan app, buka lagi.
2. **Segera** buka Murottal dan tekan play sebelum layar sempat tenang.

**Harus:** audio mulai, atau muncul pesan galat yang bisa dimengerti. Tidak
boleh diam tanpa reaksi, dan tap kedua harus berhasil.

---

## Yang tidak perlu diuji manual

Semua logika data sudah tertutup unit test: pemetaan kode error, cache zona
waktu, parse tanggal, persistensi zikir, dan pemilihan ayat. Kalau salah satunya
bermasalah, yang terlihat adalah gejala (mis. tanggal aneh), bukan crash.
