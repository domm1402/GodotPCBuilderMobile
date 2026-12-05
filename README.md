# PC Builder Studio

A mobile-first 3D PC building simulator made with **Godot 4**.

## Open and edit
1. Install Godot 4.3 or newer.
2. Clone or download this repository.
3. Open the folder containing `project.godot` in Godot Project Manager.
4. Run `Main.tscn`.

## Current build
- Procedural 3D PC case with a transparent side panel, motherboard, GPU, RAM, cooler, SSD, PSU and RGB fans.
- Drag to rotate; two-finger pinch to zoom on mobile; mouse drag and wheel on desktop.
- Choose from named real-world PC component models.
- Per-component prices and a live build total.
- Currency selector for USD, GBP, EUR, CAD, AUD, NZD, JPY, CHF, INR and PLN.
- Fetches current available reference FX rates from Frankfurter's multi-source API and converts every component price and the total from the catalogue's USD base.
- Displays the rate publication date and falls back to USD if the network is unavailable.
- Component install animation, RGB/power toggle and reset.

## Pricing and exchange-rate accuracy
The component catalogue is still a starter catalogue with indicative USD prices, not live retailer quotes. Currency conversion uses Frankfurter's latest reference-rate feed (multiple central-bank and official sources), not a bank's executable buy/sell quote. Rates can move and may not match card, bank or retailer conversion fees. Product prices, stock and retailer availability are not currently fetched live. The 3D parts are procedural visual representations, not manufacturer CAD models; full model-specific geometry and compatibility checking are not yet implemented.

## Android APK
The GitHub Actions workflow in `.github/workflows/android.yml` exports a debug APK and uploads it as a workflow artifact when the project is pushed. Open the repository's **Actions** tab, select the latest **Build Android APK** run, and download the `PC-Builder-Android` artifact after it completes.

For a local Android export, install Godot export templates and configure the Android SDK/JDK in Editor Settings.

## Project structure
- `project.godot` – project configuration
- `Main.tscn` – main scene
- `scripts/builder.gd` – procedural 3D scene, catalogue, UI, FX conversion and interactions
- `.github/workflows/android.yml` – Android build automation
