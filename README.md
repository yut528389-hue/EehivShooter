# SHACAL: Street Racing

An original Android 3D street-racing prototype built with Java and OpenGL ES 2.0. No Unity required.

## Current prototype
- Landscape Android game with a first-person cockpit camera.
- Main menu with three selectable tracks: Neon City, Coast Highway, Desert Run.
- Three selectable original low-poly car styles.
- Random rival lineup using the names rightcod, eehiv, and numpadov.
- Touch steering, accelerator, brake, and drift controls.
- Procedurally generated phonk-inspired instrumental loop and randomized Russian TTS callouts: “Еехив, еехив, еехив” and “Шакал, шакал, шакал”.
- Three-lap race prototype with speed and position HUD.

## Build APK
The project is a standard Android Gradle project. Every push to `main` starts GitHub Actions.

1. Open the **Actions** tab in this repository.
2. Select the latest **Build Android APK** run.
3. Wait until it finishes successfully.
4. Open the run and download the **SHACAL-Racing-APK** artifact.
5. Extract the ZIP and install `app-debug.apk` on your Android device.

## Project location
The Android source is in `app/src/main/java/com/eehiv/shooter/MainActivity.java`.

This is an early playable prototype. Car bodies and environments are procedural low-poly models, not imported photorealistic assets. Further work can add detailed vehicle meshes, improved road geometry, collisions, and more advanced audio.
