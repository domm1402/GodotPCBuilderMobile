# PC Builder Studio

A mobile-first 3D PC building simulator made with **Godot 4.3**.

## Open and edit
1. Install Godot 4.3 or newer.
2. Clone or download this repository.
3. Open the folder containing `project.godot` in Godot Project Manager.
4. Run `Main.tscn`.

## Current features
- Procedural 3D PC assembly with glass side panel, motherboard, GPU, RAM, cooling, storage, PSU and RGB fans.
- Touch drag to rotate and two-finger pinch to zoom; mouse drag and wheel on desktop.
- Named real-world component catalogue.
- Component installation animations, power-on RGB lighting and reset.
- Live compatibility warnings for CPU socket, motherboard platform, RAM type, GPU clearance, case form factor and graphics-card recommended PSU capacity.
- Currency selector for USD, GBP, EUR, CAD, AUD, NZD, JPY, CHF, INR and PLN. GBP is the default for the UK price market.
- Reference FX rates from Frankfurter, refreshed every 30 minutes while the app is open.
- **Fetch Live UK Retailer Prices** searches VantaSpec's UK hardware catalogue. Only offers marked current by the feed are treated as live. The cheapest offer is shown with the retailer name; the build total is marked as mixed live/estimated until every selected item has a current offer.
- GBP retailer offers are converted into the selected display currency using the FX reference feed.

## Important accuracy notes
- The starter catalogue's USD amounts are estimates, not retailer quotes. Any part without a current matching retailer offer is visibly marked `EST.`; the total says `LIVE + EST.` until every selected part has a current offer.
- VantaSpec's feed covers UK retailers, so the retailer market is UK even if the display currency is changed. Retailer stock and prices can change after the app fetches them.
- Frankfurter provides reference exchange rates, not the exact rate or fees a bank/card provider would apply.
- Compatibility checks cover the rules and specifications encoded in `scripts/compatibility.gd`; they are not a guarantee of every BIOS, revision, clearance, connector, or manufacturer-specific caveat. Check manufacturer specifications before purchasing.
- The included 3D assembly is procedural and model-specific visual variants are approximate. No manufacturer CAD files are bundled. The project can load licensed, manufacturer-specific GLB models from `assets/models/<category>/<normalized-product-name>.glb`; see `assets/models/README.md`. Only add models you have permission to use and redistribute.

## Android APK
GitHub Actions exports a debug APK and uploads it as the `PC-Builder-Android` artifact. Open the repository's **Actions** tab, select the latest successful **Build Android APK** run, and download the artifact.

The workflow uses the Android export templates, Java SDK and debug keystore already installed in the CI image. For a local export, install Godot export templates and configure the Android SDK/JDK in Editor Settings.

## Project structure
- `project.godot` – project configuration
- `Main.tscn` – main scene
- `scripts/builder.gd` – 3D scene, UI, catalogue, FX and integration
- `scripts/compatibility.gd` – component compatibility rules
- `scripts/retailer_prices.gd` – UK retailer price feed client
- `assets/models/README.md` – optional licensed GLB model pipeline
- `.github/workflows/android.yml` – Android build automation
