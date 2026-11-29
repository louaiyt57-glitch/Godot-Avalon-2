# PENDING — needs a human decision

Things this run skipped because they need approval (or a machine I do not have).
Nothing here has been done.

1. **Publish the release.** `build/avalon-2-v1.27.apk` is built and signed on
   this machine; uploading it to a GitHub release tagged `v1.27-android` needs an
   explicit "publish". `gh release create v1.27-android build/avalon-2-v1.27.apk`.
2. **Merge into `main` on GitHub.** The work is committed on a local branch
   (`chore/chest-loot-glitches`). Nothing was pushed to `main`.
3. **Play-test on a real phone.** All checks ran headless on this machine. The
   stat sheet's touch feel, the 54 px +/- buttons at real DPI, how the cost curve
   reads against the game's actual soul income, and the frame rate are
   unverified on hardware.
4. **Tuning review.** The numbers (`scripts/stats.gd`) are a first pass: 120
   souls for the first point, 2 843 for the twentieth, soft cap at 20, hard cap
   at 40. Worth a balance pass once the soul income per area is measured on a
   phone.
5. **Build and publish v1.28.** The skill tree is committed but no APK was
   built for it (the request did not ask for one). When it is: bump
   `export_presets.cfg` to 1.28 / code 28, build, then
   `gh release create v1.28-android build/avalon-2-v1.28.apk`.
6. **Play-test the skill tree on a phone.** All checks ran headless: the
   four-tab panel on a 390 px wide screen, the 50 px buy buttons at real DPI,
   and whether 24 rows scroll comfortably are unverified on hardware.
