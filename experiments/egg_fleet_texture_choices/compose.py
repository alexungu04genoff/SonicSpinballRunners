"""Compose Phase 1 vote sheets from the Godot albedos; never alter source pixels.

Run with Python and Pillow. The material sketches are authored in patterns.gdshader.
Roles that share a physical family reference the same PNG, without duplicate assets.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json

ROOT = Path(__file__).resolve().parent
FONT = Path("C:/Windows/Fonts/segoeui.ttf")
BOLD = Path("C:/Windows/Fonts/segoeuib.ttf")

# id, role, source, A label, B label, treatment, physical reason, reuse note
ITEMS = [
 (1, "Primary playable deck", 1, "Staggered armor plates", "Interlocking deck modules", "Beveled",
  "Shallow plate joints define construction while broad faces stay calm.", "Shared deck family; travel runs vertically on this sheet."),
 (2, "Primary deck border", 2, "Red beam + sparse yellow tabs", "Orange socketed coupling", "Beveled",
  "Solid rail edges need restrained relief; safety paint remains flat.", "Length runs horizontally; warning accents remain sparse."),
 (3, "Hull walls", 3, "Broad cobalt armor panels", "Ribbed hull + dark gills", "Hybrid",
  "Panel bevels and faceted ribs suggest the mass of a substantial hull.", "Large vertical faces; stronger contrast is kept away from the playable floor."),
 (4, "Hull ledges / transition caps", 3, "Wrap the 3A armor family", "Wrap the 3B rib family", "Subtle",
  "Restrained hull joints can continue across sloped, beveled and curved caps.", "Reuse item 3 artwork; no separate cap texture. This is a flat material sample."),
 (5, "Upper deck surfaces", 1, "Reuse 1A broad plate decking", "Reuse 1B interlocking decking", "Beveled",
  "The same structural deck family can serve elevated platforms at a coarser repeat.", "Reuse item 1 artwork; no separate upper-deck texture."),
 (6, "Upper deck borders", 2, "Reuse 2A narrow red beam", "Reuse 2B socketed trim", "Subtle",
  "Narrow upper-edge strips need gentler relief than the primary deck boundary.", "Reuse item 2 artwork; narrower physical strip, not a hull transition cap."),
 (7, "Ramp decks", 1, "Continuous plate-lane decking", "Interlocking ramp modules", "Subtle",
  "Shallow joints should follow the ramp route without competing with traversal.", "Reuse item 1 artwork; route mapping and physical repeat scale come after selection."),
 (8, "Ramp railguards", 8, "Open red bar-and-post guard", "Blue armor + recessed pockets", "Faceted",
  "Thick guard bars and armor shoulders need clear, chunky structural faces.", "Separate from ramp decks; dark regions describe mechanical recesses."),
 (9, "Superstructure / cabin panels", 9, "Twin-window command band", "Octagonal port module", "Hybrid",
  "Housing bevels should frame smooth window inserts without adding glass bumps.", "Complete exterior modules; dark inserts are albedo, without baked reflections."),
 (10, "Catwalk / bridge decking", 10, "Reinforced solid bridge plates", "Broad open-rung grating", "Beveled",
  "Plate edges or wide grate bars can give narrow walkways readable thickness.", "Travel runs vertically; these are two constructions, not two paint colors."),
 (11, "Exposed machinery / recesses", 11, "Layered service cassettes", "Large repeating rib bays", "Faceted",
  "A few large ribs and recesses give mechanical depth without tiny greebles.", "Shared under-deck / engine-cavity family; reserved for non-playable recesses."),
 (12, "Turbine / thruster housing", 12, "Radial segmented collar", "Axial ribbed nozzle sleeve", "Faceted",
  "Radial collar segments or axial ribs should carry the propulsion structure.", "Front-face versus side-sleeve construction; no engine geometry or effects created."),
 (13, "Hazard / warning material", 13, "Broad diagonal safety bands", "Directional chevron blocks", "None",
  "Warning markings are flat paint on a structural support, not raised stripes.", "Use only at selected hazards; never blanket the playable deck."),
 (14, "Faction markings", 14, "Twin-fin reactor badge", "Fleet pennant + unit bars", "None",
  "Large insignia and ship identifiers are flat paint, independent of hull relief.", "Original project-authored symbols; no original game bitmap is reused."),
 (15, "Light / emitter housings", 15, "Three-lens signal cassette", "Split diffuser light bar", "Hybrid",
  "Beveled housings frame smooth lenses and keep any later light treatment local.", "Albedo only: lens colors show placement, with no glow or emission map."),
]

def font(size, bold=False):
    return ImageFont.truetype(str(BOLD if bold else FONT), size)

def text(draw, xy, value, size=22, fill="#c5d0df", bold=False):
    draw.text(xy, value, font=font(size,bold), fill=fill)

def make_row(item):
    number, role, source, a, b, treatment, reason, note = item
    row = Image.new("RGB", (1400, 392), "#151e2b")
    d = ImageDraw.Draw(row)
    text(d,(24,12),f"{number:02d}  {role}",28,"#f0f4f8",True)
    for x, option, label in [(24,"A",a),(556,"B",b)]:
        d.rounded_rectangle((x,58,x+512,309),10,fill="#202c3b")
        text(d,(x+12,65),f"{number}{option}  {label}",21,"#f4f6f9",True)
        source_image = Image.open(ROOT/f"{source}{option}.png").convert("RGB")
        source_image.thumbnail((488,202), Image.Resampling.LANCZOS)
        row.paste(source_image,(x+256-source_image.width//2,99+(202-source_image.height)//2))
    d.rounded_rectangle((1088,58,1376,309),10,fill="#1b2634",outline="#344458",width=1)
    text(d,(1102,65),f"{number}C  Current",21,"#bdc8d7",True)
    text(d,(1180,150),"N/A",42,"#728297",True)
    text(d,(1120,215),"No current Egg Fleet",20,"#a8b6c8")
    text(d,(1134,242),"texture / material",20,"#a8b6c8")
    text(d,(24,319),f"{treatment} — {reason}",21,"#dbe6ed")
    text(d,(24,354),note,18,"#97a9bf")
    return row

def main():
    for page in range(5):
        sheet = Image.new("RGB",(1400,1300),"#101722")
        d = ImageDraw.Draw(sheet)
        text(d,(24,14),"EGG FLEET / PHASE 1",32,"#f0f4f8",True)
        text(d,(24,58),f"Albedo ideas · provisional palette · vote sheet {page+1}/5",23,"#a9bed7")
        for offset,item in enumerate(ITEMS[page*3:page*3+3]):
            row=make_row(item)
            row.save(ROOT/f"choices-{item[0]:02d}.png")
            sheet.paste(row,(0,100+offset*396))
        sheet.save(ROOT/f"vote-sheet-{page+1}.png")
    manifest={"phase":1,"status":"awaiting selections",
              "generation_passes":{"1B":2,"all_other_source_swatches":1},
              "current_egg_fleet_materials":False,"production_integration":False,
              "items":[dict(zip(["id","role","source_family","A","B","future_treatment","physical_reason","note"],item)) for item in ITEMS]}
    (ROOT/"choices.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    print("Composed 5 complete A/B/C vote sheets and 15 individual rows.")

if __name__ == "__main__":
    main()
