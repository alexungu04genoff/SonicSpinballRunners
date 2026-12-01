# Crisis City

Open **Play Crisis City.cmd** in the Crisis City worktree to play the Atmosphere Review Act. The shortcut uses the project's Play Act launcher and the secondary display verified on Alex's workstation. The Act Geometry Editor and Atmosphere Lab can also select Crisis City. Prototype and Endless keep their existing default theme pools.

## Materials

The running surface is cool asphalt with repair patches, fractured edges and interrupted lane paint. Raised terrain uses jointed roof slabs. Concrete abutments and chipped caps follow the wall contour. Corrugated steel follows upper borders and ramp guards. The viaduct deck uses the ramp's normalized width and route distance. Road paint changes albedo and roughness only. Structural height drives the normal maps. The material shader uses its ordinary non-parallax path.

`bake_materials.py` draws the original tiles, packed roughness, metallic and reflected-fire masks, facade window masks, expressway sign and sky cover. It requires Pillow, NumPy and the Windows Segoe UI fonts. All installed art lives under `assets/textures/crisis_city/`. The retail artwork served as reference material.

## Skyline and atmosphere

The authored slot library contains 3 small, 4 medium, 3 big and 3 landmark entries. Aquarium Park uses the same counts. Upright and span landmarks retain the existing deterministic assignment. The rotunda is the third fixed choice. The catalog renders the actual slot models and measures them at scale 1 in authored cells.

The Act sidecar owns the close shoulder ruins. Each cluster fits against the actual course outline. The shared Zone bake contains the street level, ruptured viaducts, firelit office bays, setback towers, outer skyline and a static fire funnel. Opaque meshes share materials and instance batches. Low amber sunlight rakes the roadway, while a cool ambient fill preserves charcoal asphalt, dusty concrete and exposed steel. The strongest red stays in the sky, distant haze and burning windows. Local reflected fire picks out damaged shoulders, roof seams and exposed concrete. Fire glows inside the wrecked taxi and damaged storefront. The canonical atmosphere uses the existing ash, ember, heat, sky and fog controls. The Lab exposes separate tints for architecture, exposed metal, glass and signs, fire, and smoke.

## Review

The Act baker accepts `--theme=crisis_city` with the original `data/acts/Experiments/atmosphere_review.tres` and `data/acts/Authored/First Try Smooth Decor.tres`. After baking, run `review.gd` as a Godot main-loop script on the secondary screen. It opens the real Prototype session using the disk Act and Zone recipes, selects production Retro, and freezes the simulation for each frame. The lower, middle, upper and ordinary views use the game's follow cameras. The material view uses the overview zoom and the city view uses a separate inspection angle to show the skyline.

`catalog.gd` renders all 13 model portraits. `catalog_sheet.py` lays them out with slot names and dimensions. For a lighting comparison, run the same review with each of the user arguments `--lighting-reference=previous` and `--lighting-reference=red`. These use Act-test previews of the historical lighting on the same baked assets. Run `lighting_sheet.py` after the default and reference captures to assemble the matched panels. The brightness study uses the additional preview labels `balance-original` and `midpoint-darker`. The playable default preserves the 60/40 lighting hues and lowers both the sun and fill by 6%. Captures and the per-frame bake receipts are under `test-results/crisis-city/review/`.

## References

The local Xbox 360 archive supplied the visual vocabulary for lane paint, concrete spalls, freeway signs, guardrail profiles and broken curtain walls. Frames from the original Xbox 360 stage recording supplied the street, high-rise, airborne debris and fire-tornado compositions. The Generations archive was supplementary. [Original stage archive](https://models.spriters-resource.com/xbox_360/sonicthehedgehog2006/asset/298246/) · [Xbox 360 gameplay recording](https://www.youtube.com/watch?v=uadr6Z-VbfM) · [Generations texture collection](https://textures.spriters-resource.com/pc_computer/sonicgenerations/asset/370473/)

## Alternate atmospheres

The six named appearances are saved in the Crisis City atmosphere catalog. The approved Default alone participates in random selection. The proposed weights are 40 for Default, 14 each for Westopolis and Sunset Heights, 12 for After the Sirens, 9 for Ashfall Morning, 6 for Null Space and 5 for Chaotic Inferno. Each saved appearance can be selected in the Atmosphere Lab or passed to Play Crisis City as `-Atmosphere crisis_city:after_the_sirens`.

The material controls affect the asphalt, upper roads, existing road-paint roughness mask, concrete, facades, metal, wreckage, skyline and fire independently. Fire intensity scales the original emissions of the office windows, street fires, funnel and reflected fire on the roadway. Default retains every authored source value.

Run `atmosphere_review.gd` on the secondary display for the matched gameplay, architecture and skyline views. The review uses the saved variants, the baked Atmosphere Review Act, fixed camera transforms and the production Retro compositor. Its motion samples run the existing weather layers with the camera held. `atmosphere_sheets.py` verifies the capture receipts, lays out the three comparison sheets and exports each motion loop. The review package and the local reference frames are under `test-results/crisis-city/atmosphere-expansion/`.
