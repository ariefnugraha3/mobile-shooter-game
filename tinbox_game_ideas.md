# Rencana 20 game Tinbox

Target: 15 kaset gratis dan 5 kaset spesial di rak Tinbox. Semuanya sudah jadi.

Aplikasinya gratis dan beriklan. Satu kali bayar menghilangkan iklan dan membuka kelima kaset spesial. Aturan iklan dan yang harus disiapkan sebelum rilis ada di [art_and_sound_style_guide.md](art_and_sound_style_guide.md) bagian 11.

- Tampilan, suara, dan cara memasang kaset: [art_and_sound_style_guide.md](art_and_sound_style_guide.md), terutama bagian 9A dan 9C.
- Struktur kode dan cara menjalankan tes: [CLAUDE.md](CLAUDE.md).

## Status

| # | Game | Jenis | Kontrol | Status |
|---|---|---|---|---|
| 1 | Tin Platoon | tembak-tembakan | dua stick | jadi |
| 2 | Tin Rally | balapan | setir, dua pedal | jadi |
| 3 | Tin Cargo | keseimbangan | tuas geser, tombol DROP | jadi |
| 4 | Tin Angler | memancing | engkol, tombol joran | jadi |
| 5 | Tin Express | simulasi kereta | tuas gas, tuas rem, peluit | jadi |
| 6 | Tin Signal | teka-teki waktu nyata | empat sakelar jungkit | jadi |
| 7 | Tin Diner | melayani pesanan | enam tombol bahan, bel | jadi |
| 8 | Tin Vault | ketelitian dan sembunyi | kenop putar, tombol tahan | jadi |
| 9 | Tin Copter | penyelamatan | tuas naik-turun, stick | jadi |
| 10 | Tin Pinball | pinball | dua tombol sirip, pelatuk tarik | jadi |
| 11 | Tin Marble | kelereng | bola gulir | jadi |
| 12 | Tin Boxer | tinju | dua tombol pukul, geseran tangkis | jadi |
| 13 | Tin Fire | pemadam kebakaran | dua pedal pompa, tuas arah | jadi |
| 14 | Tin Castle | bertahan dengan ketapel | ketapel tarik-lepas, tiga tombol muatan | jadi |
| 15 | Tin Beat | irama | empat pad drum | jadi |
| 16 | Tin Kite, spesial | adu layang-layang | tali yang ditarik dan dilepas | jadi |
| 17 | Tin Trapeze, spesial | akrobat udara | batang yang digenggam dan digeser | jadi |
| 18 | Tin Central, spesial | menyambungkan telepon | delapan lubang dan empat kabel | jadi |
| 19 | Tin Safari, spesial | memotret | bidang bidik, roda zoom, rana | jadi |
| 20 | Tin Rocket, spesial | menjaga banyak alat sekaligus | tuas, kenop, sakelar, pompa, tali | jadi |

Ganti statusnya menjadi `dikerjakan` atau `jadi` setiap kali ada kemajuan.

**Sisanya:** tidak ada.

## Yang harus dibereskan

- [x] **Rombak rak.** Sudah jadi lemari dengan tiga kaset per baris. D-pad ke empat arah, kaset bisa diketuk langsung, dan rak bisa digeser. Dengan 20 game, kaset mana pun paling jauh empat tekanan.
- [x] **Putuskan aturan musik.** Ada di panduan gaya bagian 7: musik hanya untuk game yang memainkannya, dan lagunya dikarang oleh kode.
- [ ] **Pasang plugin iklan dan pembayaran.** Langkahnya ada di panduan gaya bagian 11. Selama belum dipasang, versi *debug* memakai toko dan iklan mainan.
- [ ] **Coba di HP sungguhan.** Belum ada satu pun game yang dicoba di HP. Yang paling perlu dicoba: ukuran kontrol, suara di speaker HP, dan keterlambatan suara di Tin Beat.

## Aturan untuk semua game

