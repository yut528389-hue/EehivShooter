# Eehiv Shooter 6.0 — Unity rebuild

The previous Android-native APK project is preserved in `app/`. The new Unity project is in `UnityProject/`.

## Open the Unity project
1. Install **Unity Hub** and Unity **2022.3.62f1** with the Android Build Support module (Android SDK & NDK + OpenJDK).
2. In Unity Hub choose **Add > Add project from disk** and select the `UnityProject` folder after cloning/downloading this repository.
3. Wait for scripts to compile. The Editor helper creates `Assets/Scenes/Main.unity` automatically on first open.
4. Press Play to test the first playable prototype.

## Current prototype
- Landscape orientation and mobile HUD.
- First-person camera, touch look, virtual movement area, jump, fire and reload.
- A simple rifle view model and hitscan shooting.
- Eehiv bot that approaches and attacks the player.
- Three arena color palettes are planned; the first runtime scene currently starts with the training arena.

## Android APK
The existing GitHub Actions workflow builds the legacy native Android app. Unity APK builds require a Unity Editor installation and an authorized Unity license in the build environment. We have not replaced the working APK workflow or claimed a Unity APK has been built yet.

This is an original starter project inspired by the broad genre conventions of mobile tactical FPS games. It does not include Standoff 2 copyrighted models, maps, sounds, or source assets.
