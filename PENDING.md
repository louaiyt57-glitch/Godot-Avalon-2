# PENDING — needs a human decision

Things this run skipped because they need approval (or a machine I do not have).
Nothing here has been done.

- **v1.42 APK (talismans)** — export not run this round; `build/avalon-2-v1.42.apk` is not built yet. Ring numbers (12% / 30% / 15% / 25%) and the four relic spots (especially forest (170, −2) and city (300, 18) — they sit on open-world terrain via `height_at`) want one phone/walk-through pass to confirm each beam is visible and reachable.

0. **Publish the `v1.36-android` release.** `build/avalon-2-v1.36.apk`
   (41,702,781 bytes, versionCode 36, signed, arm64) is built and verified
   locally; creating the GitHub release needs approval, so it stays on this
   machine. The bleed numbers (10% burst, 2.6 s hold, 18/s decay, 19 per
   skeleton cut, 1.45× elites) are a first pass and want a real phone: the
   question is whether the bar reads clearly at 4 px and whether a boss
   phase-3 bite (20 buildup) bursts too fast.

1. **Play-test on a real phone.** All checks ran headless on this machine:
   the stat sheet's touch feel, the 54 px +/- buttons at real DPI, the four-tab
   skill panel on a 390 px screen with 24 rows, the 50 px buy buttons, the
   lock-on circle over a moving boss, and the frame rate are unverified on
   hardware.
   The title screen is the same story: its buttons are 38–50 px tall in the
   960×540 layout, and whether that is a comfortable thumb target on a 6-inch
   phone — and whether the two-column settings grid reads clearly in Arabic at
   that size — can only be judged on the device.
2. **Tuning review.** The numbers (`scripts/stats.gd`, `scripts/skill_tree.gd`)
   are a first pass: 120 souls for the first stat point, 2 843 for the
   twentieth, soft cap at 20, hard cap at 40; skill nodes 300–1 200 souls.
   Worth a balance pass once the soul income per area is measured on a phone.
3. **The new boss is untested against a real player.** `probe_boss` proves the
   pool (950 hp), the bar and the model load; how the wyrm reads at phone size,
   whether its bite reaches a rolling player and whether 4.6 m is too tall for
   the arena's ceiling are for a play-test.
4. **APK build + `v1.29-android` release.** Not built here: the export needs
   the Android toolchain run and a release upload, which this run leaves to you.

Shipped: `main` is at the lock-on circle commit, and `v1.28-android` is
published with `build/avalon-2-v1.28.apk` (41,646,104 bytes, signed). The
skeleton/wyrm/dungeon work is committed on `chore/chest-loot-glitches` on this
machine and is **not** in that APK.

## 2026-12-05 — رفع غير مكتمل
- الكوميت `ce5e682` على `feat/fog-gate` (شرب الإستوس) **لم يُرفع**: `git push` تطلّب موافقة يدوية انتهت مهلة طلبها بلا رد. الرفع التالي إلى `feat/fog-gate` يضمّه إلى PR #1.
4. **Push of the kindling commit.** `54900a6` on `feat/fog-gate` is committed
   locally and did not reach GitHub: the `git push` approval prompt expired
   without an answer. Nothing else is blocked by it; on your return say "push"
   and it goes up to PR #1.
5. **Kindle balance.** The burn prices (300 / 700 / 1400 souls for +1 Estus
   each) and the 4.5 m reach of the prompt are first-pass numbers in
   `scripts/game.gd` (`KINDLE_COSTS`, `near_bonfire`). Worth a pass once the
   soul income per area is known on a phone.

## 2026-12-07 — رُفع كل شيء مؤجّل
- الكوميتات التي كانت معلّقة (`ce5e682`، `c2fb084`، `54900a6`، `dfd02a8`) وصلت
  إلى `feat/fog-gate` مع دفعة هذا اليوم؛ PR #1 يضمّها الآن، و`main` لم يُمسّ.
- `build/avalon-2-v1.32.apk` مبني وموقّع محليًا (versionCode 32)، ولم يُنشر
  إصدار GitHub له لأن الرُّوتين ممنوع من النشر.
