# SHACAL: Street Racing — Godot 4

This is the new Godot 4 mobile prototype. The original Android/Java project remains in `app/` and its build workflow remains available.

## Build on GitHub

Pushes that change `GodotProject/` trigger **Build Godot 4 Android APK**. The workflow downloads Godot 4.4.1, Android SDK packages and official Android export templates, then exports a debug APK.

Download the `SHACAL-Godot-APK` artifact from the successful workflow run.

## Current prototype

- Landscape mobile project using Godot 4 and GL Compatibility renderer.
- Main menu with three selectable environments.
- Procedural 3D road, city blocks, barriers, player car and three rival cars.
- Touch controls for steering, accelerator and brake.
- Third-person camera with camera toggle.

This is the first migration build, not a finished high-detail racing game. Imported vehicle models, textures, sound, improved physics and more complete mobile controls are planned next.
