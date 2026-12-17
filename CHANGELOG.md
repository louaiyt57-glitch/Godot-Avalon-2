## Unreleased — talismans (rings)

### Added
- `scripts/talismans.gd` (new): four rings, one worn at a time —
  Iron (damage taken −12%), Ember (Estus heals +30%), Serpent (souls gained
  +15%, not applied to a recovered death orb) and Wolf (roll costs −25%).
- `scripts/ring_relic.gd` (new): ring pickup resting in the world — a
  coloured ring of light over a thin beam, collected once by walking into it.
- `scripts/talisman_panel.gd` (new): pause-menu sheet «التمائم» listing
  found rings with equip/unequip; unfound rings show as silhouettes.
- `scripts/game.gd`: four relic spots (iron: hidden alcove behind the
  illusory wall; wolf: the waste west of the maze; ember: the forest floor;
  serpent: the city plaza), first pickup auto-equips, Equip toggle, pause-menu
  button, `apply_rings` on load; `add_souls` applies the Serpent bonus.
- `scripts/player.gd`: `ring` field; damage, Estus heal and roll cost call
  through `Talismans.scale`.
- `scripts/save_game.gd`: saves `rings` found and the worn `ring`;
  `scripts/soul_orb.gd` passes `bonus=false` so recovered souls don't grow.
- `export_presets.cfg`: version 1.42.

## Unreleased — weapon arts

### Added
- `scripts/player.gd`: weapon arts. **V** (or the **ART** touch button) spends
  30 focus with a 1.2 s cooldown that is shared by all three weapons: the
  sword sweeps a full 360° crescent hitting everything within 3.1 m (and
  breakables), the pistol fans three bolts at ±10°, sorcery releases a ring
  of six fireballs. Refused mid-action, on cooldown or short of focus.
- `scripts/touch_ui.gd`: ART button above the cluster; dims while not ready.
- `scripts/game.gd`: weapon label now shows the current weapon and its art
  (`SWORD · V: CRESCENT`).
- `export_presets.cfg`: version 1.41.

### Checks
- `probe_art` 20 checks `fails=0`; `probe_hollow`, `probe_mimic` unchanged green;
  `probe_parry` fails identically on the stashed baseline (pre-existing).

## Unreleased — hollowing

### Added
- `scripts/game.gd`: the curse. Every death takes 5 HP off the max (capped at
  6 bites, 90 of 120), applied to the live player at once. At any bonfire a
  line shows the price; **H** prays it all back for 120 souls per hollow —
  refused away from a fire or short of souls. A dead player cannot stack a
  second bite, and the count round-trips through the save.
- `scripts/player.gd`: `hollow_cut` — the cap the curse holds back; the heal
  and every refill clamp to what is left.
- `scripts/save_game.gd`: `hollows` in the JSON save.

### Checks
- `probe_hollow` 22 checks `fails=0`; `death`, `stats`, `menu` unchanged green;
  `kindle` and `warp` fail identically on the stashed baseline (pre-existing).

## Unreleased — the mimic chest

### Added
- `scripts/mimic.gd` (new): a chest in the desert by the second fire that is a
  monster. Sealed, it is the stock kaykit chest with one tell: the lid breathes
  a degree open and settled again. Inside 3.6 m it wakes — the lid swings back
  on a black throat, two rows of bone teeth, a lolling tongue and two amber
  eyes, with a heavy hit and the line «الصندوق تحرّك — ليس كنزًا». It then hops
  after the player (2.9 m/s), telegraphs a bite for 0.48 s (jaw wide, tongue
  lashing) and lunges 0.26 s for 27 damage and 22 bleed. A parry staggers it
  1.1 s; riposte 2.1x, backstab 1.9x. Sword blows land even while it is sealed,
  and wake it angry. Death bursts the lid, puffs debris, pays 480 souls and 3
  bone shards, and leaves a stripped husk.
- `scripts/game.gd`: spawns it at (66, 20), on the ground height, facing the
  path; `mimic_dead` keeps it gone.
- `scripts/save_game.gd`: `mimic_dead` round-trips; a reload after the kill does
  not bring the chest back.

### Checks
- `probe_mimic` 17 checks `fails=0` (sealed, not lockable, wakes by distance,
  refuses to bite across a ledge, bites, dies in three blows, pays out, saves,
  stays gone on reload); `parry`, `guard`, `secret`, `menu` `fails=0`.
- Rendered offscreen with xvfb (closed and open) to confirm the lid, throat,
  teeth and tongue read at phone distance.

## Unreleased — the illusory wall

