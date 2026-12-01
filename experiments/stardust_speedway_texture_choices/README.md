# Stardust Speedway material choices

Phase 1 explores a standalone Sonic CD Zone. The three numbered sheets contain 24 original albedo sketches across 12 roles. The Zone has no material set in the theme registry, so every current-material entry is N/A.

The wall cap in role 4 can occupy the upper band of the wall texture. Role 6 runs along the horizontal edge of the raised floor. Both lamp options in role 10 have continuously emissive glass. The full-post and close-up views use the same rendered fixture and lens swatch.

## References

- The supplied Generations lamp close-up guided the flared glass, brass sockets and clustered heads in 10A. The stage model's material inventory identifies separate glass, pipes and road surfaces. [Generations stage model](https://models.spriters-resource.com/pc_computer/sonicgenerations/asset/294045/)
- The original CD sheets show brass rail sleeves, squared pipe returns and dark ribbed inserts. [Sonic CD stage sheets](https://www.sonicgalaxy.net/sprites-gen-cd/)
- The Mania Act 2 map shows banks of pipes and flared bells built into the elevated track. [Stardust Speedway Act 2 map](https://info.sonicscanf.org/images/a/a2/Mania-6-2.png)

The CD sheets and Mania map were downloaded for local study under `test-results/stardust-speedway-references/`. The sketches use their own procedural shapes and colors.

## Authoring

`patterns.gdshader` defines the color studies. `bake.gd` renders them to `swatches/` with Godot's graphical Compatibility renderer. `post_study.gd` renders the two lamp mockups. `compose.py` arranges the swatches and their vote IDs on the sheets. The experiment is isolated from Godot's production asset import.
