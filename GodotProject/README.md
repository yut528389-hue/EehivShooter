# SHACAL: Open City

A landscape Android 3D free-roam driving game prototype made with Godot 4.4.1.

## Current gameplay
- Free driving through a connected city grid with intersections and wide roads.
- Procedurally generated buildings, shopfronts, parks, trees and street lights.
- Moving city traffic.
- Four selectable sports-car paint styles.
- Multi-touch steering, acceleration and braking (simultaneous fingers supported).
- Configurable joystick / left-side button steering, steering sensitivity and soundtrack volume; settings are saved between launches.
- Three named rival drivers: Eehiv, Numpadov and Rightcode.
- Third-person chase camera and first-person camera.
- Landscape mobile orientation.

## Android build
The GitHub Actions workflow `.github/workflows/godot-android.yml` exports a debug APK when changes are pushed to `GodotProject/**`.

Open the workflow in the repository's Actions tab, select the latest successful run, and download the `SHACAL-Godot-APK` artifact.

## Music
Place the supplied MP3 at `GodotProject/audio/menu_theme.mp3`. The game loops this file continuously when it is present. The MP3 is not stored in this repository yet. The game expects the supplied track at this path and loops it continuously once present.

## Project notes
The city grid has been expanded to a 7-road-by-7-road layout. The city is generated from primitive 3D meshes at runtime. The current build is a playable foundation, not a finished 500 MB asset-heavy release. Higher-detail external vehicle models, road textures, collision/traffic AI, missions, garages and optimized world streaming are planned follow-up work.