### Added
- `scripts/biome_build.gd`: one closed east stretch of the maze's outer wall,
  away from the gate, is rebuilt as a 5 m x 3.5 m doorway with a sealed alcove
  beyond it (floor, back and side walls, low ceiling, a candle) and is reported
  to the caller as `secret`. Everything else in the maze is unchanged.
- `scripts/illusory_wall.gd` (new): a stone panel that looks like the wall it
  hides. Within 6.5 m a violet seam breathes in the mortar; at 4 m it whispers
  once. Three sword blows ring hollow, shake the panel and brighten the cracks;
  the third drops it into rubble, kills the collider and leaves the doorway
  open. One box mesh, one box collider, one faint emission.
- `scripts/player.gd`: sword blows now also test the `breakables` group with
  the same reach and arc — a blow on stone gets hitstop but no focus, bleed or
  backstab. The pistol does not open walls.
- `scripts/game.gd`: the hidden cache pays once — 900 souls, 3 bone shards and
  an **Estus shard** that raises the flask cap by one for good; the wall, the
  shard and the emptied cache are all saved.
- `scripts/save_game.gd`: `estus_shards`, `secret_open` and `secret_taken`
  round-trip; a reload restores the fallen wall without rubble or a toast.

### Checks
- `probe_secret` 28 checks `fails=0`; `parry`, `guard`, `caster`, `death`,
  `stats` `fails=0`. `bleed`, `systems` and `loot` fail identically with these
  changes stashed, so not caused here.
- Not visually verified: no GPU in this workspace, so the seam glow and the
  alcove light at phone distance want a device pass.

## Unreleased — sorcery in the maze

### Added
- `scripts/enemy.gd`: the lich is the first body that casts. In the band
  **4.5–17 m** and with clear line of sight it plants its feet for a **0.85 s**
  channel — a violet orb swelling in its hand is the only tell — then looses a
  **soul bolt** (13.5 m/s, 23 damage). The bolt stops on a wall, and aim is
  taken at release, so a roll or a side step during the channel makes it miss.
  Inside 4.5 m it **backs away** instead of swinging, so pinning it against a
  wall is the answer. Cooldown 3.2 s; skeletons, beasts and the wyrm never cast.
- `scripts/game.gd`: `enemy_bolt(from, aim, dmg, speed, src)` fires the pooled
  projectile at the player group, self-lit so it reads in the dark maze.

### Fixed
- `scripts/projectile.gd`: shots aimed at the player now test the player's
  collision layer; before, a bolt learned toward the player passed through them
  and read as a dodge that never landed.

### Added
- `scripts/player.gd`: the game's first status effect. A cut from a creature
  with teeth or rusted steel tops up a crimson **bleed** bar (0–100) instead of
  only taking health. The bar holds for **2.6 s** after the last cut, then
  closes at **18/s**. At a full bar the wound **bursts**: **10% of max health**
  straight through a guard, a blood ring on screen, the line «نزيف — N ضرر»,
  and a **1.2 s** grace before it can build again. `bleed_cut()`,
  `bleed_tick()` and `clear_bleed()` are the API; `bled(amount)` is the signal.
- `scripts/enemy.gd`: `bleed_power()` per species — 19 skeleton, 12 minion, 17
  cobra, 15 croc, 14 bear, 15 tiger, 11 spider, 10 crab, 9 wolf/hornet, 8 boar,
  7 rat/bat, 6 raven/fox; elites **1.45×**. The lich and every sorcery path
  draw no blood.
- `scripts/boss.gd`: Vharak's bite drags hooked teeth, 12 bleed in phase 1 and
  16/20 in the later phases.
- `scripts/game.gd`: a thin crimson bar under the health bar, hidden at zero,
  turning white-hot red past two thirds — the cue to break off and let the
  wound close.

### Changed
- `scripts/player.gd`: a guard turns aside **45%** of the buildup but never all
  of it, so blocking a rusted blade still fills the bar. Revive and warping
  between fires close the wound; death wipes it.
- `scripts/game.gd`: `warp_to_other_fire()` clears the wound along with the
  refill.

### Checks
- `probe_bleed` 30 checks `fails=0`; regressions `guard`, `backstab`, `estus`,
  `forge`, `warp`, `death`, `loot` all `fails=0`.

## Unreleased — the burning blade

### Added
- Charcoal pine resin (`scripts/player.gd`): a charge coats the blade for
  **30 s**. Every sword blow then does **1.45×** damage, sparks turn ember
  instead of gold, and an OmniLight on the weapon tip breathes warm orange,
  dimming over the last three seconds and dying with a puff. Small embers
  trail off the edge while it burns. **T** (or the **RES** touch button between
  ATK and LOCK) applies a coat.
