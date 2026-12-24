# Game Design Document (GDD): *Tin Platoon*

Dokumen ini dirancang deterministik dan siap dieksekusi langsung oleh AI coding agent maupun developer untuk **Godot 4++** (target **Android & iOS**), dengan **100% aset prosedural via kode** (tanpa file 2D/3D/audio eksternal).

## 1. High Concept & Scope MVP

* **Genre:** Endless Top-Down / Semi-Top-Down Twin-Stick Shooter (inspirasi *1944: The Loop Master*, dipindah ke pertempuran infanteri darat).

* **Platform & Renderer:** Android & iOS; Godot 4++ dengan renderer **Compatibility** (OpenGL ES 3) dan orientasi **Portrait** (`720×1280` / `9:16` *canvas scale*, `expand`).

* **Layout Bergaya Game Boy (Split Screen Vertikal):**
  * **Bagian Atas (~58%–62% tinggi layar):** Layar *gameplay* utama di dalam `SubViewportContainer` / `SubViewport` dengan bingkai *bezel* tipis bergaya konsol *handheld* retro (dibuat dengan `StyleBoxFlat` prosedural). Karena area permainan terpisah dari area sentuh, **jempol pemain tidak pernah menutupi karakter atau peluru**.
  * **Bagian Bawah (~38%–42% tinggi layar):** Deck kontrol fisik virtual berwarna solid kontras rendah (ala bodi konsol *handheld*) yang menampung joystick kiri (gerak), joystick kanan / pad bidik-tembak, dan HUD ringkas jika diperlukan.

* **Zero External Assets Rule:** Dilarang memuat `.png`, `.jpg`, `.glb`, `.gltf`, `.obj`, `.wav`, `.ogg`, atau `.mp3`. Semua *mesh*, material, partikel, UI *style*, dan SFX dibangkitkan secara programatik saat *runtime*.

* **Core Loop MVP:**

  * Player (infanteri jalan kaki) terus "melaju ke depan" lewat *scrolling* dunia, tetapi bebas bergerak **kiri, kanan, maju, mundur** di dalam *viewport*.

  * **Tidak ada dodge / dash / i-frame.** Satu-satunya cara menghindar adalah *positioning* dan *weaving*.

  * **Senapan serbu otomatis** dengan **peluru tak terbatas**; arah tembakan dikontrol manual via joystick kanan.

  * **Stat awal MVP:** Player HP = `10`, Damage Player = `1`, Musuh HP = `1`, setiap proyektil musuh yang mengenai player mengurangi HP `1`.

  * **Endless Scaling:** Tanpa garis finis; densitas, kecepatan, dan ketangguhan musuh meningkat bertahap sehingga player wajib mengambil *upgrade*.

## 2. Kontrol, Kamera & Hitbox Rules

* **Dual-Stick Touch UI pada Deck Bawah (Flat Procedural `StyleBoxFlat`):**

  * **Joystick Kiri (Area Kiri Bawah):** Menggerakkan posisi relatif player (`Vector2` ternormalisasi) ke kiri, kanan, maju, atau mundur.

  * **Joystick Kanan / Aim-Fire Control (Area Kanan Bawah):** Mengarahkan *aim* senjata 360°. *Auto-fire* aktif **hanya** saat `length(right_stick) >= deadzone` (mis. `0.2`).

  * **Desktop Fallback:** WASD/Arrow untuk gerak, mouse/arah untuk *aim* + klik kiri saat *testing*.

* **Kamera:** *Fixed-offset* 3D (`Perspective` atau `Orthogonal` dengan sudut \~65°–75° menghadap ke bawah) di dalam `SubViewport` atas mengikuti *scrolling* maju; *screen-shake* ringan saat player terkena *hit* atau ledakan besar.

* **Forgiving Hitbox:**

  * `Hurtbox` player lebih kecil dari visual *mesh* infanteri (radius \~`0.28` unit) agar *near-miss* terasa adil.

  * Pisahkan *collision layer* & *mask*: `player`, `enemy`, `player_bullet`, `enemy_bullet`, `pickup`.

## 3. Core Combat & Endless Escalation

* **Combat Baseline:**

  * Player: `hp = 10`, `max_hp = 10`, `damage = 1`, `ammo = INF`, `fire_interval = 0.14s`, `move_speed = 6.5 u/s`, `bullet_speed = 24.0 u/s`.

  * Musuh Dasar (Grunt): `hp = 1`, `damage = 1`, `move_speed = 2.8–4.2 u/s`, `bullet_speed = 8.5–12.0 u/s` (selalu lebih lambat dari *move_speed* player).

