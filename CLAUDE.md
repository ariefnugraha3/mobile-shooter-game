# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

*Tinbox*: one app that looks and feels like a toy handheld console with a shelf of games. Each game is a cartridge that brings its own controller layout, at the user's request. Android and iOS, portrait, Godot 4.8 with GDScript. The app is free with ads. One purchase removes them and opens the five special cartridges at the end of the shelf. Twenty cartridges:

- *Tin Platoon* (formerly *Ground Loop 1944*): endless top-down infantry shooter, two sticks.
- *Tin Rally*: endless racer against the clock, steering wheel and pedals.
- *Tin Cargo*: ship-balancing game, a crane drops crates on a rocking freighter. Sliding lever and one big drop button.
- *Tin Angler*: fishing for clockwork fish from a rowboat. A crank that turns without end and one big button for the rod.
- *Tin Express*: a steam train that has to stop on the mark without shaking its riders. Notched throttle, spring brake and a whistle on a cord.
- *Tin Signal*: a toy shunting yard. Wagons roll in, four toggle switches send each to the siding that collects its kind.
- *Tin Diner*: a food truck for tin robots who eat nuts, gears and batteries. Six picture keys stack the order, a bell serves it.
- *Tin Vault*: a clockwork mouse opens safes by feel while a tin cat makes its rounds. A dial and a button to hide.
- *Tin Copter*: a tin helicopter fetches people from the roofs of a flooded town with a rope ladder. A lever for the power that stays put and a stick to lean.
- *Tin Pinball*: pinball that climbs from table to table through a hatch. Two flipper buttons and a plunger to pull down and let go.
- *Tin Marble*: a marble leads little ones along a narrow way above the clouds. One big trackball.
- *Tin Boxer*: a boxing ring on a wagon, against wind-up boxers made of household tin. A guard slide with three places and a punch button for each thumb.
- *Tin Fire*: an old hand pump against burning houses. Two pedals to pump with and a lever to aim.
- *Tin Castle*: a castle on wheels against a wind-up army. A slingshot to pull and let go, and a key for each of three loads.
- *Tin Beat*: a parade behind a music box as big as a wagon, whose pins have to be struck in time. Four drums.
- *Tin Kite* (special): kite fighting from a becak. One string to pull and let go.
- *Tin Trapeze* (special): a monkey on the flying trapeze. A bar to hold on to.
- *Tin Central* (special): an octopus runs a telephone exchange. Eight holes and cords to put into them.
- *Tin Safari* (special): photos of wind-up animals. A camera with a pane to aim, a zoom wheel and a shutter.
- *Tin Rocket* (special): a rocket whose five gauges won't stay in the green. A lever, a dial, a switch, a pump and a cord.

Documents and folders:

- `art_and_sound_style_guide.md` (Indonesian) is the binding style guide for visuals and audio, and holds the tested recipe for adding a cartridge (section 9A).
- `game_design_document_ground_loop_1944.md` (Indonesian) is the spec for Tin Platoon only: stats, wave tiers, upgrades, SFX recipes. The others have no spec beyond the code and the notes below.
- `tinbox_game_ideas.md` (Indonesian) is the plan for all 20 games: status table, ideas and what to settle first. All 20 are done. Add a row there for any further game and keep its status table up to date.
- `mobile-shooter-game/` is the Godot project, i.e. `res://`. The git root is one level above it.
  - `scenes/Main.tscn` is only the shell. `scripts/console/` is the console, `scripts/console/pads/` its controls.
  - `games/<id>/` holds everything that belongs to one game. `games/home/` is the shelf.
  - `scripts/shop/` is what is paid for: ads, purchase, offer.
  - `scripts/procedural/`, `scripts/ui/` and `scripts/core/` are shared by all games.

There are no export presets yet, the plugins for ads and payments are not installed, and nothing has been run on a phone.

## Commands

Godot is not on PATH. On this machine `D:\Godot_v4.8-stable_win64.exe` is a folder; use the console build inside it to get stdout. From the git root, in PowerShell:

```powershell
$godot = "D:\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64_console.exe"

& $godot --path mobile-shooter-game --editor                # open editor
& $godot --path mobile-shooter-game                         # run game
& $godot --path mobile-shooter-game res://path/to/X.tscn    # run one scene
& $godot --headless --path mobile-shooter-game --import     # import resources, refresh class_name cache
& $godot --headless --path mobile-shooter-game --check-only --script res://path/to/x.gd   # parse-check one script
```

`tests/smoke_test.gd` drives the real `Main.tscn` headless. Run `--import` first after adding a `class_name`.

```powershell
& $godot --headless --fixed-fps 60 --path mobile-shooter-game --script res://tests/smoke_test.gd                    # everything
& $godot --headless --fixed-fps 60 --path mobile-shooter-game --script res://tests/smoke_test.gd -- combat draft    # some sections
```

Sections: `console shelf layout multitouch desktop combat draft pause places endless rally race cargo voyage angler fishing express journey signal shunting diner service vault heist copter airlift pinball climb marble rolling boxer bouts fire blazes castle sieges beat marches shop kite duels trapeze flights central switchboard safari photos rocket ascent assets artstyle sound`. `SECTIONS` in the test maps each one to the cartridge it needs. They are independent and can run as parallel processes. In one process keep them in that order: `places` after `endless` can fail its ground shade check, because it then samples other patches of ground. `endless` (a bot playing Tin Platoon to wave 10) and `race` (a bot driving Tin Rally) take the longest, up to about 20s. `voyage`, `fishing`, `journey`, `shunting`, `service`, `heist`, `airlift`, `climb`, `rolling`, `bouts`, `blazes`, `sieges`, `marches`, `duels`, `flights`, `switchboard`, `photos` and `ascent` are the same for Tin Cargo, Tin Angler, Tin Express, Tin Signal, Tin Diner, Tin Vault, Tin Copter, Tin Pinball, Tin Marble, Tin Boxer, Tin Fire, Tin Castle, Tin Beat, Tin Kite, Tin Trapeze, Tin Central, Tin Safari and Tin Rocket. Seven processes at a time finish all of them in under a minute. Checks on step time and the one on the music clock in `beat` can fail when the machine is busy, so rerun that section alone before looking for a cause. `--fixed-fps 60` runs the simulation as fast as the CPU allows with the same per-tick delta. No linter is set up. Exporting needs export templates and an `export_presets.cfg`.

## Hard constraints