- `scripts/loot.gd`: chests can now pay **+2 resin** (12% of the table, 80
  souls alongside); the other weights were scaled down so the table still
  sums to 100.
- `scripts/game.gd`: a `RESIN ×n` / `RESIN 28s` line under the estus count,
  hidden while the pouch is empty, and `MAX_RESIN` caps the pouch at 9.
- `scripts/touch_ui.gd`: the **RES** button carries the charges left, turns
  amber with the seconds left once lit, and disappears with the pistol or
  staff in hand.

### Changed
- `scripts/player.gd`: a coat is refused mid-swing, with the pistol or staff
  out, and while the last coat still burns, so the pouch cannot be emptied in
  one breath. Death snuffs the coat — no free seconds on the run back.
- `scripts/save_game.gd`: the pouch is saved and restored with the run.

### Build
- `build/avalon-2-v1.33.apk` — versionCode 33, arm64-v8a.

## Unreleased — the turned blade

### Added
- Parry (`scripts/player.gd`): a fresh press of the guard — **C** or the **GRD**
  button — now raises a **0.26 s** parry window instead of only a block. A
  front blow caught inside it deals no damage, spends 6 stamina, drops the
  guard and leaves the attacker reeling; a parry that meets nothing locks the
  parry for **0.7 s**, so mashing the button buys nothing.
- Riposte (`scripts/enemy.gd`): a skeleton reeling from a parry (1.9 s
  stagger) takes **2.4×** damage from the next blow inside a **2.1 s** window,
  then the opening is spent.
- `scripts/game.gd`: `spawn_parry_fx` — a hot white ring and a fan of sparks
  where the blade caught the steel.
- `scripts/boss.gd`: a parried bite costs the wyrm **70 poise**; the wyrm
  itself cannot be riposted.

### Changed
- `scripts/player.gd`: `_drop_guard` spends an open parry window too, so a
  roll or a swing can never parry.
- `scripts/enemy.gd`, `scripts/boss.gd`: attacks hand the player their body,
  so a parry knows who to stagger.

### Build
- `build/avalon-2-v1.32.apk` — versionCode 32, arm64-v8a.

## Unreleased — kindling the flame

### Added
- Kindle (`scripts/game.gd`, `scripts/bonfire.gd`): standing at the bonfire
  shows a line with the price, and **K** (the **KND** touch button, which only
  appears with the fire in reach and the souls in hand) burns souls to raise
  the Estus cap by one charge. Three burns, dearer each time — `300 → 700 →
  1400`, cap `3 → 6` — and the flask is refilled to the new cap on the spot.
- `scripts/bonfire.gd`: the fire flares on a burn (three times the flames, the
  light thrown to 4.2) and settles back to the resting fire after 1.4 s.
- `scripts/touch_ui.gd`: the `KND` button under `EST`, hidden unless the burn
  is actually offered.
- `scripts/save_game.gd`: kindlings and the Estus cap are written with the run,
  so a kindled flame survives the app dying; older saves load at `×3`.

### Changed
- `scripts/player.gd`: `estus_max` (starts at 3) — a bonfire rest and a death
  refill to it instead of the hard-coded three.
- `scripts/game.gd`: a chest that tops the flask up now caps at the kindled
  Estus ceiling rather than the old constant.

### Build
- `build/avalon-2-v1.31.apk` — versionCode 31, arm64-v8a, 41.7 MB;
  `apksigner verify` exit 0 and `zipalign -c 4` exit 0. Local only: the branch
  push is waiting on an approval (see PENDING.md).

## Unreleased — the blade raised

### Added
- Guard (`scripts/player.gd`): hold **C** (or the **GRD** button on touch) to
  raise the sword across the chest. A blow that lands on the front is cut to
  **25%** and spends stamina at `1.7 ×` the incoming damage; a blow from the
  back ignores the blade entirely and lands whole.
- Guard break: if the stamina bar cannot pay for a block, the guard shatters
  instead — the blow lands at full damage, the stance drops, and the blade
  cannot be raised again for 1.1 s.
- `scripts/weapon_anims.gd`: a looping `Guard` clip (braced blade, slow
  breathing) authored on the mannequin's own bones; `scripts/touch_ui.gd` gains
  the held `GRD` button, tracked by finger index so sliding off it still lowers
  the blade.
- A block trades health for stamina: a 40-damage knight swing costs 68
  stamina, so two or three blocks empty a full bar — the roll stays the safe
  answer and the guard is the greedy one.

### Changed
- `scripts/player.gd`: rolling, attacking, teleporting or dying drops the
  guard, and movement under guard is half speed with no sprint — the stance is
  a commitment, not a free aura.