- الصدّ المتقن أُضيف: نافذة 0.26 ثانية، والطعن المضاد 2.4×. التوازن (نافذة
  الصدّ، قفل الإخفاق، مكافأة الطعن) لم يُجرَّب على هاتف حقيقي.

## Round 37 — burning blade

5. **`v1.33-android` release.** `build/avalon-2-v1.33.apk` is built and signed
   on this machine, but publishing a GitHub release needs a manual approval
   this routine could not ask for. The code is pushed to `feat/fog-gate` (PR #1).
6. **Resin numbers on hardware.** 30 s of coat, 1.45× sword damage and the
   4.5 m ember light are first-pass souls numbers; the tail flicker and the
   RES button's 62 px target need a real phone to judge.

## Round 38 — titanite blade

7. **`v1.34-android` release.** `build/avalon-2-v1.34.apk` is built and signed
   here (versionCode 34); publishing a GitHub release needs a manual approval
   this routine cannot ask for. Code goes to `feat/fog-gate` (PR #1).
8. **Forge numbers on hardware.** Shard drop rates (45% / 80%) and the
   level costs (1, 2, 2, 3, 4) are first-pass souls numbers; so is the +8%
   per level. The FRG target size and the second prompt line need a real
   phone at 390 px to judge.

## Round 41 — sorcery in the maze

9. **`v1.37-android` release.** `build/avalon-2-v1.37.apk` is built and signed
   here (versionCode 37); publishing a GitHub release needs a manual approval
   this routine cannot ask for. Code goes to `feat/fog-gate` (PR #1).
10. **Caster numbers on hardware.** The 0.85 s channel, 13.5 m/s bolt, 23
    damage and 3.2 s cooldown are first-pass souls numbers read headless. On a
    phone the question is whether the violet orb is a readable tell at 390 px
    and whether the bolt is dodgeable at touch latency; both need a real
    device.

## Round 42 — the illusory wall

11. **APK `v1.38-android`.** `export_presets.cfg` is at versionCode 38 / 1.38,
    but the export and the GitHub release both need approval this run could not
    take, so nothing was built or uploaded. Next attended run: export, then
    publish `avalon-2-v1.38.apk`.
12. **The seam and the alcove want a phone.** Headless checks prove the wall,
    the doorway, the cache and the save; they cannot show whether the violet
    seam reads at arm's length on a phone screen, whether the whisper toast
    fires before the player would give up, or whether three blows feels right.
    Wants one real playthrough of the maze's east wall.
13. **The Estus shard is a first pass.** One shard (+1 cap) in the whole run;
    the number and whether a second shard should exist deeper in the maze are a
    balance call left for the next attended pass.

## Round 43 — the mimic chest

14. **APK `v1.39-android`.** `export_presets.cfg` is at versionCode 39 / 1.39;
    the export and the GitHub release still need approval this run cannot take,
    so nothing was built or uploaded.
15. **The mimic wants a phone.** Headless checks prove wake, bite, parry,
    backstab, payout and the save; they cannot tell whether the lid's breathing
    is a fair tell on a small screen, whether 0.48 s of windup is enough to
    react to, or whether a chest sitting on a dune at (66, 20) is tempting or
    obvious. Wants one real approach from the second bonfire.
16. **Mimic numbers are a first pass.** 170 HP, 27 damage, 480 souls and 3
    shards; whether it should respawn on rest (souls mimics do) or stay dead
    forever (as now) is a design call for the next attended pass.
17. **Weapon arts want a phone pass.** 30 focus, 1.2 s shared cooldown, 3.1 m
    sweep, ±10° fan and a 0.85 s ring of fire are headless-tested numbers; the
    ART button position (top-left of the right cluster) and whether the dimmed
    state reads clearly, and whether the sword spin feels good on touch, need
    one real playtest.
18. **v1.41 APK export and release** need the manual approval that is skipped
    while unattended; the code is on the PR branch but no APK was built.