- **Art and sound follow `art_and_sound_style_guide.md`** (Indonesian). Read it before touching visuals, UI or audio. It is also the user's reference for future games, so when a rule changes, update the guide first. In short: everything inside the console's screen, HUD and menus included, must look like a PS1 game; the shell around it is a bright plastic toy. In this codebase that means:
  - Lit meshes use `MaterialFactory.lit()`, never a shaded `StandardMaterial3D`. Full-screen effects go in `psx_screen.gdshader`.
  - HUD and menus live in the game's `SubViewport` (`%Hud`), are measured in picture pixels, and get text from `UiStyle.label()` / `button()`.
  - Every unit kind needs its own silhouette. Sound levels live in `AudioSynth.MIX`, not at the call sites.
  - Shader variants compile on first draw and freeze the game for up to half a second. `Console._warm_up()` draws everything in `MaterialFactory.all_kinds()` while the picture is black, so add new material kinds there. The same goes for drawing on the HUD: `draw_line()` uses a shader of its own that nothing else needs, so use `draw_polyline()`.
  - The smoke test's `artstyle` and `sound` sections enforce the rules. Extend them when adding geometry or sounds instead of loosening them.
  - The guide tells separate projects to copy `PsxScreen`, `UiStyle`, `TapButton`, `PixelFont`, `MaterialFactory`, `MeshFactory`, `TerrainPatch`, `AudioSynth`, `MusicPlayer` and the `psx_*` shaders as they are. Keep those free of references to the console and to any game, and keep the guide's starter script working when their API changes.