# Changelog

All notable, player-facing changes to Avalon II. Newest first.

## Unreleased — the flask up

### Added
- Estus, the souls way (`scripts/player.gd`): the charge is spent the moment
  the hand moves and the heal only lands at the **gulp**, 0.55 s into a 1.15 s
  raise. A bottle now sits in the left hand (`EstusFlask`, bound to
  `DEF-hand.L`) and glows warm through the swallow, the HUD line reads
  `ESTUS ×2 …` then `ESTUS ×2 +`, and a generated `assets/audio/drink.wav`
  plays on the raise.
- `scripts/weapon_anims.gd`: a `Drink` clip authored on the mannequin's bones —
  left arm up to the mouth, head tipped back, arm lowered.
- `scripts/game.gd`: `spawn_heal_fx()` — a small golden ring and motes at the
  chest when the gulp lands.

### Changed
- A blow that lands with the flask up **cancels the whole swallow**: the
  charge is already gone and the heal never comes. Walking is capped at 35% of
  normal speed while drinking, with no roll and no attack, so the drink is a
  real commitment instead of a free heal.

## Unreleased — a blow into the back

### Added
- Backstabs (`scripts/enemy.gd`): a sword hit that reaches the back a knight
  has turned away from lands **1.9×** the damage, always breaks poise (a
  1.1 s stagger), plays the heavy hit at a lower pitch, and throws blood-red
  sparks at the spine instead of the usual gold ones (`scripts/player.gd`).

### Changed
- `scripts/enemy.gd`: the body locks its facing while committed — awaken,
  windup, attack, recover and stagger. Before, a knight kept pivoting
  mid-swing, so stepping behind its shoulders bought nothing; now that
  turn-around is the window the backstab is built on.
- `scripts/enemy.gd`: a swing only covers the arc the knight was facing when
  it committed, so rolling behind a swing leaves the blade in empty air
  instead of striking through the knight's own back.

## Unreleased — a boss announces itself

### Added
- `scripts/boss_intro.gd` (new) — souls-style boss card. Crossing into the
  arena now slides two black letterbox bars over the screen and fades in
  **VHARAK, THE ASHEN WYRM** above a thin blood-red rule with «زعيم الساحة»
  under it. The bars retreat after 2.2 s and leave the HP bar carrying the
  fight; the card tears down at once if the wyrm dies (or you do), and touch
  passes through it so the first roll of the fight still lands.

## Unreleased — the dungeon garrison is skeletons, and they move right

### Fixed
- `scripts/monster_model.gd`: the clip resolver guessed by substring, so a walk
  request landed on **Running_A** and a dodge roll landed on
  **1H_Melee_Attack_Jump_Chop**; a poise break and a death played nothing
  sensible on any non-knight rig. It now maps canonical names (idle, walk, run,
  attack, attack_alt, attack_thrust, hurt, dodge, death, spawn, cast) onto the
  real clips in order, and `has_clip()` reports what a rig can actually do.
- `scripts/enemy.gd`: enemies **wake up**. The first time a skeleton sees you it
  plays `Skeletons_Awaken_Floor` for 0.9 s before it stands and chases; melee
  swings now cycle chop / diagonal slice / stab; a poise break plays `Hit_A`.
- `scripts/enemy.gd`: a rig with its own death clip is no longer also rotated
  -90°, which buried the corpse through the floor. It falls on its own, then
  sinks and fades.

### Removed
- The chibi cyclops and the cthulhu bruiser are gone from every dungeon spawn.
  The nine garrison spots are now skeleton / minion only, and the town's elite
  guard is a lich (`Skeleton_Mage`) instead of the cyclops.

### Checks
- `probe_monster`: walk→Walking_A, run→Running_A, dodge→Dodge_Forward,
  attack→1H_Melee_Attack_Chop, alt→Slice_Diagonal, thrust→Stab, hurt→Hit_A,
  death→Death_A, spawn→Skeletons_Awaken_Floor; idle→awaken→chase observed on a
  live skeleton; `RESULT fails=0`.

## Unreleased — a title screen to start from

### Added
- `scripts/game.gd`, `_build_start_menu()`: the game now opens on a title
  screen instead of dropping you into the dungeon mid-fight. It holds **PLAY**
  (the only way into the world), **متابعة آخر حفظ** (continue the last save,
  shown only when a save exists), **حفظ اللعبة** (save, shown once a run has
  started) and every setting in one place: quality, frame lock, sound, fog,
  glow, shadows and enemy visibility, on a two-column grid.
- The pause menu has a **القائمة الرئيسية** row that returns to the title
  screen; PLAY there resumes the same run.