- Satu game punya satu set kontrol sendiri, dan semua kontrol di papan berfungsi.
- Tidak ada akhir cerita. Kesulitannya naik terus, jadi setiap permainan pasti berakhir.
- Harus bisa dimainkan dengan suara mati. Petunjuk dari suara selalu punya pasangan di gambar.
- Warna tidak boleh jadi satu-satunya pembeda. Tambahkan bentuk atau simbol.
- Tempatnya berganti perlahan, tidak pernah tiba-tiba.
- Kesulitan diukur dengan bot. Patokan awal: pemain ceroboh 1,5–4 menit, rata-rata 4–8 menit, mahir lebih lama.
- Sebelum menulis kode, bandingkan idenya dengan game terkenal yang sejenis. Kalau orang langsung menyebut nama game itu saat melihat gambarnya, ubah dulu idenya. Tin Cargo pernah harus dibuat ulang karena terlalu mirip Tetris.

## Rincian ide

Nama set kontrol di bawah ini hanya usulan. Bagian yang sudah ada di `mobile-shooter-game/scripts/console/pads/` disebut supaya bisa dipakai ulang.

### 4. Tin Angler (`tin_angler`)

- **Inti:** lempar kail, tunggu umpan disambar, sentak, lalu gulung. Gulung saat ikan lelah, kendurkan saat ia melawan.
- **Kontrol:** `ReelPad`. Engkol yang diputar jempol, dan tombol sentak. Engkolnya bisa berangkat dari `SteeringWheel`, tapi tanpa batas putaran.
- **Makin sulit:** ikan makin kuat dan makin sering melawan, senar makin cepat tegang.
- **Berakhir:** tiga ikan lolos, entah karena senar putus, kail terlepas, senar habis, atau terlambat menyentak.
- **Tempat:** kolam desa, sungai, rawa malam, laut lepas, danau beku.
- **Penentu rasa:** ketegangan senar terbaca dari lengkung joran dan warna senar, bukan hanya dari meteran. Kunci putar di punggung ikan menunjukkan kapan harus menggulung.
- **Hasil:** sudah jadi, lihat bagian Tin Angler di CLAUDE.md.

### 5. Tin Express (`tin_express`)

- **Inti:** masinis yang harus berhenti pas di peron dan tepat waktu, tanpa mengguncang penumpang.
- **Kontrol:** `ThrottlePad`. Tuas gas bertingkat, tuas rem, dan peluit untuk mengusir sapi dari rel. `SlideLever` bisa diputar tegak dan diberi tingkatan.
- **Makin sulit:** jarak antarstasiun, tanjakan, turunan, dan jadwal makin ketat.
- **Berakhir:** waktu cadangan habis. Berhenti dengan pas menambah waktu.
- **Tempat:** jalur gunung, kota, pantai, jembatan panjang.
- **Pakai ulang:** cara `RallyTrack` membuat jalan tanpa ujung.
- **Mirip dengan:** *Densha de Go!*. Dibedakan dengan kereta uap kaleng yang dilihat dari luar, bukan dari kabin.
- **Penentu rasa:** palang di atas rel menunjukkan di mana kereta akan berhenti. Penumpang duduk di gerbong terbuka, dan topinya terbang kalau terguncang.
- **Hasil:** sudah jadi, lihat bagian Tin Express di CLAUDE.md.

### 6. Tin Signal (`tin_signal`)

