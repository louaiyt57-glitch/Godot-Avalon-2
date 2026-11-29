# PENDING — needs a human decision

Things this run skipped because they need approval (or a machine I do not have).
Nothing here has been done.

1. **Play-test on a real phone.** All checks ran headless on this machine:
   the stat sheet's touch feel, the 54 px +/- buttons at real DPI, the four-tab
   skill panel on a 390 px screen with 24 rows, the 50 px buy buttons, the
   lock-on circle over a moving boss, and the frame rate are unverified on
   hardware.
2. **Tuning review.** The numbers (`scripts/stats.gd`, `scripts/skill_tree.gd`)
   are a first pass: 120 souls for the first stat point, 2 843 for the
   twentieth, soft cap at 20, hard cap at 40; skill nodes 300–1 200 souls.
   Worth a balance pass once the soul income per area is measured on a phone.

Shipped: `main` is at the lock-on circle commit, and `v1.28-android` is
published with `build/avalon-2-v1.28.apk` (41,646,104 bytes, signed).