- The title screen pauses the tree, so the dungeon does not fight while you
  read the menu. Headless probes skip it with `AVALON_AUTOPLAY=1`.

### Changed
- Settings text is built once and written to both menus, so changing quality,
  frames or volume from either one updates the other.
- `_menu_button` takes optional padding/min-height, which the title rows use to
  fit nine rows in a landscape phone viewport.

### Checks
- `probe_menu`, 19 checks, `RESULT fails=0`: panel up and tree paused at boot,
  PLAY present, all seven setting rows present, same text in both menus, a
  volume change shows in both, PLAY unpauses and hides the panel, the label
  turns into resume, the save row appears, save writes a file, the pause menu
  returns to the title, load restores the run.
- Regression after the change, `RESULT fails=0`: boss (14), lock (15),
  glitch (15), soak (900 frames), skills (49), stats (28), systems (24),
  death (12), loot (18), dust (12), pistol (10).
- Rendered the menu at 960×540 and 800×380: all seven settings rows fit
  without scrolling; only the one-line controls hint sits below the fold.

## Unreleased — skeletons in the dungeon, a wyrm for a boss

### Changed
- The dungeon's opening enemies were animals (wolf, spider, rat, slime, boar,
  hornet, croc, bat, leech) pulled from the bestiary and they stood still and
  read as scenery. The nine spawn spots near the start are now the animated
  KayKit skeletons and minions, so the first room is a fight that moves.
- The boss model is the earth dragon (`assets/bestiary/earth-dragon-lowpoly__earthdragon.glb`),
  4.6 m tall with its own idle loop, a wider capsule and an `OmniLight3D` aura
  that glows before a swing and shifts colour per phase. Its name is now
  **VHARAK, THE ASHEN WYRM**.
- The training objective says "kill 3 skeletons" instead of "3 knights".

### Fixed
- The boss's health bar never moved. The fill is a `ColorRect` with its anchors
  stretched over the full bar, so setting `size.x` was overwritten by the layout
  every frame; it now sets `anchor_right` to the hp ratio (0.80 at 760/950).
- The bar stayed on screen after a kill: the hide call lived in a branch that
  only ran when the ratio changed, so the last frame kept it. It now hides in
  `_on_boss_defeated` and is forced hidden in the HUD update.
- Two per-frame script errors: the target bar read `species`/`elite` off the
  boss (which has neither) and the lock reticle did the same. Both are
  null-safe now, and anything in the `boss` group draws the reticle red.
- A tween drove `transparency` on a `MeshInstance3D` in the boss script, which
  that node does not have; it fades `albedo_color:a` instead.
- The dungeon entrance was near-black: three extra torches around the spawn
  cells, brighter and longer torch range, and a shadowless fill light on the
  entrance. The spawn frame now reads the floor, the walls and the banners.
- The FPS counter sat on top of the weapon line in the top-right corner; it
  moved to its own row below it.

### Checks
- `probe_boss`, 14 checks, `RESULT fails=0`: 950 hp pool, entrance fill light
  present, player on the floor, no animal bodies left in the dungeon, bar full
  on engage, target line "BOSS 950 / 950", damage to 760 moves the bar to 0.80,
  bar hides on death.
- Regression, all `RESULT fails=0`: lock (15), glitch (15), soak (900 frames),
  skills (49), stats (28), systems (24), death (12), loot (18), dust (12),
  pistol (10).
- Rendered frames at 960×600: the start room lit with skeletons on both sides,
  and the wyrm standing in the arena with the boss bar full.

## Unreleased — a lock-on aiming circle

### Added
- `scripts/lock_reticle.gd`: pressing LOCK draws a circle with four ticks and a
  centre dot over the locked body, sized from its projected feet-to-head height
  so a knight and a cyclops both read at a glance. Gold for a normal enemy, red
  for an elite/boss.
- The world-space ring over the head now clears the body: it uses the species
  height (`enemy.height`, 1.7 for a knight, 3.66 for the cyclops) instead of a
  fixed 2.1 m, and it is placed on the same frame the lock is taken.

### Fixed
- The reticle used to appear at the world origin for one frame on the first
  lock, before the next physics tick placed it.
- The first version's ground ring read as a band around a boss's waist, so it
  is gone; the HUD circle replaces it.

### Checks
- `probe_lock`, 15 checks, `RESULT fails=0`: lock takes a target, the ring
  clears the body, a big body lifts the marker, the ring follows the body, a
  dead target drops the lock and hides everything, a second LOCK clears it, and
  the HUD circle tracks and clears with the lock.
