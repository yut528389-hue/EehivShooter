# SHACAL: Street Racing

An original Android 3D street-racing game prototype built with Godot 4.4.1.

## Android build

The recommended APK is produced by the **Build Godot 4 Android APK** workflow.

1. Open the repository's **Actions** tab.
2. Open the latest successful **Build Godot 4 Android APK** run.
3. Download the **SHACAL-Godot-APK** artifact (GitHub downloads it as a ZIP).
4. Extract the ZIP and install the APK inside it on Android.

Do not install the ZIP itself. The older **Build Android APK** workflow is a separate legacy OpenGL build.

## Features

- Landscape mobile display with sensor-based landscape rotation.
- Three locations: Neon City, Coast Highway, Desert Run.
- Procedurally built 3D city, road, street lights, trees and cars.
- Touch controls for steering, acceleration and braking.
- First-person / chase camera toggle.
- Rival cars named rightcod, eehiv and numpadov.

## Add the supplied soundtrack

Upload the MP3 soundtrack into this exact repository path:

`GodotProject/audio/menu_theme.mp3`

The game is already configured to start this track at launch and loop it continuously through the menu and races. Until that file is uploaded, the game will launch without background music.

## Project notes

The Android game source is in `GodotProject/main.gd`. The project is optimized to keep the procedural city lighter on mobile devices. The APK size should grow from real assets (textures, meshes, audio), not artificial padding.
