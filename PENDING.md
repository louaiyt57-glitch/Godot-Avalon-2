# PENDING — needs a human decision

Things this run skipped because they need approval (or a machine I do not have).
Nothing here has been done.

1. **Publish the release.** Build and sign `build/avalon-2-v1.26.apk`, then upload
   it to a GitHub release tagged `v1.26-android`. Needs an explicit "publish" —
   the export takes ~10 minutes and signing needs `avalon-debug.keystore`.
   Command once approved:
   `JAVA_HOME=/vercel/jdk-17.0.21.1+2 ANDROID_HOME=/vercel/android-sdk /tmp/Godot_v4.3-stable_linux.x86_64 --headless --path . --export-release "Android"`
   then `apksigner` + `gh release create v1.26-android`.
2. **Merge into `main` on GitHub.** The work is committed on a local branch
   (`chore/chest-loot-glitches`). Nothing was pushed to `main`.
3. **Play-test on a real phone.** All checks below ran headless on this machine;
   frame rate, touch feel, the pistol's size in the hand, the recoil timing
   (0.34 s clip, bolt released at 0.09 s) and the bolt's brightness on a phone
   screen are unverified on hardware.