- **Inti:** penjaga menara di langsiran mainan. Gerbong pembawa mainan meluncur dari atas, dan tiap jalur merangkai tiga gerbong yang sama. Kalau penuh, keretanya berangkat dan papan jalurnya minta mainan lain.
- **Kontrol:** `SwitchPad`. Empat sakelar jungkit, satu untuk tiap percabangan di layar, dengan urutan yang sama.
- **Makin sulit:** gerbong makin rapat dan makin cepat, datang berdua atau bertiga, dan ada yang berkunci putar yang melaju lebih kencang.
- **Berakhir:** tiga lampu sinyal padam. Salah jalur dan tabrakan masing-masing memadamkan satu, pekarangan tanpa kesalahan menyalakan satu lagi.
- **Tempat:** stasiun kecil, pabrik, pelabuhan, kota malam, pekarangan salju. Tiap tempat punya susunan rel sendiri.
- **Mirip dengan:** *Train of Thought* dari Lumosity, yang mengantar kereta warna-warni ke rumah berwarna sama. Dibedakan dengan merangkai kereta, papan yang terus berganti, mainan yang dikenali dari bentuknya, dan sakelar sungguhan di papan kontrol.
- **Penentu rasa:** nomor di gambar sama dengan nomor di sakelar, dan panah di atas rel menunjukkan ke mana sakelar mengarah.
- **Hasil:** sudah jadi, lihat bagian Tin Signal di CLAUDE.md.

### 7. Tin Diner (`tin_diner`)

- **Inti:** pesanan datang sebagai gambar bertumpuk. Tekan bahannya dengan urutan yang benar, lalu bunyikan bel.
- **Kontrol:** `KitchenPad`. Enam tombol bahan bergambar dan satu bel saji.
- **Makin sulit:** tumpukan makin tinggi, pelanggan makin banyak dan makin tidak sabar.
- **Berakhir:** tiga pelanggan pergi tanpa makan.
- **Tempat:** warung pinggir jalan, kantin stasiun, kapal, pasar malam.
- **Perhatikan:** enam tombol harus tetap besar. Lubang speaker kiri disembunyikan supaya muat di HP kecil.
- **Mirip dengan:** *BurgerTime* dan *Cook, Serve, Delicious!*. Dibedakan dengan pelanggan robot kaleng yang makan mur, roda gigi, per, baterai, magnet, dan lampu.
- **Penentu rasa:** pesanan tergantung sebagai tiket di atas kepala pemesannya, dan mata robot berubah dari hijau ke merah saat sabarnya habis.
- **Hasil:** sudah jadi, lihat bagian Tin Diner di CLAUDE.md.

### 8. Tin Vault (`tin_vault`)

- **Inti:** putar kenop sampai kuncinya terasa pas, dari getaran jarum dan bunyi klik. Lepaskan dan diam saat senter penjaga lewat.
- **Kontrol:** `DialPad`. Kenop putar besar, dan tombol tahan untuk bersembunyi. Kenopnya bisa berangkat dari `SteeringWheel`.
- **Makin sulit:** angka kombinasi makin banyak, celahnya makin sempit, penjaga makin sering lewat.
- **Berakhir:** ketahuan penjaga.
- **Tempat:** toko tua, museum, kereta, kapal pesiar.
- **Perhatikan:** harus tetap bisa dimenangkan tanpa suara, jadi getaran jarumnya wajib jelas.
- **Mirip dengan:** permainan kecil membobol brankas di game pencurian seperti *Sly Cooper*. Dibedakan dengan tikus kaleng yang mencuri keju, bersembunyi di bawah kaleng, dan pernya makin habis.
- **Hasil:** sudah jadi. Yang mengakhiri permainan bukan ketahuan, tapi per tikus yang habis: ketahuan memotong per, brankas yang terbuka memutarnya lagi. Lihat bagian Tin Vault di CLAUDE.md.

### 9. Tin Copter (`tin_copter`)

