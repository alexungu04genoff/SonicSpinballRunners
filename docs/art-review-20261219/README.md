# Spinball Runners art review, 19 December 2026

Open `index.html` in a browser. The report, game frames and model previews work offline. The optional links in Evidence open the third-party source pages. For a single portable copy, run `python pack.py path/to/review.html` with a new destination file.

The snapshot combines 30 numbered boards from the 3482c044 rotation, nine editor layouts and 30 earlier rotation layouts captured from the working tree based on 3acda2bc. All 16 current themes were measured on each layout. The common frame uses First Try Smooth Decor. The 131 saved atmosphere looks include disabled settings. See Evidence for method, limits and references.

- **Zones** has the matched camera, variants, construction groups and art direction for each theme.
- **Acts** distinguishes the photographed theme from the theme selected for measurements.
- **Décor**, **Mechanics**, **Cast** and **Textures** contain individual assets and their measurements.
- **Trials** shows isolated Prototype captures with Rooftop Run grass layers or Emerald Coast ground brightness changed. No game defaults are changed by the report.
- **Proposals** stores decisions locally. Use Save decisions to carry them between browsers or editions. The CSV and JSON exports are generated in the browser.

The site uses no build system or server. `guide.js` holds editorial notes and source links. `measurements.js` holds the measured snapshot and capture information. `media.js` maps image IDs to local files. The media folder contains only project captures and review previews. Keep `.gdignore` in place to skip Godot import.