- **No external assets.** Never add or load `.png`, `.jpg`, `.glb`, `.gltf`, `.obj`, `.wav`, `.ogg` or `.mp3`. Meshes, materials, particles, UI styles and SFX are all generated in code at runtime. (`icon.svg` is Godot's default app icon.)
- **Every cartridge gets its own `ControlPad`** that fits how it plays. Don't squeeze a game onto another game's controls. Every control on the deck must work, and its use is printed next to it.
- **No dodge, dash or i-frames in Tin Platoon.** Positioning is the only defence, so every enemy must telegraph (0.22–0.30s flash) before firing.
- **Gameplay and touch areas never overlap.** Gameplay renders in a `SubViewport` on top, the controls sit in a deck below. The split is 75/25 at the user's request, which overrides the GDD's 60/40.

## Architecture

### Console

- **`Console`** owns the picture, sound, save file, pad, mechanical `DeckShutter`, `Offer` and two-page `GameGuide` manual (contents in `GameGuides`), and runs one `Cartridge` at a time. `insert(id)` retracts the old pad into the bay as twin moulded plastic shutters close and lock, fades to black, frees the old game, instantiates the new one and warms up its shaders behind the closed doors, then opens the shutters while the new pad rises and locks into place. The shelf (`Home`) is a cartridge too, so `eject()` is just `insert(HOME)`.
- **A cartridge scene** has a `Cartridge` root and a `%Hud` control, and usually a `GameHud` node. `console` and `id` are set before it enters the tree. Nodes inside reach the game through `owner`, never through absolute paths or groups. Implement `press_start()`, `suspend()` and `go_back()` where they mean something.
- **The shelf:** `Home` handles choosing, touch, camera and the Settings menu (Sound, Skin, Language, Remove Ads confirmation, Credits), `Shelf` builds the cabinet and moves what stands in it, `HomeHud` is the shelf menu and Settings modal. On the shelf, `ButtonPad` shows a D-pad + one large `START` button while the top shell pill reads `SETTINGS` (`SETELAN` in Indonesian); opening Settings switches `ButtonPad` to `OK` and `BACK` (`BALIK` in Indonesian). Every controller label follows the chosen language via `Loc.pad_label()`, except `START` which always stays `START`. Three cartridges to a board; boards that don't fit scroll. Left and right go through all games in reading order, up and down stay in the column. A tap on a cartridge chooses it, a tap on the chosen one plays it, a drag scrolls and takes the choice along. It has to stay quick: with 20 games the `shelf` test allows 4 presses to reach any of them. It opens at `save.last_played`.
- **`Cartridges.GAMES`** is the list the shelf is built from. `scene` is a path, not a `preload`, because preloading it there makes a cyclic load ("Parse Error: Busy").
- **`ControlPad`** reads raw touches and the mouse and passes them to `press/drag/lift`. `parts` are what retracts into and elevates out of the deck bay on a swap (with centered pivots and tray travel). Games read values from the pad (`pad.wheel.value`, `pad.gas.is_held`) or connect to `tapped`. Pads: `TwinStickPad`, `ButtonPad` (the shelf), `WheelPad`, `CranePad`, `ReelPad`, `ThrottlePad`, `SwitchPad`, `KitchenPad`, `DialPad`, `CopterPad`, `FlipperPad`, `BallPad`, `GuardPad`, `PumpPad`, `SlingPad`, `DrumPad`, `KitePad`, `TrapezePad`, `JackPad`, `CameraPad`, `RocketPad`. A pad's `parts` are scaled when cartridges change, so a control that is drawn smaller needs a holder of its own as the part. A pad that needs the lower left corner sets `takes_corner`, which hides the speaker holes there.
- **`SaveData`** keeps one high score per cartridge: `save.record(id, score)`. It also keeps the settings (sound, shell colour, `language` for `Loc`, `lag` of the sound) and the last game played, and migrates the save from when Tin Platoon was the only game.
- **Held sounds** (engine, rumble, whistle, spray) are loops: call `audio.sustain()` every step and `stop_loops()` on pause and at the end. The console stops them on a swap.
- **Music** is only for a game whose play it is part of (guide, section 7). `audio.music` is a `MusicPlayer`: `feed()` it bar after bar, `start(at)`, and keep the game's clock with `time()`, which is what can be heard right now and NAN once it lost its place. `stop_loops()` stops it too. Bars are mixed in the `WorkerThreadPool`, tunes have to be made up by code.

### Shop and ads

- **`Shop`** (`console.shop`) knows whether the console was paid for (`is_owned`). It asks the store at every start; `save.is_owned` is only the answer for when there is no connection, and an empty answer never takes anything away.
- **`Console.begin(action)`** is the one way into a run: START on the deck and every button made with `GameHud._add_action()` go through it. It shows the `Offer` for a special game that was not paid for and lets an ad come first when one is due. Don't call `start_run()` from anywhere else. `may_play(id)` tells whether a game is open. Locked games can be inserted and watched as a demo.
- **`AdBreaks`** decides when an ad may come: only when the player leaves a score behind (restart or eject after a run has ended), not before the second run, and at most one every four minutes. Never while playing, on opening the app, or in between menus. The stores ask for this, so don't loosen it. The `shop` test checks it.
- **Two links to the outside,** each behind a plain class: `StoreLink` (`IapStoreLink` for the godot-iap plugin, `ToyStoreLink` for debug builds) and `AdLink` (`AdMobLink` for the AdMob plugin of Poing Studios, `ToyAdLink`). Nothing names a class of the plugins, so the project runs without them. In a release without plugins the base classes are used: nothing for sale, no ads. The adapters were written from the plugins' documentation and have never run against them.
- **`ShopConfig`** holds the product id, the ad units (Google's test ids for now) and `IS_FOR_CHILDREN`, which keeps ads rated G and not personalised. Section 11 of the style guide says what to set up before a release.
- **A special game** has `"is_special": true` in `Cartridges.GAMES`; the offer and the lock on the shelf follow from that.

### Shared by all games

- **One simulation loop.** Each game's `_physics_process` clamps `delta` to 0.05 and calls its own `step(delta)`, which steps everything in a fixed order. Gameplay nodes have no `_physics_process` of their own, so pause, draft and hitstop work by not calling `step()`. Don't use `get_tree().paused`.
- **Buttons must be `TapButton`:** Godot only emulates a mouse for the first finger, so a plain `Button` ignores taps while a thumb is on a control, and it never gets the hover it needs to accept clicks inside the picture. Connect to `tapped`, not `pressed`. `PsxScreen._input()` forwards touch and mouse into the picture in its own coordinates, and follows a drag that began there even when it leaves the picture. It also hands on each key once; the container by itself would do so twice, and P would pause and resume at once.
- **Console shell:** colours live in `ConsoleSkins`, applied by `ConsoleLayout.apply_skin()` and saved (cycled via Settings -> Skin). START sits above the right control and goes to the cartridge's `press_start()`; its tap area must not reach into the controls, and `ControlPad` skips touches it covers. The user rejected a realistic iron look: keep it bright, plastic and toy-like.
- **Procedural assets:** `MeshFactory`, `MaterialFactory`, `AudioSynth` and `UiStyle` are the only sources of visuals and sound. Meshes and materials are cached and shared (terrain chunks aside), so never mutate one; swap `material_override` instead. The whole screen is styled as one toy handheld console, drawn by `shaders/`. The shell, sockets and speaker holes go through `BakedRect`, which renders a shader once per size or colour change instead of every frame; only the parts that move run live. Sounds are rendered once at boot and pushed to generator voices.
- **Pools:** `step()` returns `false` when a node should go back to its `ObjectPool`. Collision callbacks only set `alive = false` and hide the node, because physics state is locked there. Bullet pools reuse the oldest; the enemy pool refuses to spawn when full.
- **`Street`** (`scripts/core/`) is the background of a stage that drives from stop to stop, used by Tin Diner, Tin Boxer, Tin Fire, Tin Beat, Tin Kite, Tin Trapeze, Tin Central and Tin Safari. A game extends it, sets `places` and may add its own props in `_mesh()`, `_furnish()` and `_dress()`. `travel()` goes to the next place, `move_on()` a bit further in the same one. Overriding `_pace()` makes it roll all the time, as in Tin Beat. `stop()` is -INF until the first `travel()`, and a run may begin while the demo is still rolling, so look at `is_parked()`.
- **Resolution and tick rate:** `PsxScreen.fit()` picks a whole-number pixel size that leaves at least `HUD_SIZE` for the menus (grow that constant if a menu grows) and scales the small `SubViewportContainer` up, so convert points through its global transform, not its `size`. `Console.tick_rate()` matches physics ticks to the display (60–100 Hz); don't assume 60.
- **Headless layout:** the headless window is square and ignores resizing. Anything that measures layout or balance must set `root.content_scale_aspect = CONTENT_SCALE_ASPECT_KEEP` first, as the smoke test does, or it sees a view no phone has.

### Tin Platoon

- **States:** `LOADING → MAIN_MENU → PLAYING ⇄ UPGRADE_SELECT → GAME_OVER`, with `paused` as a separate flag inside `PLAYING`. Restart resets state in place without reloading the scene.
- **Input:** `DualStickInput` merges the pad, keyboard and mouse into `move_vector()`, `aim_vector()` and `is_firing()`. Each `TouchStick` centres its input under the thumb and trails it past full tilt, because the deck is too short for a fixed base. The drawn socket stays put like on real hardware; only the cap moves.
- **The world moves, the player doesn't travel.** The camera is fixed; `WorldScroller` slides terrain chunks towards +Z. `TinPlatoon.view` is the visible rectangle on the combat plane (its y is world z), recomputed when the viewport resizes. Spawning, clamping and bullet culling all use it, never hard-coded bounds.
- **Places:** `Biomes.ALL` describes ten places (ground, props, light, weather, path width) in travelling order. `TinPlatoon` calls `WorldScroller.travel()` every `WAVES_PER_PLACE` (3) waves, right after a commander. At the user's request a change is never sudden: the next place starts beyond the ground already laid and mixes in over `BORDER` units, and `arrived` fires (place name banner) once it reaches the middle of the screen. Restarting carries on from the current place. Anything that depends on the place must go through `_mix()` so that it changes gradually too.
- **Path width** differs per place and drifts during a change. Use `TinPlatoon.half_width(z)` for anything that must stay on the path, never `view` alone.
- **Terrain** is laid one row per step by `TerrainPatch`, because a whole chunk in one frame would stutter on a phone. Vertex alpha 0 marks water, which `psx_surface.gdshader` makes shimmer.
- **Combat plane:** bullets, hurtboxes and mouse aim all sit at `COMBAT_HEIGHT`, because the tilted camera would otherwise make hits look wrong.
- **Tuning:** enemy stats are in `EnemyAI.SPECS`, wave mix and scaling in `EnemySpawner`, upgrades in `UpgradeSystem`, player baseline in `PlayerController`. Enemy HP grows quadratically and enemy fire keeps growing (shorter reloads, longer bursts), while barrels unlock one per 6 waves, so every run ends eventually. Enemy stats scale with `TinPlatoon.threat()`, not `wave`: waves cleared without a hit build a streak that pays score and pulls difficulty ahead, and one hit resets it. Measured with bots that dodge: no upgrades end at wave 7–9, an average player with random picks at 4–5 min, a skilled one with the best picks at 15–25 min. Keep those targets when retuning, and test the best picks, not just random ones.

### Tin Rally

- **States:** `MENU → COUNTDOWN → RACING → COASTING / WRECKED → OVER`. `COASTING` is after the clock ran out: the car rolls on without gas and can still reach a checkpoint. Every traffic crash costs 1 of `MAX_HP` (5) car health; a clean checkpoint restores 1 HP, and hitting 0 HP wrecks the car (`WRECKED` → `OVER`).
- **Road coordinates:** `RallyTrack` makes up an endless road. Everything on it is placed by `s` (distance along the middle) and `x` (to the right of it); `track.at(s, x, lift)` gives the world position. The car really travels, so `TinRally` shifts the world back past `REBASE_AT`.
- **Places:** `RallyPlaces.ALL`, one per checkpoint, with the same gradual change as in Tin Platoon: it starts beyond the road already laid and mixes in over `RallyRoad.BORDER`. A new race starts in the place where the last one ended.
- **Tuning:** constants at the top of `TinRally`. The clock asks for an average speed that rises from `PACE_FROM` to `PACE_TO`, more than traffic ever allows, so every run ends. `RallyDriver` drives the demo behind the title and the test bots. Measured: a poor driver lasts 2.5–3 min, an average one 5–6, a careful one 5–8.

### Tin Cargo

A ship-balancing game. It replaced a falling-block puzzle that the user found too close to Tetris: don't bring back rows to fill, a tall well, four-cell pieces, a landing ghost or a next-piece box.

- **Rules and drawing are apart.** `CargoDeck` moves the crates and has no nodes, `CargoShip` draws them, `TinCargo` runs phases, tilt and score. Everything on the deck is in deck coordinates (`x` from the middle, `y` up from the planks) that tilt with the ship; `ship.place()` converts to the world. Positive `tilt` leans to the right.
- **Phases** inside `PLAYING`: `LOADING` (the crane drops this port's crates, each one by itself when its time runs out) `→ SAILING` (the lever moves a weight to trim the ship) `→ UNLOADING → LOADING`, or `LOST`.
- **Stamps:** a crate's `stamp` is the index of its port in `CargoPlaces.ALL`, one port per level. At a port only groups of two or more touching crates go ashore; singles stay aboard until their port comes round again. The clips drawn between crates show the groups.
- **Ways to lose:** too much lean for too long, a third crate overboard, or sailing with a pile above the red marks.
- **Piles must come to rest,** or the game hangs in `LOADING`: `MAX_FUSS` limits how long a crate may tip. The `voyage` test watches for it.
- **Ports:** the ship drifts in port; at sea, new coast is laid beyond the right edge and mixes in over `CargoCoast.BORDER`.
- **Tuning:** constants at the top of `TinCargo`. `hook_time()` shrinks and `swell()` grows without end, so every run ends. The weight is light on purpose: a heavier one makes late corrections rock the ship over. `CargoBot` plays the demo and the tests; `slip`, `miss`, `pause`, `hurry` and `care` make it careless. Measured: one that drops crates anywhere lasts 1.5–4 min, an average one 3.5–8, a good one 4–9.

### Tin Angler

- **The key tells what to do.** Every fish has a wind-up key on its back: it whirrs while the fish runs (stop reeling), stands still while it rests (reel), and jerks backwards as a warning before a run. The bend of the rod, the colour of the line and the gauge show the same tension. Keep these cues when changing the fight.
- **Rules and drawing are apart.** `Tussle` is one fight without nodes (tension, line, spring, moods), `AnglerRig` draws boat, rod and line, `TinFish` is one fish, `TinAngler` runs phases, shoal, hooks and score.
- **Phases** inside `PLAYING`: `AIMING → CASTING → WAITING → BITING → FIGHTING → LANDING` or `LOST`, then `AIMING` again, or `SAILING` after every 4 catches. `AnglerRig` compares phases by order, so don't reorder the enum.
- **Ways to lose a fish:** the line breaks, the hook slips out of a slack line, the line runs out, or a bite is missed. Each costs one of three hooks, six catches in a row bring one back. Pulling before the bite only scares the fish.
- **Crank:** `pad.crank.take()` returns the turns since the last call, clockwise positive, so read it once per step. `TinAngler.crank` is turns per second. It aims, reels, gives line and speeds the boat up.
- **When a fish is hooked the others leave,** so that only one key is left to watch.
- **Places:** `WaterPlaces.ALL`, laid by `Waters` beyond the fog and mixed in over `BORDER`. `CHUNK_LENGTH` is two waves of the shimmer in `psx_surface.gdshader`; any other length shows an edge between chunks.
- **Tuning:** `FishBook.SPECS` for the fish, constants in `Tussle` for the fight. Everything scales with `met` (fish that took the bait); `Tussle.power()` grows without end, so every run ends. The first four fish forgive a tight line for longer (`SNAP_MERCY`). `AnglerBot` plays the demo and the tests; `reflex`, `miss`, `nerve`, `pace`, `wit` and `lapse` make it careless. Measured: one that only reels lasts half a minute, a careless one 1.5–4.5 min, an average one 3.5–8.5, a good one 6–12.

### Tin Express

Compared with *Densha de Go!* before it was built: that one is a realistic cab view. Here a tin steam engine is seen from behind and above, the riders sit in open wagons with hats that fly off, and a bar on the rails shows where the train will stop. Keep those three.

- **The bar tells what to do.** `shown_stop()` is where the train comes to rest with the lever as it is, or with a gentle one while it is released. The player brakes when the bar reaches the white box and keeps it there. It is worked out by the same formulas that move the train (`_slowing()`), so change both together; the `express` test compares them.
- **Rules and drawing are apart.** `RailLine` is the line without nodes (bends, slopes), `Railway` lays the ground, `Train`, `Crowd` and `Station` draw, `TinExpress` runs phases, forces, clock and score. Everything is placed by `s` and `x` as in Tin Rally; `s` is the nose of the engine.
- **Phases** inside `PLAYING`: `LAYING` (a curtain hides the new line) `→ BOARDING → RUNNING → BOARDING`, or `STALLED` when the clock ran out: the train rolls on and may still reach the platform.
- **Riders feel** steam, brake and bends together as one force (`train.force`). Too much of it fills `unease`, and at 1 hats fly and 3 seconds are gone. Slopes don't count, they pull on riders and train alike.
- **Stops:** `PERFECT_AT`, `GOOD_AT`, up to `SHORT` before and `LONG` past the mark. Past that the stop is missed and the train goes on to the next one. Every 3 stops add a wagon, which makes the train heavier.
- **Two legs are planned ahead,** because `LineMap` and the bar look past the next stop. `_stations` needs four nodes: three ahead at the start, and later the one just left, which is still in the picture. For the same reason the next crowd gathers only once the last platform is out of sight.
- **Stations are straight and level** (`RailLine.YARD`), so that stopping depends on the brake alone.
- **Throttle keeps its notch** through `pad.reset()`; the game sets it to 0 when a run starts.
- **Places:** `ExpressPlaces.ALL`, mixed in over `Railway.BORDER` from beyond the ground already laid. `gulf` is a viaduct over water, `sea` has water on the right, `grip` weakens the brakes. Names go into the banner, so 11 characters at most.
- **Tuning:** constants at the top of `TinExpress`. The timetable asks for an average speed that rises from `PACE_FROM` to `PACE_TO`, more than bends and brakes allow, so every run ends. `ExpressBot` plays the demo and the tests; `reflex`, `miss`, `nerve`, `heed`, `ears` and `lapse` make it careless. Measured: a careless one lasts 2–4 min, an average one 5–9, a good one 11–14.

### Tin Signal

The idea as first written was nearly *Train of Thought* from Lumosity (coloured trains to houses of the same colour). What sets it apart, so keep it: sidings put together trains of three, a full train leaves and its sign then asks for another kind, and the goods are toys told apart by shape.

- **Numbers match.** Switches count from left to right in the picture whatever the tree looks like, in the same order as the toggles on the deck. The `signal` test checks every tree in `YardPlan.TREES`.
- **Rules and drawing are apart.** `YardPlan` is the tracks of one yard, `Traffic` what rolls through them, both without nodes. `Yard` draws one `Traffic`, `YardGround` lays the ground, `TinSignal` runs phases, lamps, score and camera. Everything in a yard is in yard coordinates (`x`, `z` downhill); yard number n lies at `z = -n * YardPlan.DISTANCE`.
- **A `Cut` is wagons that roll together.** Its `run` is the distance from the first switch along the way it took, negative before it. `wagon(i)` gives `(x, z, heading)`.
- **Phases** inside `PLAYING`: `SORTING → CLEARING` (four trains gone, nothing new comes) `→ TRAVEL` (the camera moves up to the next yard) `→ SORTING`, or `LOST`, which lets the last crash play out.
- **Always solvable:** a cut is let in only if `Traffic.is_fair()` says that somebody quick enough could still bring everything home. A switch stays locked while a wagon is on it, and the lever's wish is carried out afterwards. `shunting` runs a quick bot at high speed and allows no loss.
- **Two `Yard`s take turns,** so that the one left behind stays in the picture while the camera moves on. Each has its own `Traffic`.
- **Laying ground is cut into small jobs,** one per step (`YardGround._work()`). A whole row or all props at once took up to 10 ms on a PC and showed as stutter while travelling.
- **Text goes over the sidings** (`SignalHud.LOW`). Further up it would hide wagons and switches.
- **Colours:** arrows have `YardFactory.LEAD`, which none of the goods may come close to. `NIGHT CITY` is dark because of its ground; dimming the light made the moon look like the purple ring.
- **Places:** `YardPlaces.ALL`, one per yard, mixed in over `YardGround.BORDER`. Five places and six trees, so the pairs keep changing. `CHUNK_LENGTH` is one wave of the shimmer in `psx_surface.gdshader`.
- **Tuning:** constants at the top of `Traffic`. Speed grows without end, so every run ends. `SignalBot` plays the demo and the tests; `reflex`, `pause`, `sight`, `slip` and `lapse` make it careless. Measured: a careless one lasts 2–4 min, an average one 3.5–6, a practised one 5–10, a very quick one 18–20.

### Tin Diner

Cooking games show burgers. Here the guests are wind-up robots and the food is hardware, told apart by outline as well as colour (`Parts`). Keep that.

- **Rules and drawing are apart.** `Kitchen` holds guests, orders and the pile without nodes, `GuestView` draws one place at the counter, `Plate` one pile on its way to a guest or into the bin, `DinerStreet` what rolls by behind them, `TinDiner` runs phases, stars and score.
- **A pile is built from the bottom up.** The bell gives it to the waiting guest with that order who will leave first, otherwise it goes into the bin, which costs time and the streak but no star.
- **Phases** inside `PLAYING`: `SERVING → PACKING` (eight guests let in, nobody new comes) `→ DRIVING → SERVING`, or `LOST`, which lets the last guest storm off.
- **Tickets** hang over their own guest, at most seven parts high. `DinerHud` hangs the rail as low as the heads allow and fills the rest with the awning. Hints and points go on the front of the counter, further up they would hide guests.
- **Keys** are children of the pad that get their size through `fit()`: a control that is not in the tree yet doesn't send `resized`.
- **Places:** `DinerPlaces.ALL`, one per eight guests, mixed in over `Street.BORDER`. Tents, lamps and the big wheel of the fair live in `DinerFactory`.
- **Tuning:** constants at the top of `Kitchen`. Patience shrinks with every guest without end, so every run ends. `DinerBot` plays the demo and the tests; `read`, `glance`, `pace`, `slip`, `blind` and `lapse` make it careless. Measured: a careless one lasts 2.5–3 min, an average one 3–4.5, a practised one 5–6, a skilled one 8–10, a very quick one 17.

### Tin Vault

- **It must be playable without sound.** The needle rises near a number, trembles on the way and stands still in the green on it; the ticks and the ring only repeat that. The watchman's light shows at the edge of the picture before he does.
- **Rules and drawing are apart.** `SafeLock` is one lock, `Watchman` the rounds, `Clockwork` the spring, all without nodes. `SafeView`, `Burglar`, `Patrol` and `Corridor` draw them, `TinVault` runs phases and score.
- **One resource ends it:** the spring. It runs down while a safe is being worked on, every safe winds it up a bit less, and being seen costs `SEEN_COST` seconds, the last tumbler and the streak.
- **Marks** are counted from where the dial stood when the safe was new, to the right is positive, 24 to a turn. The dial on the pad and the one on the safe turn together. `pad.dial.take()` returns turns since the last call, so read it once per step.
- **Phases** inside `PLAYING`: `CRACKING → OPENING` (waits until the watchman is out of the picture) `→ WALKING → CRACKING`, or `LOST`, in which he comes to fetch the mouse.
- **`Watchman.x`** is where the light falls, measured from the mouse. He may stop or turn round, so letting go early is a risk.
- **Places:** `VaultPlaces.ALL`, one per three safes, rooms side by side in one corridor, mixed in slat by slat over `Corridor.BORDER`.
- **Tuning:** constants at the top of `SafeLock`, `Watchman` and `Clockwork`. `VaultBot` plays the demo and the tests; `reflex`, `notice`, `haste`, `care`, `margin`, `miss` and `shiver` make it careless. Measured: a careless one lasts 1.5–2.5 min, an average one 2–5, a practised one 4–6.5, a skilled one 4.5–9.5, a very quick one that is never seen 25–27.

### Tin Copter

Compared with *Choplifter* before it was built: that one is seen from the side and is about shooting. Here nobody shoots and nobody lands. Keep the ladder, the view from behind and above, and the rule about the weight.

- **One passenger weighs one notch.** With n people aboard the copter hovers at notch `Airlift.HOVER + n`. Whoever climbs on makes it sag, whoever leaves makes it rise, and the gauge at the edge shows the notch that holds it. More than `SEATS` people would leave no notch for climbing.
- **Depth must stay readable.** The shadow lies right below the copter, the ring where the ladder comes down, dots join the two when it hangs too high, and green means that somebody can take hold. The copter stands askew (`CopterView.ASKEW`) because its tail would hide the ladder.
- **Rules and drawing are apart.** `RoofTown` is the street with its roofs, people and rising water, `Airlift` the flight, ladder and fuel, both without nodes. `FloodWater`, `CopterView` and `Castaways` draw them, `TinCopter` runs phases and score.
- **Coordinates:** `s` runs forwards, `x` to the right, `y` up from the water. The copter stays at `z = 0` and the world slides past. The water never rises in the picture, roofs sink instead.
- **Phases** inside `PLAYING`: `LAYING` (a curtain hides the new street) `→ FLYING`, or `FALLING` when the tank is empty.
- **One resource ends it:** the fuel. Everybody brought to a barge gives some, less and less (`Airlift.gain()`), a bump costs `BUMP_COST` and shakes the last passenger into the water, where they can be fetched again.
- **Places:** `CopterPlaces.ALL`, one per three legs, mixed in over `FloodWater.BORDER`. Roofs, walls and towers come from the place, their size from `RoofTown.HALVES`, so what is drawn is what one bumps into.
- **Tuning:** constants at the top of `Airlift` and `RoofTown`. `CopterBot` plays the demo and the tests; `reflex`, `notice`, `haste`, `room`, `greed`, `shiver` and `lapse` make it careless. Measured: a careless one lasts 3–4.5 min, an average one 3.5–7, a practised one 6.5–7.5, a very quick one 7–9.

### Tin Pinball

Pinball itself belongs to nobody, famous tables do: no names, layouts or characters from real ones. What sets this one apart, so keep it: the ball climbs. Once every toy is down and every star lit, a hatch opens and throws the ball up to the next table.

- **Rules and drawing are apart.** `PinTable` is one table and what has been hit, `PinRun` the ball and the flippers, both without nodes. `TableView` draws one table, `PinFactory` builds the meshes, `TinPinball` runs phases, balls and score.
- **The ball has its own physics,** no physics bodies. `PinRun.step()` cuts a tick into steps of `STEP` seconds, short enough that nothing gets through a wall or a flipper at `FASTEST`. Raise one only together with the other. `_gather()` picks the walls near the ball once per tick.
- **Coordinates:** `x` from the middle of the cabinet, `y` up the table, `PinFactory.at()` converts to the world. Layouts in `PinThemes.ALL` are measured from the middle of the field instead, which lies left of it because of the lane, and are mirrored every second time round.
- **A new table layout** has to leave room for the ball between everything that stays (`climb` checks it). Flat ledges need a slope, and a ball that lies about gets a push after `STUCK_TIME`.
- **Phases** inside `PLAYING`: `ROLLING` (also while the ball waits at the plunger) `→ RETURNING` after a lost ball, `CLIMBING` through the hatch, or `LOST`.
- **Net:** for the first seconds after a shot the drain is closed and a lost ball comes back. The green bar between the flippers shows it.
- **Three `TableView`s take turns:** the one behind, the one being played and the next one, which can be seen in a tall picture.
- **Themes:** `PinThemes.ALL`, one per table. Light and room change along with the climb.
- **Tuning:** constants at the top of `TinPinball`, `PinRun` and `PinTable`. Every table is steeper than the last without end and its gap gets wider, so every run ends. `PinBot` plays the demo and the tests; `jitter`, `miss` and `ahead` make it careless. Measured: a careless one lasts 1–4.5 min, an average one 2–6.5, a practised one 3–10, a very quick one 5–9.

### Tin Marble

*Marble Madness* is seen at a slant, has fixed courses and used a trackball in the arcade. Here the camera is behind the marble, the way never ends, and the point is the row of little marbles that follows. Keep those three.

- **The ball on the deck sets a speed, not a push.** `pad.ball.spin` (pixels a second) times `GEAR` is the speed the marble goes for, as far as `Marble.GRIP` allows. A still thumb brakes, a ball let go turns on for `TrackBall.GLIDE`.
- **Rules and drawing are apart.** `Course` lays the slabs, `Marble` is the ball, the row and its falls, `MarbleClock` the time, all without nodes. `SkyWay` draws them, `TinMarble` runs phases and score.
- **Coordinates:** `s` runs forwards, `x` to the right, `y` up. The marble stays at `z = 0` and the world slides past.
- **`Course.line`** is a list of marks for the bot: how fast for a gap, how slow for a corner, what to wait for. A new `Piece` needs its marks, and is shown once in the leg where it first turns up.
- **The row follows the trail,** so whoever is hit by a hammer drops off with everybody behind. A fall loses all of it.
- **Rims** close off the first two legs, corners included (`Slab.enter`, `leave`, `door`).
- **One resource ends it:** the clock. A gate gives what `MarbleClock.pace()` needs for the next leg, and that pace rises without end.
- **Slabs are built one per step** (`SkyWay.lay()`), each with its own mesh because every slab is different.
- **Places:** `MarblePlaces.ALL`, one per two gates, mixed in over `SkyWay.BORDER`.
- **Tuning:** constants at the top of `Course`, `Marble` and `MarbleClock`. `MarbleBot` plays the demo and the tests; `reflex`, `haste`, `wobble`, `lapse` and `greed` make it careless. Measured: a careless one lasts 1–2 min, an average one 2.5–4, a practised one 4–6, a very quick one 7–8.

### Tin Boxer

*Punch-Out!!* looks over the boxer's shoulder at people, *Rock 'em Sock 'em Robots* has two robots whose heads pop up. Here one looks out of one's own machine: a pot lid on a rail with three places, a glove on shears in each corner, and opponents made of kettles, toasters and clocks. Keep those.

- **It tells what is coming.** A glove drawn back at one side means a blow there, both above the head one down the middle. It flashes and grows, a lamp on the rail blinks, and the lamps on the belt count the blows left in the series.
- **Block to get a chance.** Only once its spring has run down does it stand open, for longer the more blows were blocked, and it still covers one cheek. Punching earlier does nothing but take the guard away for `PUNCH_TIME`.
- **Rules and drawing are apart.** `Bout` is one fight without nodes, `Foes` who comes and how they box, `Challenger` and `Gear` draw both sides, `Fans` the onlookers, `TinBoxer` runs phases, bolts and score.
- **Sides** are those of the picture everywhere: -1 left, 0 middle, 1 right.
- **Phases** inside `PLAYING`: `FIGHTING → DRIVING` (the wagon rolls on) `→ FIGHTING`, or `LOST`.
- **Places:** `BoxerPlaces.ALL`, one per two wins, mixed in over `Street.BORDER`.
- **Tuning:** constants at the top of `Bout`, habits in `Foes.ALL`. Announcements get shorter with every opponent without end, so every run ends. `BoxerBot` plays the demo and the tests; `reflex`, `pace`, `slip`, `blind` and `greed` make it careless. Measured: a careless one lasts 2–4 min, an average one 4–5, a practised one 5–7, a skilled one 8–9, a very quick one 17–21.

### Tin Fire

- **One stroke, one floor.** Each pedal pressed in turn lifts the water by one floor, holding one keeps it up there, letting go of both lets it sink. This is on purpose: pumping all the time would wear out the thumb. Measured, it takes about one stroke a second.
- **Rules and drawing are apart.** `Blaze` is one house with its windows, `Hose` pump, nozzle and wind, both without nodes. `HouseView` draws a house, `EngineView` the pump with its crew and the water, `TinFire` runs phases and score.
- **A window** has `heat` (the fire), `soot` (how much is gone, for good at 1) and `wet` (keeps it from catching fire). A person waving gives points once the fire there is out, paint tins burst and light everything around them.
- **Fair wind:** `Hose.margin()` lets the nozzle turn past the edge of the house as far as the wind blows, so that every window can be reached. The `fire` test checks it.
- **Phases** inside `PLAYING`: `FIGHTING → CHEERING → DRIVING → FIGHTING`, or `FALLEN` once a third of the windows is lost. Nothing carries over to the next house.
- **Two `HouseView`s take turns,** put together from a ground floor, storeys that share one mesh, and a roof. The camera moves back until the whole house fits.
- **Places:** `FirePlaces.ALL`, one per two houses, each with its own style of house, mixed in over `Street.BORDER`.
- **Tuning:** constants at the top of `Blaze` and `Hose`. Fire gets faster with every house without end, so every run ends. `FireBot` plays the demo and the tests; `reflex`, `haste`, `shiver`, `wit` and `lapse` make it careless. Measured: a careless one lasts 3.5–4 min, an average one 4–6, a practised one 5.5–7.5, a very quick one 5–8.5.

### Tin Castle

*Angry Birds* has the same sling and buildings to topple. Here somebody keeps coming, and the point is to pick the load that suits them. Keep that.

- **Three loads:** a boulder breaks shields and wood, pebbles hit a whole row but bounce off shields and wood, a pot burns and goes on burning on wood. `Siege.LOADS` and `Siege.SPECS` hold the numbers, the `castle` test who falls to what.
- **The sling pulls from where the thumb lands,** so that it need not look, and throws the other way. The ring shows where it comes down. `Siege.ASSIST` moves a shot that would just miss onto the nearest one, because a millimetre of thumb is about a unit of field. A shot let go too early waits until the catapult is ready.
- **Rules and drawing are apart.** `Siege` is the army, the shots and the wall without nodes. `Horde` draws whatever is in front of the wall, `Rampart` the castle, `CastleField` the ground, `TinCastle` runs phases, score and camera. `x` runs to the right, `d` away from the wall; `Horde.place()` converts.
- **Phases** inside `PLAYING`: `DEFENDING → ROLLING` (after every wave a short way, after every third to the next place) `→ DEFENDING`, or `BROKEN`.
- **One resource ends it:** the wall. The ten blocks on its edge show what is left, every wave mends `REPAIR`.
- **Hits in a row** wind the catapult faster (`QUICKER`), which is what a practised player lives on.
- **Text goes just in front of the wall** (`CastleHud._low()`), further up it would hide who is coming.
- **Places:** `CastlePlaces.ALL`, one per three waves, laid by `CastleField` beyond the upper edge and mixed in over `BORDER`. `CHUNK_LENGTH` is one wave of the shimmer in `psx_surface.gdshader`.
- **Tuning:** constants at the top of `Siege`. Waves grow and march faster without end, so every run ends. `CastleBot` plays the demo and the tests; `reflex`, `haste`, `shiver`, `lead` and `muddle` make it careless. Measured: a careless one lasts 2–5 min, an average one 4.5–6.5, a practised one 6.5–8.5, a very quick one 7–8.

### Tin Beat

*Guitar Hero* has a flat highway of notes and *Patapon* gives orders by rhythm. Here the pins of a music box roll over a barrel to a steel comb, and a parade marches to it. Keep the barrel and don't add commands.

- **It must be playable without sound:** a pin is due when it meets the comb, every shape has its lane and drum, and the four lanes are exactly as wide as the picture so that each ends right above its drum (`_place_camera()`, checked by the `beat` test).
- **Rules and drawing are apart.** `Drumline` holds pins, verses, streak and who still marches, `Tunes` makes up the tunes, `LagMeter` measures late sound, all without nodes. `BarrelView`, `Parade` and `ParadeStreet` draw them, `TinBeat` runs phases, music and score.
- **The clock follows the music,** never the other way round: `_follow()` closes small gaps bit by bit, jumps over larger ones and starts the music again when it lost its place. `Drumline.time` is seconds of music, negative while it counts in. After a pause it steps back `REWIND` seconds.
- **`has_music` is false in headless runs,** the clock then goes by `delta` alone. The `beat` test turns it on for one check in real time.
- **SYNC** in the menu: drum along with ticks, the middle of the offsets goes into `save.lag`.
- **Phases** inside `PLAYING`: `MARCHING`, or `SCATTERED` once nobody is left.
- **One resource ends it:** `parade`, how many still march. A missed pin costs more than a stroke where nothing is, good drumming brings them back.
- **Places:** `BeatPlaces.ALL`, one per two verses, each with the tune of the same number in `Tunes.ALL`, mixed in over `Street.BORDER`. A changed seed there is a new melody.
- **Tuning:** constants at the top of `Drumline`. Tempo and number of pins grow with every verse without end, so every run ends. `BeatBot` plays the demo and the tests; `jitter`, `blind`, `hand` and `reading` make it careless. Measured: a careless one lasts 1.5–2 min, an average one 3–3.5, a practised one 4–5, a skilled one 6–7, a very quick one 10–11.

### Tin Kite

Kite fighting itself belongs to nobody. A thumb pulls the string for speed and lets go to turn, so one hand does everything. Keep that, and the becak.

- **Held, the kite flies where its nose points; loose, it turns clockwise.** Where two strings cross, the one that runs cuts the one that stands still. A rival warns before it pulls: it trembles and blinks.
- **Rules and drawing are apart.** `KiteDuel` is the sky with its kites and strings without nodes, `Kites` and `KiteView` draw them, `Becak` the cart, `KiteStreet` (a `Street` with clouds) what lies behind, `TinKite` runs phases and score.
- **Phases** inside `PLAYING`: `FLYING → ROLLING` (every `CUTS_PER_PLACE` cuts) `→ FLYING`, or `LOST`.
- **One resource ends it:** the thread. Catching a kite that was cut mends some.
- **Places:** `KitePlaces.ALL`, mixed in over `Street.BORDER`.
- **Tuning:** constants at the top of `KiteDuel`. Rivals get sharper and tougher with every cut without end, so every run ends. `KiteBot` plays the demo and the tests; `reflex`, `slack`, `pace`, `nerve` and `lapse` make it careless. Measured: a careless one lasts 1.5–2.5 min, an average one 2.5–4, a practised or very quick one 4–5.

### Tin Trapeze

- **Hold, swing, let go, hold again.** Sliding the thumb with the swing adds height, letting go flies, a new touch closes the hands. Closing them too early means missing the bar.
- **Rules and drawing are apart.** `TrapezeAct` swings, flies and catches without nodes, `Rigging` draws masts, bars and hoops, `Acrobat` the monkey, `TrapezeStreet` follows wherever it goes, `TinTrapeze` runs phases and score.
- **Every gap can be made:** `flights` checks it with a quick bot. A new kind of bar needs its length in `LENGTHS`.
- **Phases** inside `PLAYING`: `SWINGING`, or `QUIET` once the crowd has lost interest. A fall into the net costs applause and time, not the run.
- **One resource ends it:** the applause, which drains faster with every catch.
- **Places:** `TrapezePlaces.ALL`, one per eight catches.
- **Tuning:** constants at the top of `TrapezeAct`. `TrapezeBot` plays the demo and the tests; `reflex`, `care`, `jitter` and `lapse` make it careless. Measured: a careless one lasts 0.5–2 min, an average one 2–5, a practised one 1.5–5.5, a skilled one 4–6, a very quick one 5.5–6.5.

### Tin Central

*Hello Operator* and the like are about managing calls in a realistic switchboard. Here an octopus runs it, callers ask with a picture, and the holes on the deck lie as the houses do in the picture. Keep those three.

- **A call shows the sign of the house that is wanted.** Signs differ by outline, never just by colour. A cord is drawn from hole to hole or both are tapped, a tap on the cord of two who have hung up pulls it out.
- **Always solvable:** nobody wants a house that somebody else wants, and patience stands still while the wanted one is talking. `switchboard` counts calls that cannot be put through.
- **Rules and drawing are apart.** `Exchange` holds houses, cords and fuses without nodes, `TownView` draws a town (two take turns), `Operator` the octopus, whose raised arms are the free cords, `TinCentral` runs phases and score.
- **All houses are shaped in `_ready()`** (`TownView.prepare()`); shaping a town while rolling would stutter.
- **Phases** inside `PLAYING`: `WORKING → ROLLING` (twelve calls, then every cord has to be out) `→ WORKING`, or `DARK`.
- **One resource ends it:** five fuses. Whoever waits too long blows one, twelve right ones in a row bring one back.
- **Places:** `CentralPlaces.ALL`, each with its own kind of house. Texts go into the sky, further down they would hide bubbles or the octopus.
- **Tuning:** constants at the top of `Exchange`. `CentralBot` plays the demo and the tests; `read`, `pace`, `slip`, `lapse` and `tidy` make it careless. Measured: a careless one lasts 1.5–3.5 min, an average one 3–4.5, a practised one 4.5–6, a skilled one 6.5–9, a very quick one 9.5–11.5.

### Tin Safari

*Pokémon Snap* rides on rails past creatures and rates photos in an album. Here the animals are wind-up toys with a key, a card asks for one of them in one act, and film runs out. Keep the key, the card and the film.

- **The key tells what comes.** It turns backwards for `WARN_TIME` before an animal hops, spins or sings. The card shows the wanted animal live, doing what is asked.
- **Rules and drawing are apart.** `Safari` holds animals, card, film and stars without nodes. `AnimalView`, `CardView` and `SafariLand` draw them, `TinSafari` runs phases, aim and score.
- **Photos are real:** `PhotoLab` lets a second camera draw the same world once per shot. `PhotoLab.warm_up()` and `CardView` have to be drawn while the picture is black, otherwise the first photo freezes the game.
- **`SafariLand`** is a `Street` turned by a quarter, so that it comes towards the eye.
- **Phases** inside `PLAYING`: `WATCHING → ROLLING` (every six cards) `→ WATCHING`, or `DONE`.
- **One resource ends it:** the film. A shot costs one, the wanted photo gives one or two back, a card that ran out costs three.
- **Places:** `SafariPlaces.ALL`, each with its own animals.
- **Tuning:** constants at the top of `Safari`. `SafariBot` plays the demo and the tests; `reflex`, `shiver`, `pace`, `room`, `haste` and `lapse` make it careless. Measured: a careless one lasts 2–4 min, an average one 2–4.5, a practised one 5–7.5, a skilled one 6–9, a very quick one 6.5–9.

### Tin Rocket

*Spaceteam* and *Bop It* shout commands. Here nothing is said: five needles wander off, and each has a control of its own kind right below it. Keep the needles and don't add commands.

- **Five kinds of drift for five kinds of control:** the lever is set against a need that wanders, the dial turns its needle back, the switch only chooses the side it moves to, the pump has to be held, the cord lets everything off at once. A new gauge needs a habit and a control that none of the others has.
- **They wake up one after another** (`Cockpit.WAKES`), each with a hint. The rocket shows the same as the gauges: flame, nose, lean, window, steam.
- **Rules and drawing are apart.** `Cockpit` is the five gauges without nodes, `RocketView` the rocket, `Heavens` everything that sinks past it, `RocketHud` the dials, `TinRocket` runs phases and score. The rocket stays where it is, `climbed` counts how far it would have come.
- **Phases** inside `PLAYING`: `READY` (on an island until the lever goes up) `→ CLIMBING`, or `FALLING`.
- **One resource ends it:** the hull. Red gauges wear it, it mends only while none is red.
- **Places:** `RocketPlaces.ALL`, one per `LEG` units, mixed in over `Heavens.BORDER`.
- **Tuning:** constants at the top of `Cockpit`. All drifts get faster without end, so every run ends. `RocketBot` plays the demo and the tests; `glance`, `ease_off`, `shiver`, `lapse` and `wit` make it careless. Measured: a careless one lasts 1.5–2 min, an average one 2–2.5, a practised one 3–4, a skilled one 5–6.5, a very quick one 10.

The stick script is `TouchStick` because Godot 4.8 has a native `VirtualJoystick` class. `config/name` decides the `user://` folder, so renaming the app loses saves unless they are copied.

## Decisions where the Tin Platoon GDD is unclear

- **Enemy bullet speed:** the GDD gives 8.5–12.0 u/s but also says it is always slower than the player's 6.5 u/s move speed. The code uses 8.5–12.0.
- **Wave end:** 30 seconds or `12 + 4 × wave` kills, whichever comes first.
- **Meta currency:** saved as score / 100 per run, but nothing displays or spends it.
- **Pickups:** the collision layer is reserved; the GDD defines no pickups.