- Regressions all `fails=0`: skills, pistol, stats, systems, death, soak, loot,
  glitch, dust.
- Rendered frame at 800×600: one red circle over the elite cyclops, centred on
  the body, no overlap with the target bar.

## Unreleased — a skill tree over the sword, the pistol and sorcery

### Added
- `scripts/skill_tree.gd`: 24 nodes, six per branch, bought once with souls.
  Blade (edge, rolling cut, heavy momentum, guard break, combo flow, blood
  recall), Gunplay (steady aim, quick hands, lock crit, piercing round, muzzle
  discipline, overcharge), Arcane (arcane focus, swift cast, ember burst, ward,
  focus furnace, grand bolt) and Hybrid (spellsteel, trinity, magic round,
  battle meditation, leech edge, soul temper). Every node names its
  prerequisite, has no prerequisite loops, and merges into one effect
  dictionary — `_mult`/`_scale` keys multiply, the rest add.
- `scripts/skill_panel.gd`: four tabs with an owned count, one row per node
  (English and Arabic name, kind, souls, prerequisite, effect), a 50 px buy
  button, and a respec button that refunds 50% of everything spent.
- Effects land in the real combat paths in `scripts/player.gd`: sword damage,
  post-roll sword window, heavy stamina cost, charged heavy that spends 10
  FOCUS, FOCUS returned when a roll ends, bolt damage/speed/lock crit, piercing
  bolts that carry through one body, spell damage and cost, ward damage
  reduction, and the sword→bolt→spell trinity (+50% for the next hit).
- `scripts/projectile.gd`: `pierce` and `on_hit`; a piercing bolt passes one
  extra body and each body is damaged once.
- The tree is opened from the pause menu ("شجرة المهارات") and saved with the
  run (`scripts/save_game.gd` stores the unlocked ids).

### Fixed
- `player.refresh_skills()` added the FOCUS bonus twice and never clamped the
  current FOCUS after a respec.
- `skill_panel._refresh()` only queued the old rows for deletion, so a tab
  switch drew both the old and the new row set for a frame (and the stale buy
  buttons could still be pressed).

### Checks
- `probe_skills`, 46 checks, `RESULT fails=0`: 24 nodes with 6 per branch and
  no dangling prerequisite; a locked node costs nothing; buying deducts the
  price and a repeat buy is refused; `edge` measures exactly +8% in the real
  `_melee_hit` path; respec refunds half and restores 1.0; HVY costs 11 stamina
  instead of 13; a charged heavy spends 10 FOCUS and the next swing is uncharged;
  a roll returns 3 FOCUS; three different hit kinds arm the trinity; a warded
  40 hit costs 30; one bolt damages two enemies in a line; save/load restores all
  12 bought nodes and the souls; the panel opens on the blade tab, lists six
  rows per tab, buys through a real button press and closes.
- Regressions all `fails=0`: pistol, stats, systems, death, soak, needle, loot,
  enemy, glitch, dust.
- Rendered frame: the panel is centred at 960×960, RTL text reads correctly,
  no overlap or clipping, owned rows marked "مفتوح".

## Unreleased — six trainable stats, a soul cost curve and a respec

### Added
- `scripts/stats.gd`: the character sheet. Six stats — vitality, endurance,
  focus, agility, strength, marksmanship — each 1→40 with a soft cap at 20.
  Level 1 reproduces the old fixed numbers exactly (120 HP, 130 stamina, 100
  focus), and every point has a stated effect: HP and estus healing; stamina,
  regen and roll cost; focus capacity and regen; walk/sprint speed, roll
  i-frames and action time; sword and heavy damage; bolt damage, bolt speed,
  fire rate and +8% on a locked shot once marksmanship reaches 10.
- Soul cost per point: `120 + 55·(level−2)^1.35` — 120 for the first point,
  2 843 for the twentieth. Soft cap makes the 21st point worth about a third of
  the 20th; the hard cap at 40 refuses further points.
- `scripts/stat_panel.gd`: the level-up sheet, opened from the pause menu. Each
  row shows the live value and what the pending points turn it into before any
  soul is spent; +/- allocate, "صرف الأرواح" pays, "إعادة توزيع" respecs for
  `300 + 90·(level−1)` souls. Touch targets are 54 px.
- Chest `+10 HP` upgrades stay outside the sheet (`player.bonus_hp`), so a
  respec can never take back what a treasure gave.

### Changed
- The old flat "200 souls → +10 HP" button now opens the stat sheet.
- C++ hooks the sheet needs: `PlayerMotor.set_speed_scale`,
  `PlayerCombat.set_stamina_regen`, `set_focus_regen`, `set_iframes`.