- **Inti:** jemput orang dari atap saat banjir naik, lalu antar ke tempat aman. Makin banyak penumpang, makin berat dikendalikan.
- **Kontrol:** `CopterPad`. Tuas tenaga tegak yang diam di tempat terakhir, dan stick kecil untuk condong. Pakai ulang `SlideLever` dan `TouchStick`.
- **Makin sulit:** angin, hujan, air naik lebih cepat, atap makin kecil.
- **Berakhir:** jatuh atau bensin habis. Mengantar orang menambah bensin.
- **Tempat:** desa, kota, pelabuhan, lembah gunung.
- **Mirip dengan:** *Choplifter*. Dibedakan dengan pandangan dari belakang atas, tidak ada tembak-menembak maupun mendarat, dan penumpang yang bergelantungan di tangga tali.
- **Hasil:** sudah jadi. Satu penumpang beratnya persis satu takik tuas. Jatuh tidak langsung mengakhiri permainan, tapi memotong bensin dan menjatuhkan penumpang paling bawah. Lihat bagian Tin Copter di CLAUDE.md.

### 10. Tin Pinball (`tin_pinball`)

- **Inti:** meja pinball bertema yang berganti tiap kali semua targetnya kena.
- **Kontrol:** `FlipperPad`. Dua tombol sirip dan pelatuk yang ditarik lalu dilepas.
- **Makin sulit:** meja lebih curam, bola lebih cepat, celah tengah lebih lebar.
- **Berakhir:** tiga bola hilang.
- **Tempat:** meja bertema sirkus, tambang, kapal, luar angkasa.
- **Perhatikan:** fisika bolanya dihitung sendiri dalam langkah kecil, supaya bola tidak menembus sirip.
- **Mirip dengan:** pinball sebagai jenis permainan bebas dipakai, tapi nama, susunan, dan tokoh meja terkenal tidak. Dibedakan dengan bola yang memanjat: begitu semua mainan roboh, palka terbuka dan melempar bola ke meja di atasnya.
- **Hasil:** sudah jadi, dengan lima meja (ditambah rumah hantu). Lihat bagian Tin Pinball di CLAUDE.md.

### 11. Tin Marble (`tin_marble`)

- **Inti:** gelindingkan kelereng di jalur sempit di atas awan, lewati celah dan penghalang yang bergerak.
- **Kontrol:** `BallPad`. Satu bola gulir besar yang diputar jempol dan masih berputar sebentar setelah dilepas.
- **Makin sulit:** jalur makin sempit, makin miring, dan waktunya makin ketat.
- **Berakhir:** waktu habis. Jatuh memotong waktu.
- **Tempat:** taman langit, atap kota, gua es, pabrik mainan.
- **Mirip dengan:** *Marble Madness*. Buat sendiri bentuk jalur, sudut kamera, dan musuhnya.
- **Hasil:** sudah jadi. Kameranya di belakang kelereng, jalurnya tidak pernah habis, dan yang dibawa ke lonceng adalah barisan kelereng kecil. Lihat bagian Tin Marble di CLAUDE.md.

### 12. Tin Boxer (`tin_boxer`)

- **Inti:** baca ancang-ancang lawan, tangkis di sisi yang benar, lalu balas saat ia terbuka.
- **Kontrol:** `GuardPad`. Tombol pukul kiri dan kanan, dan geseran tangkis kiri, tengah, kanan.
- **Makin sulit:** ancang-ancang lebih singkat, ada tipuan, dan pukulannya beruntun.
- **Berakhir:** KO.
- **Tempat:** sasana kampung, pasar malam, atap gedung, stadion.
- **Mirip dengan:** *Punch-Out!!*. Pakai robot kaleng putar buatan sendiri sebagai petinju, dan jangan meniru sudut pandang serta gerak lawannya.
- **Hasil:** sudah jadi. Dilihat dari mata sendiri, tangkisannya tutup panci di rel, dan lawannya ketel, pemanggang roti, jam weker, lentera, gramofon, serta setrika. Ringnya di atas gerobak yang jalan terus. Lihat bagian Tin Boxer di CLAUDE.md.

### 13. Tin Fire (`tin_fire`)