* **Spawn & Flow:**

  * Musuh muncul di tepi atas layar dan ikut bergerak maju ke arah zona player sambil menerapkan pola gerak (lurus, *strafe* ringan, *burst* tertelegraf).

  * **Telegraph Wajib:** Sebelum menembak, musuh menampilkan *muzzle/laser flash* singkat (`0.22s–0.30s`) agar player bisa membaca arah ancaman tanpa *dodge*.

* **Endless Difficulty Curve (berbasis `distance_traveled` / `elapsed_time`):**

  * `spawn_interval` turun bertahap hingga batas aman (*floor*).

  * `enemy_bullet_speed` naik sangat landai agar tetap bisa di-*weave*.

  * Setiap `wave_threshold` (mis. tiap 30 detik atau tiap `N` *kill*):

    * **Tier 1 (Awal):** Grunt HP 1, tembakan tunggal lambat.

    * **Tier 2:** Penambahan *Strafe Infantry* (HP 1–2) & *Rusher*.

    * **Tier 3+:** *Burst Rifleman*, *Shielded/Armored Infantry* (HP naik bertahap), dan *Mini-Commander* berkala.

* **Upgrade System (In-Run Draft — 3 Kartu saat *Wave Clear*):**

  * `+Fire Rate` (kurangi `fire_interval`)

  * `+Move Speed` (tingkatkan *weaving*)

  * `+Bullet Speed`

  * `+Damage` (naikkan *damage* dari `1` bertahap)

  * `+Repair HP` (pulihkan HP hingga `max_hp`, + opsi `+Max HP` di *tier* lanjut)

  * `+Spread / Twin Barrel` (opsional *multishot* ringan)

## 4. Pipeline 100% Procedural (Visual & Audio)

### A. Visual Retro Low-Poly (Godot 4++)

* **Geometry Generator (`MeshFactory.gd`):**

  * Memakai `SurfaceTool` dan `ArrayMesh` dengan **flat normals** (unindexed *triangle list* agar sisi poligon tajam khas PS1/N64).

  * **Player & Musuh Infantry:** Rakitan primitif bersudut (kepala/helm, torso, lengan, senapan serbu, kaki kiri/kanan). *Upper body* berputar ke arah *aim*, *lower body* beranimasi *stride* sesuai arah gerak.

  * **Proyektil:** Kapsul/balok memanjang *unshaded* (kuning/cyan untuk player, merah/oranye menyala untuk musuh) dengan kontras tinggi terhadap tanah.

* **Material & Vertex Color:**

  * `StandardMaterial3D` tanpa tekstur eksternal (`vertex_color_use_as_albedo = true`), *roughness* tinggi, *specular* rendah.

  * **Palet Kontras:** Tanah/jalan/semak pakai warna *muted* (hijau zaitun, cokelat tanah, abu aspal); unit pakai siluet jelas; proyektil & *hit flash* pakai warna saturasi tinggi.

* **Scrolling Terrain & Props:**

  * *Chunk* tanah *tileable* (`PlaneMesh`/subdivided `ArrayMesh` + `FastNoiseLite` *height jitter*) yang di-*recycle* dari belakang ke depan.

  * *Object pool* prop pinggir jalur (batu *low-poly*, pohon *cone* bertumpuk, tiang/barikade).

* **VFX:**

  * `GPUParticles3D` / `CPUParticles3D` dengan *box mesh* kecil untuk percikan peluru, selongsong terpental, dan ledakan.

  * *Hit-flash* singkat (ubah warna material/overlay putih/merah `0.06s`) + *hitstop* mikro (`0.02s`) opsional saat *kill* penting.

### B. Procedural Audio (`AudioSynth.gd`)

* Menggunakan `AudioStreamGenerator` + `AudioStreamGeneratorPlayback` dengan *polyphony* / *bus* terpisah untuk SFX.

* **Resep Sintesis:**

  * **Rifle Shot:** *Short noise burst* (`~65ms`) + *pitch-dropping triangle/sine* (`900Hz -> 140Hz`) + *decay envelope*.

  * **Enemy Hit / Kill:** *Square/pulse blip* pendek (`~45ms`) + *filtered crackle*.

  * **Player Hurt (HP -1):** *Low sawtooth thud* (`180Hz -> 55Hz`) + *band-limited noise* (`~120ms`).

  * **Upgrade Confirm:** Arpeggio 3 nada *chiptune/synth* bersih.

  * **Ambient / Footstep:** *Low-pass filtered noise* pelan berirama sesuai kecepatan jalan.

