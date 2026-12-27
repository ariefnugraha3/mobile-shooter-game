# Panduan Art Style & Sound

Acuan tampilan dan suara untuk konsol *Tinbox* dan semua gamenya, yang sudah ada maupun yang berikutnya. *Tinbox* adalah satu aplikasi berbentuk konsol handheld berisi banyak game, dan tiap game adalah satu kaset. Semua nama file di dokumen ini merujuk ke repo itu (Godot 4.8, renderer Compatibility).

Dokumen ini membedakan dua hal:

- **Wajib:** identitas gaya. Tidak berubah antar-game.
- **Patokan:** angka yang dipakai di *Tin Platoon*, *Tin Rally*, *Tin Cargo*, *Tin Angler*, *Tin Express*, *Tin Signal*, *Tin Diner*, *Tin Vault*, *Tin Copter*, *Tin Pinball*, *Tin Marble*, *Tin Boxer*, *Tin Fire*, *Tin Castle*, *Tin Beat*, *Tin Kite*, *Tin Trapeze*, *Tin Central*, *Tin Safari*, dan *Tin Rocket*. Mulai dari sini, lalu sesuaikan kalau gamenya memang butuh.

Mau langsung mulai? Lompat ke [bagian 9](#9-memulai-game-baru). Kalau aturan berubah, ubah dokumen ini lebih dulu, baru kode dan tesnya.

## 1. Aturan inti (wajib)

1. **Isi layar game harus terlihat seperti game PS1.** Ini berlaku untuk semuanya: dunia, karakter, efek, HUD, menu, dan teks.
2. **Semua aset dibuat lewat kode.** Tidak ada file gambar, model, font, atau audio dari luar. Pengecualian hanya ikon aplikasi.
3. **Casing di luar layar bergaya konsol handheld mainan:** cerah, plastik, modern. Bagian ini tidak ikut gaya PS1.
4. **Tiap game punya kontrolnya sendiri** yang cocok dengan cara mainnya. Layar, casing, dan aturan gayanya sama untuk semua game.

## 2. Gambar PS1

### Wajib

- **Resolusi rendah.** Game dirender kecil, lalu diperbesar dengan kelipatan bulat dan filter *nearest*. Semua piksel harus sama besar. Pengecualian hanya jendela yang terlalu kecil untuk memuat menu, misalnya panel kecil di editor.
- **Tanpa penghalusan.** Tidak ada MSAA, FXAA, bloom, *soft shadow*, *depth of field*, atau *motion blur*.
- **Warna 15-bit dengan dither.** Seluruh gambar melewati `psx_screen.gdshader`. Efek satu layar, misalnya kilatan merah saat kena hit, dibuat di shader itu dan bukan sebagai lapisan halus di atasnya.
- **Titik sudut model menempel ke piksel.** Getaran kecil saat model bergerak memang disengaja. Peluru, partikel, dan bayangan yang berwarna polos tidak perlu.
- **Cahaya dihitung per vertex,** tanpa pantulan *specular*.

### Patokan

| Hal | Nilai |
|---|---|
| Lebar gambar | sekitar 350 px, minimal 300 |
| Ukuran satu piksel | kelipatan bulat terbesar yang menyisakan lebar minimal 300 px dan tetap memuat semua menu (`PsxScreen.pixel_size`) |
| Ruang minimal untuk menu | 276×324 px gambar (`PsxScreen.HUD_SIZE`) |
| Kedalaman warna | 5 bit per kanal, dither 4×4 |
| Lampu | satu lampu arah tanpa bayangan, warna (1, 0.93, 0.8), energi 1,1, rotasi (−0.96, 0.61, 0) radian |
| Ambient | warna (0.72, 0.78, 0.86), energi 0,55 |
| Kamera dari atas (*Tin Platoon*) | ortogonal, menunduk 65°, lebar pandang 12 unit |
| Kamera dari belakang (*Tin Rally*) | perspektif, dengan kabut sewarna langit yang menutup ujung jalan |
| Kamera dari depan (*Tin Cargo*) | perspektif 34°, menunduk 6°, jaraknya diatur supaya seluruh kapal dan dereknya muat |
| Kamera di belakang tokoh (*Tin Angler*) | perspektif 44° mendatar, menunduk 27°, cakrawala tepat di tepi atas gambar |
| Kamera di belakang atas kendaraan (*Tin Express*) | perspektif 52° mendatar, dari sisi yang berseberangan dengan peron, mundur kalau keretanya makin panjang |
| Kamera di atas papan permainan (*Tin Signal*) | perspektif 24° mendatar, menunduk 56°, tepi bawah gambar tepat di ujung papan. Di layar tinggi, sisanya dipakai untuk melihat lebih jauh ke atas |
| Kamera di balik meja (*Tin Diner*) | perspektif 30° mendatar, menunduk 29°, tepi bawah gambar di sisi depan meja. Di layar tinggi, sisanya diisi tenda bergaris di atas |
| Kamera di dalam ruangan (*Tin Vault*) | perspektif 30° mendatar, menunduk 21°, mundur sampai seluruh brankas ada di bawah jarum ukur |
| Kamera di belakang benda terbang (*Tin Copter*) | perspektif 34° mendatar, menunduk 44°, jarak 17,5 unit. Kedalaman selalu ditunjukkan dengan bayangan tepat di bawah benda dan cincin di titik jatuhnya |
| Kamera di atas meja (*Tin Pinball*) | perspektif 30° mendatar, menunduk 63°, mundur sampai seluruh meja terlihat, tepi bawah meja di tepi bawah gambar. Di layar tinggi, sisanya memperlihatkan meja berikutnya |
| Kamera di belakang bola di jalur melayang (*Tin Marble*) | perspektif 36° mendatar, menunduk 42°, jarak 13,5 unit. Sisi tegak jalur lebih gelap dari atasnya, supaya tepinya terbaca |
| Kamera dari mata pemain (*Tin Boxer*) | perspektif 38° mendatar, menunduk 6°, 7,7 unit dari lawan. Alat milik sendiri di tepi bawah gambar, lawan di atasnya |
| Kamera di depan bangunan (*Tin Fire*) | perspektif 30° mendatar, menunduk 9°, mundur sampai seluruh bangunan dan alatnya terlihat |
| Kamera di belakang benteng (*Tin Castle*) | perspektif, menunduk 39°. Sudut dan jaraknya dihitung supaya geladak ada di tepi bawah, jarak lempar terjauh di dekat tepi atas, dan seluruh lebar tembok terlihat |
| Kamera di atas tong kotak musik (*Tin Beat*) | perspektif 34° mendatar. Empat jalurnya selebar gambar supaya tiap jalur tepat di atas drumnya, dan sudutnya dipilih securam mungkin selama barisan di belakangnya masih terlihat |
| Kamera ke langit (*Tin Kite*, *Tin Trapeze*, *Tin Central*) | perspektif dari dekat jalan, mendongak. Sudutnya dihitung supaya jalan ada di tepi bawah dan semua yang bergerak di atasnya terlihat. Di layar tinggi, sisanya menjadi langit |
| Kamera yang diarahkan pemain (*Tin Safari*) | dari mata pemain, tanah lapang di depannya. Kartu kecil di pojok memakai kamera kedua, dan foto digambar kamera ketiga satu kali per jepretan |
| Kamera di samping benda yang naik (*Tin Rocket*) | perspektif mendatar, jarak 20 unit. Bendanya diam di tengah ruang di antara garis status dan alat ukur, langitnya yang turun. Benda jauh turun lebih lambat dengan sendirinya |

Hasil ukuran piksel di lebar layar HP yang umum:

| Lebar layar HP | Satu piksel gambar | Lebar gambar |
|---|---|---|
| 720 px | 2×2 | sekitar 345 px |
| 1080 px | 3×3 | sekitar 345 px |
| 1440 px | 4×4 | sekitar 345 px |

Tekstur yang bergoyang (*affine warping*) khas PS1 sengaja tidak dipakai, karena teksturnya hanya bintik sehingga efeknya tidak akan terlihat.

## 3. Model dan tekstur

### Wajib

- Permukaan datar bersudut (*flat normal*). Jangan menambah segitiga hanya supaya terlihat bulat.
- Bentuk dirakit dari balok, kerucut terpotong, dan bidang sederhana.
- Warna utama berasal dari warna vertex. Tekstur hanya memberi bintik kasar.
- Bayangan berupa cakram gelap datar. Partikel berupa kubus kecil.
- Setiap jenis musuh harus bisa dikenali dari siluet **dan** warnanya. Hal yang sama berlaku untuk benda yang bentuknya seragam: peti di *Tin Cargo* punya warna **dan** cap yang berbeda untuk tiap pelabuhan tujuan. Cap yang sama dipakai di HUD, jadi cukup digambar sekali.
- Benda seragam dalam jumlah banyak digambar dengan `MultiMesh`, satu untuk tiap jenis.
- Karakter tersusun dari potongan kaku yang diputar lewat kode, tanpa tulang (*skeleton*) dan tanpa lekukan halus di sendi.

### Patokan

| Hal | Nilai |
|---|---|
| Karakter dan kendaraan | maksimal 500 segitiga |
| Prop dan peti | maksimal 120 segitiga |
| Tekstur | maksimal 64×64, 5 tingkat terang, 14 texel per unit |
| Potongan karakter | 3: badan atas yang membidik, ditambah dua kaki yang melangkah |
| Sisi kerucut | 5–6 |
| Bayangan | cakram 8 sisi, hitam 32%, radius 0,46 unit |

### Efek dan umpan balik

Semuanya singkat dan tegas. Tidak ada yang memudar perlahan di dalam dunia game.

| Kejadian | Tampilan | Lama |
|---|---|---|
| Musuh akan menembak | kedipan peringatan, wajib ada | 0,22–0,30 detik |
| Kena hit | seluruh badan jadi satu warna polos | 0,06 detik |
| Tembakan | kubus kuning pucat di ujung laras | 0,045 detik |
| Percikan peluru | 7 kubus | 0,22 detik |
| Musuh mati | 18 kubus sewarna kainnya | 0,5 detik |
| Bos mati | semua berhenti sejenak, lalu layar bergoyang | 0,02 detik |
| Pemain terluka | bingkai merah di tepi gambar, layar bergoyang | sekitar 0,35 detik |

## 4. Warna

### Wajib

- **Latar redup, objek penting mencolok.** Tanah dan prop memakai warna kusam. Karakter lebih jenuh, dan peluru paling terang.
- **Peluru pemain dan peluru musuh berbeda warna dan bentuk,** supaya tetap terbaca di resolusi rendah.
- **Warna peluru musuh hanya untuk bahaya.** Serpihan dan partikel tidak boleh mirip dengannya, karena di layar ramai pemain akan mengira itu peluru.
- **Tempat boleh berganti, aturan warnanya tidak.** Salju, pasir, dan air pun dibuat kusam: terang (*luminance*) maksimal 0,65 dan saturasi maksimal 0,6, supaya peluru tetap paling mencolok.
- **Warna UI harus pas di langkah 15-bit,** supaya bidang polos tidak berbintik. Nilai tiap kanal adalah `round(n × 255 / 31)` dengan n dari 0 sampai 31.

### Patokan

| Peran | Warna |
|---|---|
| Teks utama / teks redup | `#efe6ce` / `#a5a5ad` |
| Aksen, tombol utama, HP | `#efb53a` |
| Bahaya, HP kritis | `#e65231` |
| Latar panel / bar HUD | `#212931` / `#101019` |
| Peluru pemain | kuning `#ffe640`, panjang dan tipis |
| Peluru musuh | merah `#ff3a1a` berinti terang, pendek dan tebal |

Warna tanah, seragam, dan prop mengikuti tema tiap game. Satu karakter cukup tiga warna: kain, perlengkapan yang lebih gelap, dan aksen yang lebih terang di kepala. Contoh dari *Tin Platoon*:

| Unit | Kain | Perlengkapan | Aksen | Pembeda siluet |
|---|---|---|---|---|
| Pemain | `#3d86c6` | `#245078` | `#7fd0f0` | ransel |
| Prajurit biasa | `#b04a3a` | `#6e2b24` | `#d06a50` | helm |
| Penembak gesit | `#d0922c` | `#7d5416` | `#f0bd58` | topi lebar |
| Penembak beruntun | `#8a56b4` | `#4c2d68` | `#b98ade` | senapan mesin, dua kotak amunisi |
| Penyerbu | `#ddd2b0` | `#8f2f2a` | `#e8402c` | ikat kepala, senjata melintang |
| Berperisai | `#6f7c8a` | `#3e4852` | `#a4b2c0` | perisai di depan badan |
| Komandan | `#2c2c38` | `#8c1f28` | `#e8b83a` | topi pet, pundak emas, jubah |

Warna tanah tiap tempat (jalur, lalu pinggirnya):

| Tempat | Jalur | Pinggir | Pengenal utama |
|---|---|---|---|
| Garis depan | `#6b6253` | `#5a6238` | kawah, karung pasir, rintangan baja |
| Desa | `#75654a` | `#576b38` | rumah beratap merah, pagar, jerami |
| Hutan | `#594c36` | `#3d5130` | pohon rapat, daun beterbangan |
| Salju | `#747a80` | `#9aa0a5` | pinus bersalju, jejak roda, salju turun |
| Sungai | air `#34606b` | `#52683a` | air dangkal, alang-alang |
| Jembatan | `#6c6a66` | air `#2c4d5e` | pagar besi, sambungan lantai |
| Kota | `#4b4d52` | `#716e67` | gedung, garis jalan, puing |
| Pantai | `#8e7e58` | air `#38707d` | palem, ombak di satu sisi |
| Gurun | `#83734c` | `#927d53` | kaktus, batu merah, pasir terbang |
| Rawa | `#4d4935` | `#50552f` | genangan `#2f3f38`, teratai, pohon mati |

### Pergantian tempat

- **Tidak pernah tiba-tiba.** Tempat baru dimulai di luar layar atau di balik kabut, lalu bercampur dengan yang lama selama 5–10 detik: 30 unit untuk yang berjalan kaki, 200 unit untuk mobil, 44 unit untuk kapal, 30 unit untuk perahu, 90 unit untuk kereta, 22 unit untuk pekarangan rel, 26 unit untuk truk makanan, 12 unit untuk lorong brankas, 24 unit untuk helikopter, 34 unit untuk kelereng, 26 unit untuk gerobak ring, mobil pemadam, dan jalan parade, 20 unit untuk benteng beroda. Di game yang pindah papan (*Tin Pinball*), cahaya dan ruangannya berubah seiring kamera naik ke papan berikutnya.
- **Pecah dalam bercak, bukan memudar rata.** Tiap segitiga tanah punya warnanya sendiri, jadi campurannya terlihat seperti tanah yang benar-benar berubah.
- **Semuanya ikut berpindah:** tanah, prop, warna cahaya, langit, cuaca, dan lebar jalur. Cuaca berhenti dulu di tengah perpindahan.
- **Benda yang berjajar tanpa putus** (pagar jembatan, garis jalan, jejak roda) berganti sekali di tengah, tidak dicampur acak.
- **Malam dibuat gelap lewat warna tanahnya,** bukan dengan meredupkan lampu. Kalau lampunya yang diredupkan, warna benda penting ikut bergeser dan tertukar.
- **Tempat harus dikenali dari bentuk propnya,** bukan hanya dari warna tanahnya.
- **Bangunan tidak boleh masuk ke jalur,** dan hanya benda yang wajar yang boleh berdiri di air.
- Nama tempat muncul saat pemain sampai, bukan saat perpindahan dimulai.

## 5. HUD, menu, dan teks

### Wajib

- HUD dan menu digambar **di dalam** gambar PS1 yang sama dan diukur dengan piksel gambar itu. Jangan ditumpuk di atasnya dalam resolusi layar.
- Semua teks memakai font piksel buatan sendiri, huruf kapital, dengan ukuran kelipatan bulat.
- Kotak, tombol, dan kartu bertepi tegas: tanpa sudut membulat, blur, atau gradasi.
- Teks di atas dunia game diberi bayangan hitam supaya terbaca.

### Patokan

| Ukuran font | Dipakai untuk |
|---|---|
| 1× | info sampingan saja |
| 2× | teks biasa, HUD, isi kartu |
| 3× | tombol utama, judul layar upgrade |
| 4× | judul layar, pengumuman wave |
| 6× | logo |

Hurufnya 5×7 piksel, dan tiap huruf memakan lebar 6 piksel dikali ukurannya. Jadi satu baris 2× muat sekitar 23 huruf. Karakter baru ditambahkan di `PixelFont.GLYPHS`.

## 6. Casing konsol

### Wajib

- Kesannya mainan handheld: plastik cerah, stick cekung, tombol pil, lubang speaker.
- **Jangan memakai gaya logam realistis.** Gaya besi pernah dicoba dan ditolak.
- Boleh terinspirasi konsol terkenal, tetapi tanpa logo, nama, atau merek aslinya.
- Bagian yang disentuh harus terlihat bergerak: kepala stick miring, tombol dan pedal tertekan, setir berputar. Soketnya diam di tempat.
- Tombol di casing harus benar-benar berfungsi, bukan hiasan. Kalau sebuah game tidak butuh suatu tombol, tombol itu tidak ada di sana.
- Di dalam game, tombol atas berlabel `START` untuk memulai dan menjeda. Di rak utama, tombol tersebut berlabel `SETTINGS` (`SETELAN` dalam bahasa Indonesia) untuk membuka menu pengaturan (suara, skin casing, bahasa, hapus iklan, kredit). Semua teks label pada controller mengikuti bahasa yang dipilih, kecuali tombol `START`.
- Kegunaan tiap kontrol dicetak di sebelahnya, misalnya GAS dan BRAKE.
- Kontrol berganti secara mekanikal: modul kontrol lama turun ke dalam ceruk, sepasang pintu rana plastik sewarna casing menutup di tengah dengan bunyi pengunci, modul baru diganti di baliknya selagi layar gelap, lalu pintu terbuka dan kontrol baru naik mengunci ke tempatnya.
- Semua game punya `HOW TO PLAY` di bawah tombol `START` (dan di menu jeda) yang membuka panduan baca dua halaman (`GameGuide`, isinya di `GameGuides`), serta EJECT di menu judul, menu jeda, dan layar kalah.

### Patokan

- Area game sekitar 75% tinggi layar, area kontrol 25%.
- Pada layar lebar (seperti tablet portrait), kontrol kiri dan kanan (serta tombol `START`/`SETTINGS`) tetap merapat ke tepi kiri dan kanan layar mengikuti jangkauan jempol HP (`ControlPad.PHONE_WIDTH`) agar tidak mengumpul ke tengah; hanya pad multi-kolom yang sejajar layar (`DrumPad`, `SwitchPad`, `RocketPad`) dan kontrol tunggal penuh-papan (`BallPad`, `KitePad`, `TrapezePad`) yang tetap mengikuti sumbu layar.
- Set kontrol yang sudah ada, di `scripts/console/pads/`:

  | Set | Isi | Cocok untuk |
  |---|---|---|
  | `TwinStickPad` | dua stick | bergerak dan membidik bersamaan |
  | `ButtonPad` | D-pad, tombol START besar di rak utama; berubah jadi OK dan BACK di menu pengaturan | rak utama dan menu pengaturan |
  | `WheelPad` | setir, pedal gas dan rem | balapan |
  | `CranePad` | tuas geser yang diam di tempat terakhir, satu tombol besar | derek, menjaga keseimbangan |
  | `ReelPad` | engkol tanpa batas putaran, satu tombol besar | memancing, menimba, memutar mesin |
  | `ThrottlePad` | tuas bertingkat yang diam di tempat terakhir, tuas berpegas, tali tarik | kereta, kapal, mesin uap |
  | `SwitchPad` | empat sakelar jungkit yang diam di tempat terakhir, bernomor sama dengan yang di gambar | percabangan rel, pintu, katup |
  | `KitchenPad` | enam tombol besar bergambar, lonceng meja | memasak, meramu, memilih barang |
  | `DialPad` | kenop tanpa batas putaran dengan garis angka, satu tombol besar yang ditahan | brankas, radio, teropong |
  | `CopterPad` | tuas bertakik yang diam di tempat, satu stick | helikopter, balon udara, kapal selam |
  | `FlipperPad` | dua tombol besar dan pelatuk berpegas yang ditarik lalu dilepas | pinball, ketapel, lempar tangkap |
  | `BallPad` | satu bola gulir besar yang terus berputar setelah dilepas | kelereng, bola salju, boling |
  | `GuardPad` | geseran tiga tempat yang meloncat ke tempat yang diketuk, satu tombol pukul untuk tiap jempol | tinju, anggar, penjaga gawang |
  | `PumpPad` | tuas geser, dua pedal berdampingan yang diinjak bergantian | pompa, sepeda, perahu dayung |
  | `SlingPad` | ketapel yang ditarik lalu dilepas, tiga tombol lebar bergambar yang menyala kalau dipilih | ketapel, panah, melempar jangkar |
  | `DrumPad` | empat drum berjajar dengan tanda bentuk, masing-masing memiliki seperempat papan penuh | irama, permainan refleks |
  | `KitePad` | tali tegang di atas kaleng penggulung, ditarik di mana saja di papan lalu dilepas | layang-layang, jangkar, pancing tangan |
  | `TrapezePad` | batang yang digenggam di mana saja di papan dan digeser ke kiri dan kanan | trapeze, ayunan, tali Tarzan |
  | `JackPad` | delapan lubang berlampu, kabel ditarik dari lubang ke lubang atau keduanya diketuk | sambungan telepon, rangkaian listrik, pipa |
  | `CameraPad` | bidang bergaris untuk membidik, roda zoom, tombol rana | kamera, teropong, senter |
  | `RocketPad` | tuas bertakik, kenop, sakelar, tombol tahan, dan tali tarik berjajar, masing-masing dengan lampu | kokpit, mesin rumit, laboratorium |

- Kontrol baru (kenop, tuas gas, dan seterusnya) dibuat sebagai set baru, bukan dengan memaksakan set yang ada. Set yang sudah ada boleh diturunkan (`extends`) lalu diatur ulang, asalkan tiap game di rak tetap punya set sendiri.
- Empat warna casing yang bisa diganti pemain:

  | Nama | Badan | Stick |
  |---|---|---|
  | NEON | `#16a8da` dan `#ff5145`, terbelah dua | `#34363d` |
  | CLASSIC | `#cdc8b9` | `#3c3e47` dan `#a3265c` |
  | CANDY | `#18ab9d` | `#ffc933` dan `#ff5d4d` |
  | MIDNIGHT | `#17181d`, mengilap | `#a9b0bb` |

- Bagian yang tidak bergerak dirender sekali menjadi tekstur (`BakedRect`), supaya ringan di HP.

## 7. Suara

### Wajib

- Semua suara disintesis lewat kode dari gelombang dasar (sine, triangle, square, saw) ditambah *noise*. Tidak ada rekaman.
- Karakternya *lo-fi*, pendek, dan tegas, setara dengan gambarnya.
- **Yang penting terdengar paling jelas.** Pemain terluka paling keras. Suara yang sering berulang, seperti tembakan dan langkah, minimal 6 dB di bawahnya.
- Tembakan pemain dan tembakan musuh harus bisa dibedakan. Tembakan musuh lebih rendah dan lebih pelan.
- **Suara yang terus menyala,** seperti mesin mobil, minimal 12 dB di bawah suara terluka. Nadanya harus mengikuti permainan, dan berhenti saat jeda, tamat, atau kaset dicabut.
- Tidak boleh pecah (*clipping*), dan setiap suara berakhir di nol supaya tidak ada bunyi "klik".
- Harus ada tombol mati suara yang pilihannya tersimpan. Suara berhenti saat aplikasi masuk latar belakang.

### Patokan teknis

| Hal | Nilai |
|---|---|
| Sample rate | 22.050 Hz, mono |
| Durasi SFX | maksimal 0,5 detik |
| Puncak sinyal | maksimal 0,95 |
| Suara bersamaan | 10 untuk SFX, 2 untuk ambient |
| Jeda minimal suara yang sama | 35 ms |
| Volume bus | SFX −4 dB, Ambient −12 dB, Music −9 dB |
| Pembuatan | sekali saat game dibuka, dengan *seed* tetap |

### Resep SFX

Ini parameter `AudioSynth._synth()`. Nada bergerak dari frekuensi awal ke akhir. *Cutoff* mengatur terang-gelapnya noise: 1 paling terang, mendekati 0 paling gelap. *Decay* mengatur seberapa cepat suara mengecil: makin besar makin cepat.

| Suara | Durasi | Nada | Gelombang | Kuat nada | Kuat noise | Cutoff | Decay | Volume |
|---|---|---|---|---|---|---|---|---|
| `shot` tembakan pemain | 65 ms | 900 → 140 Hz | triangle | 0,5 | 0,45 | 0,7 | 2,2 | −5 dB |
| `enemy_shot` tembakan musuh | 80 ms | 420 → 110 Hz | triangle | 0,35 | 0,25 | 0,35 | 2,0 | −9 dB |
| `hit` musuh kena hit | 45 ms | 760 → 520 Hz | square | 0,25 | 0,2 | 0,5 | 1,5 | −4 dB |
| `kill` musuh mati | 140 ms | 340 → 70 Hz | square | 0,28 | 0,5 | 0,35 | 2,0 | −4 dB |
| `explosion` ledakan | 450 ms | 130 → 32 Hz | sine | 0,5 | 0,5 | 0,1 | 1,8 | 0 dB |
| `hurt` pemain terluka | 120 ms | 180 → 55 Hz | saw | 0,65 | 0,3 | 0,12 | 1,2 | +2 dB |
| `step` langkah, bus Ambient | 70 ms | 90 → 60 Hz | sine | 0,35 | 0,45 | 0,03 | 2,0 | 0 dB |
| `upgrade` mulai, upgrade | 3 × 90 ms | 523, 659, 784 Hz | square | 0,3 | 0 | – | 0,7 | 0 dB |
| `game_over` | 3 × 160 ms | 392, 311, 196 Hz | square | 0,3 | 0 | – | 0,7 | 0 dB |
| `move` pindah pilihan | 40 ms | 480 → 640 Hz | square | 0,25 | 0 | – | 1,2 | −7 dB |
| `insert` ganti kaset | 180 ms | 170 → 60 Hz | triangle | 0,5 | 0,45 | 0,25 | 2,2 | −1 dB |
| `boot` konsol menyala | 4 × 120 ms | 262, 392, 523, 784 Hz | square | 0,3 | 0 | – | 0,7 | −2 dB |
| `crash` tabrakan | 300 ms | 190 → 45 Hz | square | 0,28 | 0,55 | 0,4 | 1,7 | 0 dB |
| `pass` nyaris menabrak | 200 ms | 520 → 210 Hz | sine | 0,12 | 0,4 | 0,5 | 1,3 | −4 dB |
| `tick` hitung mundur | 60 ms | 880 Hz | square | 0,25 | 0 | – | 1 | −8 dB |
| `go` mulai balapan | 320 ms | 1174 Hz | square | 0,25 | 0 | – | 0,8 | −4 dB |
| `land` muatan mendarat | 90 ms | 150 → 62 Hz | triangle | 0,5 | 0,45 | 0,2 | 2,2 | −5 dB |
| `ship` peti turun di pelabuhan | 3 × 60 ms | 587, 880, 1175 Hz | square | 0,3 | 0 | – | 0,7 | −2 dB |
| `release` kait dilepas | 50 ms | 620 → 260 Hz | square | 0,22 | 0,3 | 0,6 | 1,8 | −8 dB |
| `link` peti bertemu cap yang sama | 2 × 50 ms | 659, 988 Hz | square | 0,3 | 0 | – | 0,7 | −5 dB |
| `splash` tercebur | 420 ms | 260 → 60 Hz | sine | 0,15 | 0,6 | 0,3 | 1,5 | −2 dB |
| `creak` kapal terlalu miring | 220 ms | 118 → 84 Hz | saw | 0,4 | 0,12 | 0,2 | 1,1 | −9 dB |
| `cast` ayunan joran | 240 ms | 300 → 900 Hz | sine | 0,08 | 0,5 | 0,45 | 1,3 | −5 dB |
| `plop` pelampung jatuh ke air | 120 ms | 210 → 620 Hz | sine | 0,5 | 0,12 | 0,3 | 1,6 | −5 dB |
| `bite` umpan disambar | 3 × 55 ms | 988, 1319, 988 Hz | square | 0,3 | 0 | – | 0,7 | −1 dB |
| `snap` senar putus | 160 ms | 1500 → 120 Hz | saw | 0,4 | 0,5 | 0,8 | 2,6 | 0 dB |
| `click` gerigi penggulung | 18 ms | 1250 → 700 Hz | square | 0,25 | 0,25 | 0,8 | 1,6 | −16 dB |
| `wind` kunci ikan diputar, tanda ia akan lari | 200 ms | 170 → 420 Hz | saw | 0,3 | 0,12 | 0,6 | 0,6 | −5 dB |
| `chuff` embusan uap, makin cepat makin tinggi | 110 ms | 95 → 60 Hz | sine | 0,2 | 0,55 | 0,22 | 1,7 | −9 dB |
| `bell` kereta berangkat | 3 × 100 ms | 1319, 1319, 1760 Hz | square | 0,3 | 0 | – | 0,7 | −4 dB |
| `clack` wesel rel berpindah | 70 ms | 330 → 120 Hz | square | 0,22 | 0,42 | 0,55 | 2,4 | −6 dB |
| `toot` peluit lokomotif kecil | 4 × 85 ms | 587, 698, 587, 698 Hz | square | 0,3 | 0 | – | 0,7 | −3 dB |
| `stack` bahan jatuh di piring, tiap bahan punya nada sendiri | 75 ms | 300 → 210 Hz | triangle | 0,5 | 0,25 | 0,4 | 1,8 | −6 dB |
| `ding` lonceng meja, pesanan tersaji | 400 ms | 2093 → 2080 Hz | triangle | 0,45 | 0,02 | 1 | 1,9 | −3 dB |
| `munch` robot makan | 60 ms | 210 → 120 Hz | saw | 0,25 | 0,5 | 0,35 | 1,6 | −7 dB |
| `clatter` tumpukan masuk tempat sampah | 340 ms | 240 → 520 Hz | square | 0,12 | 0,5 | 0,75 | 1,5 | −3 dB |
| `catch` kenop tepat di angkanya | 50 ms | 1480 Hz | triangle | 0,5 | 0,05 | 1 | 1,4 | −7 dB |
| `clank` kaleng menutup tikus | 130 ms | 410 → 300 Hz | square | 0,2 | 0,3 | 0,7 | 2,2 | −7 dB |
| `mew` kucing penjaga melihat tikus | 360 ms | 880 → 520 Hz | saw | 0,22 | 0,04 | 0,4 | 0,9 | −2 dB |
| `paw` langkah penjaga | 70 ms | 120 → 70 Hz | triangle | 0,5 | 0,35 | 0,12 | 1,9 | −8 dB |
| `aboard` penumpang naik ke tangga | 130 ms | 392 → 784 Hz | square | 0,22 | 0,04 | 0,6 | 1,1 | −5 dB |
| `bop` bemper memukul bola | 75 ms | 880 → 440 Hz | square | 0,25 | 0,08 | 0,7 | 1,8 | −5 dB |
| `boing` pegas: pelatuk, karet, jaring | 170 ms | 150 → 460 Hz | triangle | 0,5 | 0,06 | 0,4 | 1,5 | −5 dB |
| `tock` kelereng mendarat | 55 ms | 520 → 330 Hz | triangle | 0,55 | 0,12 | 0,5 | 2,4 | −6 dB |
| `punch` sarung tinju mengenai kaleng | 85 ms | 250 → 90 Hz | triangle | 0,55 | 0,38 | 0,4 | 2,0 | −5 dB |
| `gong` ronde dimulai, KO | 480 ms | 494 → 487 Hz | triangle | 0,5 | 0,05 | 0,9 | 1,5 | −3 dB |
| `pump` pedal pompa diinjak | 110 ms | 130 → 205 Hz | triangle | 0,45 | 0,3 | 0,3 | 1,5 | −7 dB |
| `hiss` api padam | 320 ms | 900 → 300 Hz | sine | 0,03 | 0,42 | 0,85 | 1,7 | −6 dB |
| `fling` ketapel melontar | 160 ms | 230 → 640 Hz | triangle | 0,45 | 0,3 | 0,4 | 2,0 | −6 dB |
| `thud` batu besar jatuh | 160 ms | 120 → 44 Hz | triangle | 0,55 | 0,45 | 0,16 | 2,0 | −4 dB |
| `ram` pendobrak menghantam tembok | 240 ms | 150 → 52 Hz | square | 0,35 | 0,4 | 0,22 | 1,9 | −1 dB |
| `kick` drum besar | 150 ms | 150 → 48 Hz | sine | 0,75 | 0,12 | 0,3 | 1,8 | −7 dB |
| `snare` drum bersenar | 130 ms | 235 → 160 Hz | triangle | 0,32 | 0,5 | 0,75 | 2,2 | −6 dB |
| `tom` drum kecil | 170 ms | 290 → 165 Hz | triangle | 0,62 | 0,12 | 0,35 | 1,9 | −5 dB |
| `cymbal` simbal | 240 ms | 2600 → 2300 Hz | square | 0,05 | 0,42 | 1 | 2,6 | −8 dB |
| `ring` telepon berdering | 6 × 34 ms | 1397 dan 1760 Hz bergantian | square | 0,3 | 0 | – | 0,7 | −9 dB |
| `shutter` rana kamera | 75 ms | 1050 → 380 Hz | square | 0,12 | 0,5 | 0,75 | 2,8 | −5 dB |
| `latch` pengunci pintu rana dan modul kontrol | 55 ms | 640 → 190 Hz | square | 0,24 | 0,44 | 0,65 | 2,6 | −6 dB |
| `servo` gerak mekanik pengganti modul di balik rana | 150 ms | 140 → 340 Hz | saw | 0,22 | 0,28 | 0,35 | 1,4 | −9 dB |

`play()` menerima nada kedua: `play(&"ship", 1.2)` membunyikannya 1,2 kali lebih tinggi. Ini dipakai untuk kelompok peti, makin besar makin tinggi.

Volume adalah penyesuaian di atas volume bus, disimpan di `AudioSynth.MIX`.

Suara yang terus menyala dibuat dengan `_make_loop()` dan dibunyikan dengan `sustain(suara, nada, kuat)` di tiap langkah. Volumenya ada di `AudioSynth.LOOPS`.

| Suara | Nada dasar | Gelombang | Kuat noise | Volume |
|---|---|---|---|---|
| `engine` mesin mobil, motor derek | 55 Hz, naik mengikuti gigi dan kecepatan. Derek mulai dari dua kali lebih tinggi | saw yang diredam | 0,12 | −15 dB |
| `rumble` ban di luar aspal, ombak, roda kereta | 31 Hz, ombak 0,7 kalinya | saw yang diredam | 0,75 | −14 dB |
| `whistle` peluit uap, dibuat dengan `_make_chord()` | 433, 533, dan 633 Hz bersamaan | triangle | 0,05 | −13 dB |
| `spray` semburan air, dibuat dengan `_make_spray()` | – | *noise* yang ujungnya disambung halus | 0,7 | −17 dB |

### Musik

**Wajib**

- **Musik hanya dipakai kalau ia bagian dari permainannya,** seperti di *Tin Beat*. Game lain dan rak tetap tanpa musik, supaya suara yang memberi petunjuk tidak tertutup.
- **Lagunya dikarang oleh kode** dari tangga nada, akor, dan *seed* tetap (`Tunes`). Jangan memakai atau meniru lagu yang sudah ada, termasuk lagu anak dan lagu rakyat.
- Bunyinya dari gelombang dasar yang sama dengan SFX, tanpa rekaman.
- Minimal 12 dB di bawah suara terluka, sama seperti suara yang terus menyala.
- Berhenti saat jeda, tamat, dan kaset dicabut. Ikut tombol mati suara yang sama.
- **Permainannya tetap bisa dimainkan tanpa suara.** Irama harus terlihat di gambar.
- Kalau pemain harus menekan sesuai irama, jam permainan mengikuti musik yang terdengar, bukan sebaliknya. Sediakan layar penyesuaian, karena suara di sebagian HP (terutama lewat Bluetooth) datang terlambat.

**Patokan**

| Hal | Nilai |
|---|---|
| Pemutar | `MusicPlayer`, dipanggil lewat `audio.music` |
| Bus | Music, −9 dB (`AudioSynth.MUSIC`) |
| Suara | `BELL` lonceng kotak musik untuk melodi, `BASS` triangle, `REED` square pelan untuk akor |
| Panjang lagu | 8 birama untuk tiap tempat, dua birama pertama kembali di tengah |
| Melodi | ketukan kuat memakai nada akor, lagu berakhir di nada dasar |
| Pencampuran | per birama di utas lain, karena satu birama butuh 70–200 ms di PC |
| Setelah jeda | mundur 1,6 detik |

### Membuat suara baru

1. **Pilih arah nada.** Naik berarti kabar baik, turun berarti kabar buruk.
2. **Pilih bobot.** Makin besar kejadiannya, makin rendah nadanya dan makin panjang suaranya.
3. **Pilih gelombang.** Sine untuk dentuman, triangle untuk tembakan, square untuk nada menu dan benturan, saw untuk peringatan yang kasar.
4. Mulai dari resep terdekat di atas, tambahkan ke `build()` dan `MIX`, lalu jalankan tes `sound`.

## 8. Belum diputuskan

- **Hasil SFX dan musik di telinga.** Resep di atas baru diperiksa lewat pengukuran sinyal, belum disetujui dengan mendengarkannya di HP. Perbarui tabelnya setelah dicoba.

## 9. Memulai game baru

Game baru sebaiknya menjadi kaset di *Tinbox*, karena layar, casing, suara, dan simpanannya sudah tersedia. Proyek terpisah hanya untuk game yang memang bukan bagian dari konsol ini.

### A. Kaset baru di Tinbox

1. **Buat folder `games/nama_game/`** dengan scene seperti ini. `Hud` harus bernama unik (`%Hud`), memenuhi layar, dan mengabaikan mouse.

   ```text
   MyGame       Node, MyGame.gd
   ├─ World3D   Node3D berisi WorldEnvironment, DirectionalLight3D, dan Camera3D
   ├─ Hud       Control
   └─ MyHud     Node, MyHud.gd
   ```

2. **Tulis gamenya.** `console` dan `id` sudah terisi sebelum `_ready()`.

   ```gdscript
   class_name MyGame
   extends Cartridge

   signal changed

   var is_playing := false
   var score := 0

   @onready var pad: ButtonPad = console.pad


   func _ready() -> void:
   	pad.a.set_caption("HIT")
   	pad.b.set_caption("GIVE UP")
   	pad.a.tapped.connect(_hit)
   	pad.b.tapped.connect(_finish)


   func press_start() -> void:
   	if is_playing:
   		return
   	is_playing = true
   	score = 0
   	console.audio.play(&"upgrade")
   	changed.emit()


   func _hit() -> void:
   	if is_playing:
   		score += 1
   		console.audio.play(&"hit")
   		changed.emit()


   func _finish() -> void:
   	if is_playing:
   		is_playing = false
   		console.save.record(id, score)
   		changed.emit()
   ```

3. **Tulis HUD-nya** dari potongan `GameHud`. Node di dalam scene mengenal gamenya lewat `owner`.

   ```gdscript
   class_name MyHud
   extends GameHud

   var _score: Label

   @onready var _game: MyGame = owner


   func _ready() -> void:
   	_score = UiStyle.label("", 2, UiStyle.AMBER)
   	_make_strip().add_child(_score)
   	_make_overlay()
   	var menu := _add_panel(&"title")
   	menu.offset_top = 14.0
   	menu.offset_bottom = -14.0
   	menu.add_child(UiStyle.label("MY GAME", 6))
   	_add_action(menu, "START", _game.press_start)
   	_add_guide_button(menu)
   	_add_spacer(menu)
   	_add_menu_footer(menu)
   	_game.changed.connect(_refresh)
   	_refresh()


   func _refresh() -> void:
   	_score.text = "%06d" % _game.score
   	_panels[&"title"].visible = not _game.is_playing
   ```

4. **Buat mainan untuk raknya,** satu `Node3D` setinggi sekitar 1–2 unit yang mewakili gamenya.

   ```gdscript
   extends Node3D


   func _init() -> void:
   	var toy := MeshInstance3D.new()
   	toy.mesh = MeshFactory.cube(1.0)
   	toy.material_override = MaterialFactory.lit()
   	toy.position.y = 0.5
   	add_child(toy)
   ```

5. **Daftarkan di `Cartridges.GAMES`:** `id`, `title`, `controls` (ditulis di rak), `color` label kaset, `scene`, `pad`, dan `emblem`. Scene ditulis sebagai alamat, bukan `preload`, supaya tidak saling memuat melingkar. Judul paling panjang 11 huruf, dan `controls` 22 huruf.

   Di rak, mainannya berdiri di depan kasetnya dan berputar saat dipilih. Ukurannya paling jauh 1,4 unit dari poros putar dan paling tinggi 2,3 unit, dengan alas di y = 0. Bentuknya harus langsung dikenali, karena warna label saja tidak cukup untuk membedakan 20 kaset. Kaset spesial ditambah `"is_special": true` dan berdiri di ujung daftar, lihat [bagian 11](#11-iklan-dan-game-spesial).
6. **Tambahkan tesnya** di `tests/smoke_test.gd`: satu bagian baru di `SECTIONS`. Uji `console` dan `shelf` sudah mencoba semua kaset di rak, sedangkan `_check_look()` dan `_check_menus_fit()` tinggal dipanggil.

Contoh lengkap: `games/tin_rally/` untuk game yang bergerak terus, `games/tin_cargo/` untuk game yang aturannya (`CargoDeck`) terpisah dari gambarnya (`CargoShip`), `games/tin_angler/` untuk game yang berjalan per babak, `games/tin_express/` untuk jalur tanpa ujung dengan perhentian, `games/tin_signal/` untuk papan yang diam lalu berpindah ke papan berikutnya, `games/tin_diner/` untuk game melayani di satu tempat yang latarnya bergeser, `games/tin_rocket/` untuk game dengan banyak alat ukur dan kontrol.

   Mulai dan mulai ulang selalu lewat `_add_action()` atau tombol START, karena keduanya melewati `Console.begin()`. Di sanalah iklan dan kunci game spesial diperiksa.

Kalau kontrolnya belum ada, buat turunan `ControlPad`: isi `parts` dengan bagian yang tenggelam dan muncul, lalu tulis `paint()`, `reset()`, `press()`, `drag()`, dan `lift()`.

### B. Proyek terpisah

#### Langkah 1: setelan proyek

| Setelan Godot | Nilai |
|---|---|
| Renderer (desktop dan mobile) | `gl_compatibility` |
| Ukuran viewport | 720×1280 |
| Stretch mode / aspect | `canvas_items` / `expand` |
| Orientasi | portrait |
| MSAA, FXAA, TAA | mati |

#### Langkah 2: salin file

Salin dokumen ini ke proyek baru, lalu file berikut dari `mobile-shooter-game/` dengan folder yang sama:

| File | Kegunaan | Yang perlu diubah |
|---|---|---|
| `shaders/psx_surface.gdshader`, `shaders/psx_screen.gdshader` | permukaan dan keluaran gambar PS1 | tidak ada |
| `scripts/ui/PsxScreen.gd` | layar kecil yang diperbesar, meneruskan sentuhan | `HUD_SIZE` kalau menunya lebih besar |
| `scripts/ui/UiStyle.gd`, `scripts/ui/TapButton.gd` | warna, label, dan tombol piksel | tidak ada |
| `scripts/procedural/PixelFont.gd` | font piksel | tambah karakter bila perlu |
| `scripts/procedural/MaterialFactory.gd` | material dan tekstur bintik | tidak ada |
| `scripts/procedural/MeshFactory.gd` | balok, kerucut, dan segitiga datar | ganti model sesuai tema |
| `scripts/procedural/TerrainPatch.gd` | tanah bersudut, dibuat sebaris demi sebaris | tidak ada |
| `scripts/procedural/AudioSynth.gd` | sintesis dan pemutar suara | `build()`, `MIX`, `LOOPS`, `AMBIENT` |
| `scripts/procedural/MusicPlayer.gd` | pemutar musik yang dibuat sambil jalan, dibutuhkan `AudioSynth` | tidak ada |

Setelah menyalin, jalankan Godot sekali dengan `--import` atau buka editornya, supaya nama kelasnya dikenali.

#### Langkah 3: scene pertama

Buat scene dengan satu node `Control`, lalu pasang skrip ini. Hasilnya satu prajurit yang berputar di atas tanah, dengan judul dan tombol bersuara.

```gdscript
extends Control

var _audio := AudioSynth.new()
var _soldier := MeshInstance3D.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var picture := SubViewport.new()
	picture.own_world_3d = true
	picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var screen := PsxScreen.new()
	screen.add_child(picture)
	add_child(screen)
	add_child(_audio)
	_audio.build()
	_build_world(picture)
	_build_menu(picture)


func _process(delta: float) -> void:
	_soldier.rotate_y(delta)


func _build_world(picture: SubViewport) -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.29, 0.32, 0.18)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.72, 0.78, 0.86)
	world.environment.ambient_light_energy = 0.55
	picture.add_child(world)

	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.96, 0.61, 0)
	sun.light_color = Color(1, 0.93, 0.8)
	sun.light_energy = 1.1
	picture.add_child(sun)

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 12.0
	camera.rotation.x = deg_to_rad(-65.0)
	camera.position = camera.basis.z * 24.0
	picture.add_child(camera)

	var ground := MeshInstance3D.new()
	ground.mesh = TerrainPatch.new(26, 40,
			func(_x: float, _z: float) -> float: return randf_range(-0.05, 0.0),
			func(x: float, _z: float) -> Color: return Color("6b6253") if absf(x) < 3.0 else Color("5a6238"),
			func(_z: float) -> float: return 0.34).build()
	ground.material_override = MaterialFactory.lit()
	ground.position.z = -20.0
	picture.add_child(ground)

	_soldier.mesh = MeshFactory.infantry_upper(MeshFactory.Kind.PLAYER)
	_soldier.material_override = MaterialFactory.lit()
	_soldier.position.y = 0.62
	picture.add_child(_soldier)


func _build_menu(picture: SubViewport) -> void:
	var menu := VBoxContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.offset_top = 40.0
	menu.add_theme_constant_override("separation", 10)
	menu.add_child(UiStyle.label("NEW GAME", 4))
	var button := UiStyle.button("PLAY", 3)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.tapped.connect(func() -> void: _audio.play(&"upgrade"))
	menu.add_child(button)
	picture.add_child(menu)
```

#### Langkah 4: casing konsol

Salin seluruh folder `scripts/console/` dan `shaders/`, ditambah `scenes/Main.tscn`, `scripts/ui/GameHud.gd`, dan `games/home/`. Lalu ganti isi `Cartridges.GAMES` dan nama di casing (`ConsoleLayout.gd`, `HomeHud.gd`).

#### Langkah 5: tes

Salin bagian `artstyle`, `assets`, dan `sound` (juga `places` kalau tempatnya berganti) dari `tests/smoke_test.gd`, lalu sesuaikan nama node-nya.

### C. Jebakan yang pernah kejadian

- **Titik sudut yang menempel ke piksel membuka celah tipis** di antara balok yang berjajar, dan langit terlihat dari sana. Pasang satu bidang gelap di belakangnya, dan buat sambungannya sedikit bertumpuk.
- **Shader baru dirakit saat pertama kali digambar,** dan itu bisa membekukan game lebih dari setengah detik. `Console._warm_up()` menggambar semua jenis di `MaterialFactory.all_kinds()` selagi layar gelap, jadi jenis material baru harus ditambahkan ke sana. `draw_line()` di HUD juga memakai shader sendiri yang tidak dipakai hal lain, jadi pakai `draw_polyline()`. Viewport tambahan dengan lampu sendiri harus digambar sekali selagi layar gelap.
- **Tombol harus `TapButton`, dan pakai sinyal `tapped`.** `Button` biasa tidak bereaksi pada klik mouse di dalam gambar, dan mengabaikan sentuhan kalau jari lain sedang memegang stick.
- **Menu yang melebihi `HUD_SIZE` meluber keluar gambar** di layar kecil. Kalau menunya bertambah besar, naikkan `HUD_SIZE`.
- **Coba juga di jendela kecil,** misalnya panel Game di editor. Bug ukuran teks pernah lolos karena hanya dites di ukuran HP.
- **Mesh dan material dipakai bersama.** Jangan mengubah isinya, ganti `material_override` pada node-nya.
- **Alpha 0 pada warna vertex berarti air.** `psx_surface` membuat permukaannya berkilau, jadi warna benda biasa harus beralpha 1. Kilaunya berulang tiap 4,83 unit pada sumbu z. Kalau potongan air disambung sepanjang sumbu itu, panjangnya harus kelipatan angka itu (`TAU / 1.3`), kalau tidak sambungannya terlihat sebagai garis.
- **Jangan membuat tanah sekaligus di tengah permainan.** Panggil `TerrainPatch.build_row()` sekali per langkah, `build()` hanya saat memuat.
- **Jendela *headless* berbentuk persegi.** Tes yang mengukur tata letak harus memakai `root.content_scale_aspect = CONTENT_SCALE_ASPECT_KEEP`.
- **`SubViewportContainer` meneruskan tiap tombol keyboard dua kali** ke dalam gambar, jadi tombol jeda langsung melanjutkan lagi. `PsxScreen` meneruskannya sendiri satu kali. Jangan hapus `_propagate_input_event()` di sana.
- **`VirtualJoystick` sudah dipakai Godot 4.8** sebagai nama kelas bawaan. Skrip stick di sini bernama `TouchStick`.

## 10. Daftar periksa

Butir bertanda ⚙ diperiksa otomatis oleh `tests/smoke_test.gd`. Sisanya diperiksa dengan mata dan telinga, di HP sungguhan.

**Gambar**

- [ ] ⚙ Lebar gambar 300–400 px di HP, tanpa anti-aliasing, filter *nearest*
- [ ] ⚙ Semua objek bercahaya memakai material PS1
- [ ] ⚙ Jumlah segitiga karakter, kendaraan, dan prop di bawah batas
- [ ] ⚙ Tidak ada file gambar, model, atau audio dari luar
- [ ] ⚙ Tiap jenis musuh punya model sendiri, bukan hanya beda warna
- [ ] Tiap jenis musuh bisa dibedakan dari bentuknya saat ramai
- [ ] ⚙ Serpihan musuh tidak sewarna peluru musuh
- [ ] ⚙ Warna tanah di semua tempat tetap kusam
- [ ] ⚙ Tempat baru dimulai di luar layar, dan tanah, cahaya, serta lebar jalurnya berubah bertahap
- [ ] ⚙ Tidak ada bangunan di dalam jalur
- [ ] Peluru langsung terlihat di atas semua jenis tanah
- [ ] Tiap tempat bisa dikenali tanpa membaca namanya

**Menu dan teks**

- [ ] ⚙ Semua menu muat di gambar terkecil
- [ ] ⚙ Semua teks memakai font piksel dan semua karakternya tersedia
- [ ] Teks 1× masih terbaca

**Suara**

- [ ] ⚙ Tidak pecah, maksimal 0,5 detik, dan berakhir di nol
- [ ] ⚙ Pemain terluka paling keras, suara yang sering berulang minimal 6 dB di bawahnya, dan suara yang terus menyala serta musik minimal 12 dB
- [ ] ⚙ Tembakan musuh lebih pelan dan lebih gelap daripada tembakan pemain
- [ ] ⚙ Tombol mati suara tersimpan, dan suara berhenti di latar belakang
- [ ] Enak didengar lewat speaker HP selama beberapa menit

**Iklan dan game spesial**

- [ ] ⚙ Iklan hanya setelah permainan tamat, tidak sebelum permainan kedua, dan paling banyak satu tiap empat menit
- [ ] ⚙ Setelah membayar tidak ada iklan lagi, dan pilihannya tersimpan
- [ ] ⚙ Game spesial yang terkunci bisa ditonton tapi tidak bisa dimulai
- [ ] Membeli, membatalkan, dan memulihkan sudah dicoba di HP dengan akun penguji
- [ ] ID iklan percobaan sudah diganti

**Casing**

- [ ] ⚙ Tiap game punya set kontrol sendiri, dan tidak ada yang menutupi START
- [ ] ⚙ Kaset bisa dimasukkan, dimainkan, dan dicabut lagi tanpa sisa
- [ ] ⚙ Skor terbaik tersimpan terpisah untuk tiap game
- [ ] Terlihat seperti mainan plastik, bukan logam
- [ ] Tidak ada logo atau nama merek asli

## 11. Iklan dan game spesial

*Tinbox* gratis dan beriklan. Satu kali bayar menghilangkan iklan dan membuka lima game spesial di ujung rak. Kodenya ada di `scripts/shop/`.

### Wajib

- **Iklan hanya muncul di jeda antarpermainan:** setelah permainan tamat dan skornya terlihat, saat pemain menekan RESTART atau EJECT. Tidak pernah saat sedang bermain, saat jeda, saat aplikasi dibuka, atau saat menjelajahi rak. Google Play melarang iklan layar penuh yang muncul tiba-tiba di tengah atau di awal permainan.
- **Tidak sering.** Yang pertama paling cepat setelah permainan kedua, lalu paling banyak satu tiap empat menit (`AdBreaks`).
- **Iklannya aman untuk anak-anak:** rating G dan tidak dipersonalisasi (`ShopConfig.IS_FOR_CHILDREN`). Tampilan mainan bisa membuat toko menganggap anak-anak termasuk pemainnya.
- **Harga dan isinya disebut sebelum membeli,** dan harganya selalu dari toko, tidak ditulis di kode.
- **Selalu ada tombol untuk memulihkan pembelian,** dan tombol NOT NOW yang sama mudahnya ditekan.
- Yang sudah dibayar tidak pernah diambil lagi hanya karena tokonya sedang tidak bisa dihubungi.
- Game spesial tidak pernah terlihat rusak atau kosong. Kasetnya tetap bisa dimasukkan dan ditonton, hanya tombol START-nya berbunyi UNLOCK.

### Patokan

| Hal | Nilai |
|---|---|
| Kaset spesial | rangka emas, gembok selama belum dibuka, tulisan SPECIAL GAME, tombol WATCH |
| Tombol NO ADS | di kanan atas rak, hilang setelah membayar |
| Layar penawaran | `Offer`, di dalam gambar, memakai `UiStyle` seperti menu lain |
| Lambang mata uang di `PixelFont` | `$ € £ ¥`. Harga yang memakai huruf lain tidak ditulis di tombol, karena jendela toko tetap menampilkannya |

### Yang harus disiapkan sebelum rilis

Selama plugin belum dipasang, versi *debug* memakai toko dan iklan mainan, sedangkan versi rilis tidak menjual apa pun dan tidak menampilkan iklan.

1. **Pasang plugin pembayaran** [godot-iap](https://github.com/hyodotdev/godot-iap) ke `addons/godot-iap/`, lalu nyalakan di *Project Settings → Plugins*. `IapStoreLink` memakainya.
2. **Pasang plugin iklan** [Godot AdMob dari Poing Studios](https://github.com/poingstudios/godot-admob-plugin) ke `addons/admob/`, beserta pustaka Android dan iOS-nya. `AdMobLink` memakainya. Pastikan versinya mendukung Godot 4.8.
3. **Buat produknya** di Play Console dan App Store Connect: sekali beli, bukan langganan, dengan ID `tinbox_full`. Kalau ID-nya lain, ganti `ShopConfig.PRODUCT`.
4. **Buat unit iklan** *interstitial* di AdMob untuk Android dan iOS, lalu ganti `ShopConfig.AD_UNITS`. Yang ada sekarang ID percobaan dari Google. ID aplikasi AdMob diisi di setelan plugin. Jangan pernah menekan iklan sungguhan milik sendiri, pakai ID percobaan selama mencoba.
5. **Tentukan usia pemain** di Play Console. Kalau anak-anak termasuk di dalamnya, berlaku [kebijakan Families](https://support.google.com/googleplay/android-developer/answer/9893335): hanya jaringan iklan yang disetujui untuk Families, dan layar usia netral kalau pemainnya campuran. Aplikasi di kategori Kids App Store juga butuh kunci orang tua sebelum pembelian.
6. **Siapkan kebijakan privasi** dan isi formulir data di kedua toko.
7. **Coba di HP** dengan akun penguji: beli, batal, bayar tertunda, pasang ulang lalu pulihkan, dan main tanpa internet. Pembelian di Google yang tidak dikonfirmasi dalam tiga hari dikembalikan uangnya. `IapStoreLink` sudah mengirim konfirmasinya, tapi belum pernah dicoba dengan plugin aslinya.

Aturan toko bisa berubah, jadi baca lagi halaman [iklan](https://support.google.com/googleplay/android-developer/answer/9857753) dan [Families](https://support.google.com/googleplay/android-developer/answer/9893335) sebelum rilis.