### Checks
- `probe_stats`, 27 checks, `RESULT fails=0`: level-1 values equal the old
  constants; first point 120 souls; five vitality points cost 917 and take
  HP 120 → 190; the panel preview matches a real point; soft cap +14 then +5;
  hard cap blocks point 41; the sheet's regen and speed reach `PlayerCombat`
  and `PlayerMotor`; respec returns to level 1, charges its price and keeps
  chest HP; save/load restores levels, max HP, souls and estus.
- Regressions all `fails=0`: pistol, systems, death, soak, needle, loot, enemy,
  glitch, dust.
- Rendered frame: the sheet is centred, every row readable, before/after values
  clear, no overlap with the HUD.

## Unreleased — the spear and the bow are gone; a pistol takes their place

### Changed
- Weapon slot 1 is now a pistol and slot 2 is sorcery; the spear and the bow
  were removed from the game (`scripts/player.gd`, `scripts/weapon_anims.gd`).
  The HUD line, the touch weapon button and the keyboard shortcuts (1/2/3)
  follow the new three-weapon set, and the weapon line moved to the top-right so
  it no longer sits under the centred hint toast (`scripts/game.gd`,
  `scripts/touch_ui.gd`).

### Added
- The pistol model is Kenney's Blaster Kit (CC0) at
  `assets/weapons/blaster/pistol.glb`, scaled to ~0.3 m and held in the right
  hand bone, with the grip painted gunmetal and a cyan cell that reads as
  charged.
- Two hand-authored clips, `Pistol_Raise` and `Pistol_Fire`, give the draw and
  the recoil the CC0 libraries do not ship.
- A light bolt leaves the muzzle at 95 m/s for 46 damage: a cyan emissive sphere
  with a point light that carries into the dark map, plus a 60 ms muzzle flash
  (one tip light and four crossed quads) built once and pooled across shots
  (`scripts/player.gd`, `scripts/projectile.gd`).
- A generated `pistol.wav` report in `assets/audio/`.

### Checks
- Headless probe, 12 checks, `RESULT fails=0`: three weapon models (sword,
  pistol, book); slot 1 selects the pistol and only it is visible; the model has
  geometry; a light attack enters `shoot`; the bolt damages an enemy 90 → 56;
  the muzzle flash is one light plus four quads and is reused, not rebuilt.
- Regression probes unchanged and green: systems, death, soak (900 frames),
  needle, loot, enemy, glitch, dust — every one `fails=0`, exit 0.
- Rendered frame under xvfb: the pistol sits in the right hand at believable
  size, the flash lights the ground, and the weapon line no longer overlaps the
  hint text.

## Unreleased — an objective needle that turns, and the lich actually being the lich

### Added
- A small brass chevron under the objective line turns toward the active
  step's place, with the distance beside it in the HUD's own English style
  ("37 M"). It is three lines of HUD, not a map — the souls answer to "where do
  I go": no minimap, no icons cluttering the screen. It hides when you are
  standing on the target, during the closing step, and once the opening chain is
  done (`scripts/quests.gd`).
- Distances resolve per step: the training arena, the bonfire, the chest, the
  boss, the forest's middle, the town and the maze's lich.

### Fixed
- The lich tag went to whichever enemy happened to be first in the `enemies`
  group, not to the lich that had just been spawned. Killing almost any enemy
  could therefore satisfy the last quest step, and the real lich at the end of
  the maze was not the one that counted. `_spawn_knight` now returns the node it
  built and that node gets the tag (`scripts/game.gd`).

### Checks
- Headless probe (28 checks): the needle is built on the HUD layer; it points
  straight up when the camera faces the target, right (π/2) for a target on the
  camera's right and around (π) for a target behind; the distance matches the
  real gap; it hides on the target and after the chain; all seven steps resolve
  to a point; exactly one live enemy carries the lich tag and it stands at the
  maze's lich point; four dungeon enemies killed and restored by
  `_respawn_enemies()` all stand on their own spots again; 600-frame soak with
  no script errors. `RESULT fails=0`.
- Rendered frame under xvfb (GL compatibility): the chevron and "37 M" sit on
  their own row under the objective text, gold on the dark stone, nothing
  overlapping.

## Unreleased — sprint dust and a victory screen that works

### Added
- Sprinting now kicks up dust (`scripts/dust_puff.gd`, `scenes/dust_puff.tscn`):
  each footstep while running raises a small cloud of three billboarded quads
  that rise and fade in half a second. They come from a 12-node pool
  (`dust_pool`), carry no physics and no lights, and walking leaves no dust.