- **Inti:** jaga tekanan air dengan memompa bergantian sambil mengarahkan semprotan ke jendela yang terbakar.
- **Kontrol:** `PumpPad`. Dua pedal pompa yang ditekan bergantian, dan tuas arah. Pakai ulang `PadButton.pedal()` dan `SlideLever`.
- **Makin sulit:** api menjalar lebih cepat, gedung lebih tinggi, angin bertiup.
- **Berakhir:** gedung habis terbakar.
- **Tempat:** rumah desa, ruko, pabrik, menara.
- **Perhatikan:** memompa terus melelahkan jempol. Beri jeda antargedung dan jangan menuntut tekanan yang sangat cepat.
- **Hasil:** sudah jadi. Satu pijakan menaikkan air satu lantai, menahan pedal menjaganya di sana. Rata-rata cukup satu pijakan per detik. Lihat bagian Tin Fire di CLAUDE.md.

### 14. Tin Castle (`tin_castle`)

- **Inti:** pertahankan gerbang benteng dari pasukan mainan dengan ketapel.
- **Kontrol:** `SlingPad`. Tali yang ditarik ke bawah lalu dilepas untuk arah dan tenaga, dan tombol ganti batu.
- **Makin sulit:** pasukan lebih banyak, ada perisai, menara dorong, dan pendobrak.
- **Berakhir:** gerbang jebol.
- **Tempat:** padang rumput, salju, gurun, tepi laut.
- **Mirip dengan:** *Angry Birds* dari kontrolnya. Bedakan dengan musuh yang terus datang, bukan bangunan yang dirobohkan.
- **Hasil:** sudah jadi. Tiga muatan dengan tombol sendiri, masing-masing cocok untuk musuh yang berbeda, dan bentengnya beroda. Lihat bagian Tin Castle di CLAUDE.md.

### 15. Tin Beat (`tin_beat`)

- **Inti:** pemain drum di barisan mainan. Pukul pad yang tepat saat penandanya sampai, dan barisan ikut berjalan sesuai irama.
- **Kontrol:** `DrumPad`. Empat pad drum dengan bunyi berbeda.
- **Makin sulit:** tempo naik, polanya makin rapat, dan ada pukulan ganda.
- **Berakhir:** barisan bubar karena terlalu sering meleset.
- **Tempat:** alun-alun, pantai, jalan kota, kota malam.
- **Perhatikan:** iramanya harus dibuat lewat kode. Suara di HP Android bisa terlambat, jadi perlu layar penyesuaian waktu.
- **Mirip dengan:** *Guitar Hero* dari penanda yang mendekat, dan *Patapon* dari barisan yang ikut irama. Dibedakan dengan tong kotak musik yang berputar dengan pin di atasnya, tanpa gitar dan tanpa perintah lewat irama.
- **Hasil:** sudah jadi, dengan lima tempat dan lima lagu yang dikarang oleh kode. Penyesuaian waktunya ada di tombol SYNC pada menu. Lihat bagian Tin Beat di CLAUDE.md.

### 16. Tin Kite (`tin_kite`, spesial)

- **Inti:** adu layang-layang dari atas becak. Tarik talinya untuk melaju ke arah hidung layang-layang, lepas supaya ia berputar, dan potong tali lawan dengan melintasinya sambil menarik.
- **Kontrol:** `KitePad`. Satu tali yang ditarik jempol di mana saja di papan.
- **Makin sulit:** lawan makin tajam dan makin kuat, ada empat bentuk lawan.
- **Berakhir:** benang sendiri putus. Menangkap layang-layang yang jatuh memperbaiki benangnya.
- **Tempat:** kampung, sawah, tepi laut, kota tua, bukit senja.
- **Mirip dengan:** adu layangan adalah permainan rakyat dan tidak dimiliki siapa pun.
- **Hasil:** sudah jadi. Lihat bagian Tin Kite di CLAUDE.md.

### 17. Tin Trapeze (`tin_trapeze`, spesial)

