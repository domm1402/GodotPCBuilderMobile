# Component model assets

The runtime loads optional manufacturer-specific GLB scenes from this folder and uses its procedural model when a matching asset is not present.

Place licensed GLB files at these paths:

- `assets/models/cpu/<normalized-product-name>.glb`
- `assets/models/gpu/<normalized-product-name>.glb`
- `assets/models/cooling/<normalized-product-name>.glb`
- `assets/models/motherboard/<normalized-product-name>.glb`
- `assets/models/ram/<normalized-product-name>.glb`
- `assets/models/storage/<normalized-product-name>.glb`
- `assets/models/psu/<normalized-product-name>.glb`
- `assets/models/case/<normalized-product-name>.glb`
- `assets/models/fans/<normalized-product-name>.glb`

The normalized name is the catalogue product name in lowercase, with spaces and hyphens changed to underscores and punctuation removed (including periods, exclamation marks, commas and colons). For example:

`AMD Ryzen 7 7800X3D` becomes `amd_ryzen_7_7800x3d.glb`.

Each GLB should be a Godot-importable scene with its origin near the component's mounting point and sensible real-world proportions. The builder does not bundle manufacturer CAD files: only use assets you have permission to redistribute. A fallback procedural model is shown until a matching GLB is supplied.
