# Brief Cover Inspiration (untuk generate gambar)

12 kategori, 12 file. Nama file **wajib** sama dengan slug (huruf kecil, tanda hubung).

- Simpan ke: `assets/images/inspiration/{slug}.jpg`
- Ukuran: **1080 × 1350 px** (rasio 4:5, portrait). `BoxFit.cover` memotong sisi, jadi jaga subjek tetap di tengah.
- Tanpa teks di dalam gambar (judul & "10 ayat" digambar app di atasnya).
- Overlay gelap dipasang dari bawah, jadi bagian bawah gambar akan lebih gelap: taruh subjek di tengah/atas.
- Gaya seragam: satu look untuk semua 12 (mis. foto natural, cahaya hangat, tone tenang), bukan campur ilustrasi dan foto.

## Daftar

| # | File | Judul (ID / EN) | Makna | Arah visual |
|---|---|---|---|---|
| 1 | `patience.jpg` | Sabar / Patience | Menahan diri saat keadaan berat atau lambat berubah | Bukit/gurun tenang, jalan setapak panjang, langit lapang |
| 2 | `gratitude.jpg` | Syukur / Gratitude | Menyadari nikmat dan memakainya untuk ketaatan | Ladang, hasil panen, tangan menerima cahaya pagi |
| 3 | `faith.jpg` | Iman / Faith | Keyakinan yang tampak dalam sikap | Siluet masjid/kubah, langit luas, cahaya lembut |
| 4 | `kindness.jpg` | Kebaikan / Kindness | Berbuat baik kepada siapa pun, menahan amarah | Tangan menolong, berbagi makanan, orang tua & anak |
| 5 | `forgiveness.jpg` | Ampunan / Forgiveness | Memaafkan dan memohon ampun | Kabut tipis di danau, hujan halus, langit setelah badai reda |
| 6 | `perseverance.jpg` | Keteguhan / Perseverance | Teguh dan terus berusaha saat jalan panjang | Pendaki di punggungan, jalan menanjak, puncak berkabut |
| 7 | `knowledge.jpg` | Ilmu / Knowledge | Mencari, memahami, mengamalkan ilmu | Rak buku, meja baca, tangan membuka kitab |
| 8 | `prayer-worship.jpg` | Salat & Ibadah / Prayer & Worship | Ibadah sebagai poros hubungan dengan Allah | Sajadah, mihrab masjid, cahaya lampu masjid |
| 9 | `hope-trust.jpg` | Harap & Tawakal / Hope & Trust | Berharap rahmat dan bertawakal | Berkas cahaya menembus awan, fajar, tangan berdoa |
| 10 | `repentance.jpg` | Taubat / Repentance | Kembali kepada Allah dan memperbaiki diri | Jalan hutan menuju cahaya, pintu terbuka, langit cerah setelah hujan |
| 11 | `charity.jpg` | Sedekah / Charity | Memberi dari rezeki untuk yang membutuhkan | Tangan memberi, kotak bantuan, berbagi makanan |
| 12 | `hardship-relief.jpg` | Ujian & Kelapangan / Hardship & Relief | Ujian hidup dan janji kelapangan | Awan gelap dengan celah cahaya, ombak lalu tenang |

## Prompt dasar (satu gaya untuk semua)

> Editorial photograph, [scene], warm natural light, muted earth tones, soft shadows, calm and reverent mood, shallow depth of field, no text, no watermark, portrait 4:5 composition with the subject slightly above center, space at the bottom for text overlay.

Ganti `[scene]` dengan arah visual di tabel. Konsisten memakai kalimat yang sama supaya 12 gambar terasa satu set.

Kalau memakai model yang mendukung referensi gambar: generate satu gambar acuan (mis. `patience.jpg`), lalu pakai sebagai style reference untuk 11 sisanya.

## Setelah file siap

Taruh semua di `assets/images/inspiration/`, lalu jalankan app — tidak ada kode yang perlu diubah. File yang belum ada otomatis memakai gradient fallback.