## 5. Arsitektur Scene Tree & Skrip (Godot 4++)

```
res://
├── scenes/
│   ├── Main.tscn                 # Root Control (Portrait VBoxContainer: ScreenBezel + ControlDeck)
│   │   ├── ScreenBezel/          # Panel atas ~60% tinggi layar (bingkai gaya Game Boy)
│   │   │   └── SubViewportContainer/SubViewport/World3D
│   │   └── ControlDeck/          # Panel bawah ~40% tinggi layar (bodi handheld + dual joystick)
│   ├── entities/
│   │   ├── Player.tscn           # CharacterBody3D + UpperRig/LowerRig + Hurtbox + Muzzle
│   │   ├── EnemyInfantry.tscn    # CharacterBody3D/Area3D + Rig + TelegraphIndicator + Hurtbox
│   │   └── Projectile.tscn       # Area3D + MeshInstance3D + Lifetime
│   └── ui/
│       └── VirtualJoystick.tscn  # Control + flat procedural StyleBoxFlat
└── scripts/
    ├── core/
    │   ├── GameManager.gd        # State (TITLE, PLAYING, UPGRADE, GAME_OVER), score, wave, pools
    │   ├── ObjectPool.gd         # Generic pool (bullets, enemies, VFX)
    │   └── SaveData.gd           # High score & meta currency (JSON/ConfigFile)
    ├── procedural/
    │   ├── MeshFactory.gd        # ArrayMesh/SurfaceTool builders (infantry, rifle, props, terrain)
    │   ├── MaterialFactory.gd    # Flat low-poly materials + vertex color helpers
    │   └── AudioSynth.gd         # AudioStreamGenerator SFX & loop synthesizer
    ├── gameplay/
    │   ├── WorldScroller.gd      # Recycling terrain chunks & roadside props
    │   ├── PlayerController.gd   # Dual-stick movement, aim, auto-fire, HP=10, hit feedback
    │   ├── EnemySpawner.gd       # Endless wave director & telegraph scheduling
    │   ├── EnemyAI.gd            # Movement patterns, aim telegraph, HP scaling
    │   └── UpgradeSystem.gd      # In-run upgrade definitions & stat application
    └── ui/
        ├── HudController.gd      # HP bar/pips, score, distance, wave, upgrade cards
        └── DualStickInput.gd     # Left/right virtual joysticks + deadzone


```

## 6. State Machine, Save Data & Edge Cases

* **Game States:** `BOOT_PROCEDURAL` → `MAIN_MENU` → `PLAYING` ⇄ `UPGRADE_SELECT` → `GAME_OVER` (tombol *Restart* instan tanpa *reload* berat).

* **Edge Cases Wajib Ditutup:**

  * *Multi-touch* terlepas bersamaan: tiap joystick melacak `touch_index` sendiri agar jari kiri dan kanan tidak saling mencuri *input*.

  * *Pool exhaustion*: jika *pool* peluru/musuh habis, *reuse* entitas tertua atau batasi *spawn* agar tidak terjadi *stutter*.

  * *Pause/backgrounding* di HP: hentikan *audio* sementara dan cegah *delta spike* (`clamp(delta, 0.0, 0.05)`).

  * *Safe area* iOS/Android: gunakan margin aman untuk *bezel* atas dan *control deck* bawah.

## 7. Kriteria Selesai MVP (Definition of Done)

1. Berjalan mulus di Android & iOS (dan desktop *test*) tanpa satu pun file aset eksternal di `res://`.

2. Layout **Portrait bergaya Game Boy** berfungsi baik: layar *gameplay* di atas (`SubViewport`) tidak pernah tertutup jempol pemain yang mengoperasikan joystick & kontrol tembak di deck bawah.

3. Gerak 4 arah + *aim* 360° + *auto-fire* peluru tak terbatas berfungsi konsisten dengan *multi-touch*.

4. Player HP `10`, *damage* `1`, musuh HP `1` di awal, *hit* mengurangi HP `1`, *game over* di `0`, dan *endless wave* + kartu *upgrade* berjalan tanpa *memory leak*.

5. SFX tembak, *hit*, *player hurt*, dan *upgrade* terdengar jelas dari `AudioSynth.gd`.