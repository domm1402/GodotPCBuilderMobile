# PC Builder Studio

A mobile-first 3D PC building simulator made with **Godot 4**.

## Open and edit
1. Install Godot 4.3 or newer.
2. Clone or download this repository.
3. Open the folder containing `project.godot` in Godot Project Manager.
4. Run `Main.tscn`.

## Current prototype
- Procedural 3D PC case, glass side panel, motherboard, GPU, RAM, cooler, SSD, PSU and RGB fans.
- Drag to rotate the rig; mouse wheel zooms in/out in desktop testing.
- Select real-world component model names and indicative USD prices.
- Live build total and component list.
- Install animation and power/RGB toggle.
- Reset build.

## Important notes
The catalogue currently contains sample product names and indicative USD prices, not a live retailer feed. Prices and availability change. Compatibility validation, detailed manufacturer-specific 3D meshes, additional case layouts and live retailer pricing are planned next. The current meshes are procedural stand-ins rather than licensed manufacturer CAD assets.

## Android APK
The GitHub Actions workflow in `.github/workflows/android.yml` exports a debug APK and uploads it as a workflow artifact when the project is pushed. Open the repository's **Actions** tab, select the latest **Build Android APK** run, and download the `PC-Builder-Android` artifact after it completes.

For a local Android export, install Godot export templates and configure the Android SDK/JDK in Editor Settings, then add an Android export preset in Project > Export.

## Project structure
- `project.godot` – project configuration
- `Main.tscn` – main scene
- `scripts/builder.gd` – procedural 3D scene, catalogue, UI and interactions
- `.github/workflows/android.yml` – Android build automation
