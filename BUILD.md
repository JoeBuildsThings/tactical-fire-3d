# Getting the APK onto your phone

GitHub Actions builds a debug APK on every push to `godot_slice`, on every pull request into
`main`, and when you run the workflow by hand.

## Download

1. Open the repository on GitHub and go to the **Actions** tab.
2. Pick **android_build** and open the newest run with a green tick.
3. Scroll to **Artifacts** at the bottom and download **emberzone_slice_apk**.
4. GitHub gives you a zip. Unzip it to get `emberzone_slice.apk`.

On a phone, the GitHub mobile site works for this too. Sign in first, because artifacts
are only downloadable when signed in. Artifacts expire after 90 days.

## Install

1. Copy the APK to the phone, or download it there directly.
2. Open it from the Files app.
3. Android asks to allow installs from that app. Allow it once.
4. Tap **Install**.

It is a debug build signed with a throwaway key made fresh in CI, so Play Protect may warn
that the app is unknown. That is expected for a test build. Installing a newer build over an
older one fails because each build has a different key. Uninstall the old one first.

## Run the workflow by hand

Actions tab, **android_build**, **Run workflow**, branch `godot_slice`.

## What CI does

1. Downloads Godot 4.7.2 and the export templates and checks their SHA512 sums.
2. Installs JDK 17 and the Android SDK packages Godot needs.
3. Makes a debug keystore with keytool. The password is random and masked in the log.
4. Imports the project and runs `tests/run_tests.gd`. Any failing test stops the build.
5. Exports an arm64 debug APK, checks its signature, and uploads it as the artifact.
