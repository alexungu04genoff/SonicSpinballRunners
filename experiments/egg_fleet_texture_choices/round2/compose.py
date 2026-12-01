"""Arrange additional D/E concepts beside the user's recorded selections.

Pillow provides labels and layout only. Godot renders every new albedo.
Source PNGs are never repainted here; the original A/B candidates remain intact.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json

ROOT = Path(__file__).resolve().parent
PARENT = ROOT.parent
FONT = "C:/Windows/Fonts/segoeui.ttf"
BOLD = "C:/Windows/Fonts/segoeuib.ttf"

# Stable role number, title, D label, E label, treatment/reason, reference vocabulary.
ITEMS = [
 (1,"Primary playable deck","Paired plates + center spine","Broad checker deck panels","Beveled",
  "Shallow structural seams keep the broad running faces calm.",
  "Path / plate / checktile: long deck bands or large alternating steel panels."),
 (2,"Primary deck border","Orange toothed fascia","Red clamps on steel trim","Beveled",
  "Folded fascia teeth and clamp edges describe a substantial deck rim.",
  "Orangerim / redrim / belt: shared rim-and-clamp construction."),
 (3,"Hull walls","Blue armor + safety belt","Red fin-root armor","Hybrid",
  "Large armor joints and shallow gill recesses give the hull readable mass.",
  "Bluemetal / yellowstripe / redmetal: broad ship belts versus segmented fin-root plates."),
 (4,"Hull ledges / transition caps","Steel shoulder collars","Rounded blue knuckle plates","Subtle",
  "Cap joints should wrap structural shoulders without deep cuts across the bevel.",
  "Bluerim / steeltube: steel collars or linked armor shoulders, distinct from upper trim."),
 (5,"Upper deck surfaces","Octagonal service hatches","Broad-grate service panels","Beveled",
  "Large hatch lips or broad grate bars identify constructed elevated platforms.",
  "Plate / cannonspot / bigbridgebars: access panels or coarse service grates."),
 (6,"Upper deck borders","Steel comb-edge trim","Red folded channel","Subtle",
  "Small folded edges need less relief than full hull shoulders or guard rails.",
  "Bluerim / redrim: linked steel tabs or a continuous folded metal channel."),
 (7,"Ramp decks","Chevron expansion plates","Linked crosswise treads","Subtle",
  "Shallow V-joints or broad tread seams should follow the ramp's travel direction.",
  "Path / bigbridgebars: chevron joints versus linked transverse panels; travel is vertical."),
 (8,"Ramp railguards","Orange louver guard","Solid red bumper rail","Faceted",
  "Wide louvers or thick bumper rails need clear structural edges, not fine noise.",
  "Orangerim / redrim: slotted fascia or a closed, clamped guard; separate from the ramp deck."),
 (9,"Superstructure / cabin panels","Continuous bridge glazing","Red shuttered cabin","Hybrid",
  "Smooth glazing or broad shutters sit within a few solid housing modules.",
  "Bigwindow / cabinwall / shutter1: long command glazing versus ventilated red panels."),
 (10,"Catwalk / bridge decking","Center walk + side grates","Cross-braced solid plates","Beveled",
  "Broad bars or plate braces establish walkway construction without a tiny grid.",
  "Bigbridgebars / bridge: a calm central lane or large cross-braced modules; travel is vertical."),
 (11,"Exposed machinery / recesses","Twin conduits + saddles","Recessed rotor service bay","Faceted",
  "Large pipe saddles or one broad rotor provide depth inside machinery recesses.",
  "Innermech / steeltube / enginewheel: a few large components, without miniature greebles."),
 (12,"Turbine / thruster housing","Vented painted shroud","Ringed nozzle barrel","Faceted",
  "Painted shroud segments and exposed barrel collars need different relief directions.",
  "Bluemetal / redrim / steeltube: vented casing versus broad circumferential rings."),
 (13,"Hazard / warning material","Triangle warning stations","Broken safety-lane bands","None",
  "Warning symbols and lane bands are flat paint on the structural material.",
  "Belt / yellowstripe: discrete caution symbols or segmented edge markings, used selectively."),
 (14,"Faction markings","Angular manta crest","Split fleet roundel","None",
  "Faction symbols are large flat stencils, independent of hull surface relief.",
  "Emblem / discemblem: original aquatic-mechanical insignia, not copies of either bitmap."),
 (15,"Light / emitter housings","Single amber capsule","Stacked signal pods","Hybrid",
  "Solid bezels surround smooth lenses; later emission should remain localized.",
  "Light / orangerim vocabulary: one recessed lamp or three stacked signals; albedo only."),
]

def font(size,bold=False):
    return ImageFont.truetype(BOLD if bold else FONT,size)

def text(d,xy,value,size=22,fill="#c5d0df",bold=False):
    d.text(xy,value,font=font(size,bold),fill=fill)

def fit_text(d,xy,value,width,size=22,fill="#c5d0df",bold=False):
    while size>16 and d.textlength(value,font=font(size,bold))>width:
        size-=1
    text(d,xy,value,size,fill,bold)

def swatch(row,path,rectangle):
    x,y,w,h=rectangle
    picture=Image.open(path).convert("RGB")
    picture.thumbnail((w,h),Image.Resampling.LANCZOS)
    row.paste(picture,(x+(w-picture.width)//2,y+(h-picture.height)//2))

def make_row(item,selected):
    number,title,dlabel,elabel,treatment,reason,reference=item
    row=Image.new("RGB",(1400,432),"#151e2b")
    d=ImageDraw.Draw(row)
    text(d,(24,12),f"{number:02d}  {title}",28,"#f0f4f8",True)
    text(d,(1148,18),f"{number}C current: N/A",21,"#94a4b8")
    d.rounded_rectangle((24,60,314,329),10,fill="#1b2634",outline="#344458")
    pick=selected.get(str(number))
    if pick:
        text(d,(38,72),f"Recorded pick: {pick['id']}",21,"#c1d1e2",True)
        swatch(row,PARENT/pick["albedo"],(38,111,262,202))
    else:
        text(d,(46,137),"Rework requested",23,"#c1d1e2",True)
        text(d,(58,179),"No selected idea",21,"#94a4b8")
    for x,option,label in [(334,"D",dlabel),(865,"E",elabel)]:
        d.rounded_rectangle((x,60,x+511,329),10,fill="#202c3b")
        fit_text(d,(x+12,70),f"{number}{option}  {label}",487,22,"#f4f6f9",True)
        swatch(row,ROOT/f"{number}{option}.png",(x+12,105,487,214))
    fit_text(d,(24,344),f"{treatment} — {reason}",1352,21,"#dbe6ed")
    fit_text(d,(24,378),reference,1352,19,"#a1b4ca")
    return row

def main():
    selections=json.loads((PARENT/"selections.json").read_text(encoding="utf-8"))
    for page in range(5):
        sheet=Image.new("RGB",(1400,1430),"#101722")
        d=ImageDraw.Draw(sheet)
        text(d,(24,14),"EGG FLEET / MORE PHASE 1 OPTIONS",31,"#f0f4f8",True)
        text(d,(24,58),f"Recorded pick + new D/E · original A/B still available · sheet {page+1}/5",22,"#acc2dc")
        text(d,(24,91),"C is N/A: there is no current production Egg Fleet material. Colors remain proposals.",18,"#839bb7")
        for offset,item in enumerate(ITEMS[page*3:page*3+3]):
            row=make_row(item,selections["selected"])
            row.save(ROOT/f"choices-{item[0]:02d}.png")
            sheet.paste(row,(0,128+offset*434))
        sheet.save(ROOT/f"vote-sheet-{page+1}.png")
    manifest={"phase":1,"round":2,"status":"awaiting additional selections",
              "generation_passes":{"9E":2,"13D":2,"14D":2,"14E":2,"all_other_candidates":1},
              "recorded_selections":"../selections.json",
              "current_material":"N/A","production_integration":False,
              "items":[dict(zip(["id","role","D","E","future_treatment","physical_reason","reference_vocabulary"],item)) for item in ITEMS]}
    (ROOT/"choices.json").write_text(json.dumps(manifest,indent=2)+"\n",encoding="utf-8")
    print("Composed 15 D/E comparison rows and five vote sheets; recorded picks preserved.")

if __name__=="__main__":
    main()