- **Inti:** monyet kaleng berayun, melepas, bersalto, dan menangkap batang berikutnya.
- **Kontrol:** `TrapezePad`. Tahan dan geser untuk berayun, lepas untuk terbang, sentuh lagi untuk menangkap.
- **Makin sulit:** jarak makin lebar, batang pendek, batang berjalan, dan teman yang juga berayun.
- **Berakhir:** penonton bosan. Jatuh ke jaring hanya mengurangi tepuk tangan.
- **Tempat:** pasar malam, atap kota, pelabuhan, pantai, pasar malam di malam hari.
- **Hasil:** sudah jadi. Lihat bagian Tin Trapeze di CLAUDE.md.

### 18. Tin Central (`tin_central`, spesial)

- **Inti:** gurita menjaga sentral telepon. Yang menelepon menunjukkan gambar rumah yang dicari, pemain memasang kabel di antara keduanya, lalu mencabutnya setelah mereka selesai.
- **Kontrol:** `JackPad`. Delapan lubang yang letaknya sama dengan rumah di gambar.
- **Makin sulit:** telepon makin rapat, kesabaran makin pendek, ada panggilan darurat.
- **Berakhir:** lima sekring habis.
- **Tempat:** bukit tua, teluk putih, desa jamur, gunung salju, atap malam.
- **Mirip dengan:** *Hello Operator*. Dibedakan dengan gurita, gambar sebagai alamat, dan kota yang berganti.
- **Hasil:** sudah jadi. Lihat bagian Tin Central di CLAUDE.md.

### 19. Tin Safari (`tin_safari`, spesial)

- **Inti:** potret hewan putar yang diminta kartu, saat ia melakukan yang diminta.
- **Kontrol:** `CameraPad`. Bidang untuk membidik, roda zoom, dan rana.
- **Makin sulit:** kartu makin cepat habis, hewan makin lincah.
- **Berakhir:** film habis. Foto yang tepat memberi film lagi.
- **Tempat:** padang rumput, oasis, hamparan es, hutan, hutan malam, masing-masing dengan hewannya.
- **Mirip dengan:** *Pokémon Snap*. Dibedakan dengan kunci putar yang memberi tanda, kartu pesanan, dan film sebagai nyawa.
- **Hasil:** sudah jadi. Fotonya benar-benar dipotret, dan yang terbaik ditampilkan di akhir. Lihat bagian Tin Safari di CLAUDE.md.

### 20. Tin Rocket (`tin_rocket`, spesial)

- **Inti:** jaga lima jarum tetap di hijau, padahal masing-masing bergeser dengan caranya sendiri.
- **Kontrol:** `RocketPad`. Lima kontrol yang berbeda jenis, masing-masing tepat di bawah alat ukurnya.
- **Makin sulit:** alatnya bangun satu per satu, jarumnya makin cepat, dan batu datang mengacaukan salah satunya.
- **Berakhir:** badan roket habis karena jarum terlalu lama di merah. Bebek pilotnya turun dengan parasut.
- **Tempat:** langit rumah, laut awan, orbit, padang bulan, cincin manik, awan bintang.
- **Mirip dengan:** *Spaceteam* dan *Bop It* dari banyaknya kontrol. Dibedakan karena tidak ada perintah, pemain membaca sendiri jarumnya.
- **Hasil:** sudah jadi. Lihat bagian Tin Rocket di CLAUDE.md.

## Cara menambah game lagi

1. Tambahkan barisnya di tabel dengan status `dikerjakan`.
2. Tulis dulu aturan rincinya, terutama kapan kalah dan apa yang membuatnya makin sulit.
3. Ikuti resep kaset baru di panduan gaya bagian 9A, lalu tambahkan tesnya.
4. Buat bot, lalu ukur lama mainnya untuk pemain ceroboh, rata-rata, dan mahir.
5. Perbarui tabel di atas dan bagian game itu di CLAUDE.md.

Raknya memuat berapa pun kaset, dan batas empat tekanan diuji dengan 20 game. Kalau ditambah lagi, batas itu perlu dilihat ulang.
