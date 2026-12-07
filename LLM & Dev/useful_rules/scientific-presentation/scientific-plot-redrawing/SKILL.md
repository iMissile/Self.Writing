---
name: scientific-plot-redrawing
description: Redraw scientific plots for slides from native data or documented formulas. Use to replace screenshots, rebuild spectra and maps, or match a deck's plot geometry and typography.
---

# Scientific Plot Redrawing

1. Identify the authoritative dataset, result keys, and exact observable for each panel. Record the units, coordinate convention, series order, normalization, and any masks or transforms. If only a screenshot is available, ask for the source before claiming an exact redraw. Label any authorized digitization as approximate.
2. Reproduce the scientific transformation in a generator. Preserve the distinction between amplitude, intensity, and normalized ratios. Document log floors, clipping, smoothing, and interpolation where used. Verify the values cited on the slide against the source, including relevant peaks, ratios, RMS values, or annotated points. Use a tolerance supported by the source or its reported precision.
3. Use shared limits and normalization for panels intended for direct comparison. When quantities or regimes require separate scales, give each group a clearly labeled scale and state the relationship in physical units. Generate colorbar ticks from the same normalization as the map. Use cyclic colors for phase and reinforce series colors with line styles, markers, or labels.
4. Build the figure at its actual insertion size. Convert millimeters to inches for Matplotlib and keep the exported PDF bounding box fixed when exact size matters. Check the exported page box after saving. For the C1/F6 reference, start with 8 pt ticks and 9 pt axis labels and check the placed figure at projection size. If TeX adds labels, derive their positions from the same plot limits and transforms.
5. Export curves, diagram strokes, legends, and text as vector PDF. Use transparent raster layers where appropriate for dense fields or rendered geometry, with labels and guides kept in vector form where practical. Render the composed slide to check typography, annotation clearance, and alignment.

## Reference cases

- S11 rebuilds the spectra from the native `hann:Difference` complex coefficients. The generator derives the component magnitudes and total norm and applies an explicit floor before taking `log10`. The pairwise views use 0–20 carrier harmonics and the overview uses 0–10.
- S16 places two log-log plots at their designed size and keeps curve labels in a dedicated margin. Current and detector field retain their own units and vertical ranges.
- S17 keeps a common linear scale within each near-field or far-field group and gives each group its own labeled colorbar. S26 uses a single scale for the four maps so the effect of removing links can be compared visually.

Deliver the generator, its source-data references, the slide-ready figure, and the results of the numerical checks.
