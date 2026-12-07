---
name: slide-visual-and-font-qa
description: Audit a compiled scientific slide deck for projection readability, layout defects, missing glyphs, font substitution, and overlay regressions. Use for changed-slide review or final PDF acceptance.
---

# Slide Visual and Font QA

## Build and geometry

Audit the actual delivery PDF. For the reference Beamer deck, run XeLaTeX twice with `-halt-on-error` and inspect the log for errors, missing characters, unresolved references, and overfull boxes. Inspect any underfull warnings in the rendered output before deciding whether they require a fix. Use `pdfinfo` to confirm the intended canvas and page count. Reconcile PDF pages with logical slide IDs and overlay steps.

## Font audit

Use `pdffonts` on the full delivery PDF, including imported figure PDFs. Compare font names after removing PDF subset prefixes and check that expected fonts are embedded. If a family is unexpected, locate the affected pages with `pdffonts -f N -l N` and inspect the source or imported figure on those pages.

For C1/F6, use the local Nunito faces for prose and headings, JetBrains Mono for monospaced values, and Fira Math for TeX equations. STIX Two Math supplies `\mathcal` and `\mathscr` in TeX. Check for unexpected families, including DejaVu and LastResort. Inspect Cyrillic, Greek, mathematical subscripts and exponents, minus signs, multiplication signs, and units on rendered pages. Font inventory and glyph inspection are both required because outlined or rasterized labels may be absent from `pdffonts`.

## Visual audit

Render the delivery PDF with `pdftoppm -r 180 -png deck.pdf qa/slide`. During iteration inspect changed pages and adjacent overlay steps. For final acceptance inspect every PDF page, including intermediate reveals. Use a contact sheet to spot deck-wide shifts and open each page at full render size to inspect titles, tick labels, legends, colorbars, and small notes.

Check alignment, clipping, overlaps, figure proportions, and readable contrast. Follow each overlay sequence in order to catch moving anchors, disappearing labels, or a legend appearing after the curves it explains. If a figure is required to remain vector, use `pdfimages -list` on its page range as a cross-check and investigate any unexpected image objects.

Record the slide ID, PDF page, defect, and verification result for each fix. Rebuild and recheck affected pages before signing off. Record the audited PDF's page count and SHA-256 when handing off a release.