### Fixed
- The victory screen reused the pause menu, so it read "Paused" and offered no
  way to keep playing — on a phone the only exits were restart or nothing. It
  now has its own title ("النصر") and an "أكمل الاستكشاف" button that closes the
  banner and resumes the run with the boss still dead.
- Winning left `game_over` set for the rest of the session, so a death after
  the boss would never show "YOU DIED", never drop a bloodstain and never offer
  a respawn. Continuing from the victory screen clears the flag.

### Checks
- Headless probes: dust (pool built, sprint steps raise puffs, pool never
  exceeded, everything returns after fading, walking raises none, a puff is
  three quads at the feet), victory flow (title, continue button, win kept,
  later pause normal, death after the win still ends the run and drops one
  bloodstain), plus the earlier loot, save/load, lock-on, stamina, bloodstain,
  boss, projectile and 900-frame soak checks. All seven probes exit 0 with no
  script errors.

## Unreleased — chest loot, save and bloodstain fixes

### Added
- Chests now roll a weighted reward instead of always paying 150 souls
  (`scripts/loot.gd`): a small soul pile (+120), a large pile (+340), a flask
  refill (Estus +1, capped at 5), a free upgrade (+10 max HP) or a jackpot
  (+650 souls, Estus +1, upgrade). The reward line appears as a toast when the
  chest opens.

### Fixed
- Max HP and the upgrade count were not written to the save file, so every
  upgrade bought with souls (and now chest upgrades) vanished on load.
  `scripts/save_game.gd` now stores both, and clamps the loaded HP to the
  restored maximum.
- Dying twice without reclaiming the previous pile left two soul orbs on the
  map, so souls could be recovered from both. A new death now replaces the old
  bloodstain (`scripts/game.gd` `_drop_souls`, orbs join the `soul_orbs` group).
- Lock-on stayed on a defeated knight: the camera kept strafing a corpse and
  attacks still aimed at it. The lock now drops as soon as the target leaves
  the `enemies` group (`scripts/player.gd` `_lock_target_alive`).
- Every enemy death logged `The tweened property "transparency" does not exist`
  because the death tween targeted the model's root `Node3D`. The stray tween
  was removed (`scripts/enemy.gd`).

### Checks
- Headless probes: loot table (weights sum to 100, distribution within 4
  points over 20k rolls, copy-not-mutate, all five rewards granted with the
  right stat change, Estus cap, real chest on the map pays once), save/load
  round trip (souls, max HP, upgrades), attacks/dashes with all four weapons
  (stamina inside `[0, max]`), lock-on (acquire + drop on death), pause menu
  upgrade, death → bloodstain → respawn → reclaim, no stacked bloodstains, a
  900-frame soak with quality-tier cycling, and every script parsing.
  Result: 0 failures.

## Unreleased
- Fog gate before the boss arena (`scripts/fog_gate.gd`, spawned in
  `game.gd` `_spawn_fog_gate`): a 60 m breathing mist wall on the arena's
  south edge. Walk in and it seals behind you; only VHARAK's death dissolves
  it. One box collider plus one unshaded translucent slab, no lights.
- Checks: `probe_foggate` 10/10, `probe_monster` and `probe_boss` fail=0.

## Round 38 — the forge

- Bone shards off the skeletons: 45% a shard, elites 80% for two, counted on
  a `SHARDS` line under the souls (hidden while empty).
- Blade reinforcement at the bonfire: **G** (or the **FRG** touch button)
  burns shards into the sword, five levels of +8% damage (1, 2, 2, 3, 4
  shards). A second prompt line above the kindle line prices the next level
  and says when the pouch is short.
- The level is permanent across death and is saved; from +3 a steady ember
  sits on the edge (warm OmniLight on the weapon tip) and the swing sparks
  shift from steel-white to forge amber.
- Checks: `probe_forge` 42/42 `fails=0`; `guard`, `backstab`, `resin`,
  `monster`, `death`, `stats`, `loot` `fails=0`; `menu` `fails=0` without
  `AVALON_AUTOPLAY`; `parry` fails identically with these changes stashed
  (probe artefact).

## Round 39 — second bonfire and warping
- A second campfire out in the open world, just past the dungeon exit, starts
  dark. Walk up to it once and it lights itself with a flare and a toast line.
- From either fire, **X** (or the **WRP** touch button) warps you to the other
  one. The destination fire gives the full rest: bars, flask, world back, run
  saved — the classic souls shortcut across the map.
- The discovery is saved, so the far fire stays lit after death or closing.
- Checks: `probe_warp` 16/16 `fails=0`; regressions `forge`, `kindle`,
  `stats`, `guard`, `backstab`, `death`, `loot` all `fails=0`.
