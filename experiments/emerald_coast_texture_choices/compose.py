"""Arrange the three original Godot sketches for each surface on two voting sheets."""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont


HERE = Path(__file__).resolve().parent
INK = "#192e30"
MUTED = "#476261"
ACCENT = "#187775"

# One physical treatment per option. Each caption describes the structure behind the choice.
ROWS = [
    ("Bottom floor", "Sand ripples and pebbles sit low. Broken limestone exposes broader planes.",
     [("Rippled shell sand","Subtle"), ("Broken limestone flats","Faceted"), ("Wet sand with pebble pockets","Subtle")]),
    ("Bottom floor border", "Foam lies on the wash. Rope and fired tile have distinct edges.",
     [("Foam on wet sand","None"), ("Timber curb with rope","Hybrid"), ("Cobalt-and-ivory tile curb","Beveled")]),
    ("Walls", "The cliff can break along diagonal fractures, around boulders, or along sediment beds.",
     [("Split limestone with lichen","Faceted"), ("Mossy dark boulders","Faceted"), ("Honey sandstone beds","Faceted")]),
    ("Wall ledges and caps", "The top catches light on cut stone, iron straps, or chips embedded in concrete.",
     [("Pale limestone coping","Beveled"), ("Iron-bound timber sill","Beveled"), ("Cast shell-aggregate cap","Subtle")]),
    ("Second-floor surfaces · grass", "Short blades fold in tight turf. Dune tufts and exposed rock break up the longer grass.",
     [("Lush salt grass","Subtle"), ("Sandy dune tussocks","Faceted"), ("Grass over limestone","Hybrid")]),
    ("Second-floor borders", "Joints, paint bands, and brass studs give the upper lip different rhythms.",
     [("Turquoise tile lip","Beveled"), ("White-banded teak","Subtle"), ("Navy edging with brass pins","Beveled")]),
    ("Ramp decks", "Boards have cross joints, tile has grout, and a concrete slipway has drainage grooves.",
     [("Cross-laid pier boards","Beveled"), ("Blue-edged tile apron","Beveled"), ("Grooved concrete slipway","Subtle")]),
    ("Ramp railguards", "Rope twists around its core. Smooth rails have raised collars or clamps.",
     [("Hawser on a timber spar","Hybrid"), ("White pipe with aqua collars","Subtle"), ("Lifeguard-red rail with clamps","Subtle")]),
    ("Exterior facades", "Shutters, projecting awnings, and openings in hollow blocks cast different edge shadows.",
     [("Lagoon shutters","Hybrid"), ("Beach hut with striped awning","Hybrid"), ("Pierced resort breeze-block","Beveled")]),
    ("Water", "Small offshore glints, light on the sandy bed, and breaking wave crests describe different depths.",
     [("Broken blue-water glints","Subtle"), ("Mint lagoon shallows","Subtle"), ("Foam-tipped shore breakers","Subtle")]),
    ("Vegetation beside the course", "Palm leaflets, broad groundcover leaves, and narrow grass blades each fold differently.",
     [("Feathered palm fronds","Faceted"), ("Creeping beach leaves","Faceted"), ("Wind-bent dune grass","Subtle")]),
    ("Sky and island horizon", "The painted horizon sits beyond the playing surface and needs no relief.",
     [("Trade-wind cumulus","None"), ("Low cloudbank and headland","None"), ("High wisps and distant keys","None")]),
]


def font(size, bold=False):
    filename = "segoeuib.ttf" if bold else "segoeui.ttf"
    return ImageFont.truetype(str(Path("C:/Windows/Fonts") / filename), size)


def swatch(board, role, letter, x, y):
    width, height = 345, 85
    with Image.open(HERE / "swatches" / f"{role}{letter}.png") as im:
        tile = im.convert("RGB")
    if role in (2, 4, 6, 8, 12):
        tile = tile.resize((width,height), Image.Resampling.LANCZOS)
    elif role in (3, 9):
        tile = tile.resize((173,height), Image.Resampling.LANCZOS)
    else:
        tile = tile.resize((230,230), Image.Resampling.LANCZOS)
        tile = tile.crop((0,70,230,70+height))
    panel = Image.new("RGB",(width,height))
    for offset in range(0,width,tile.width):
        panel.paste(tile,(offset,0))
    board.paste(panel,(x,y))


def sheet(first, last):
    board = Image.new("RGB",(1120,1150),"#f6f3e9")
    d = ImageDraw.Draw(board)
    d.rectangle((0,0,9,1150),fill=ACCENT)
    d.text((31,13),"Emerald Coast",font=font(43,True),fill=INK)
    d.text((1089,33),f"Texture choices   /   {first:02}–{last:02}",font=font(19,True),anchor="ra",fill=ACCENT)
    for role in range(first,last+1):
        name, why, options = ROWS[role-1]
        y=87+(role-first)*177
        d.line((31,y,1089,y),fill="#c8cbbd")
        d.text((31,y+7),f"{role:02}   {name}",font=font(21,True),fill=INK)
        d.text((31,y+38),why,font=font(15),fill=MUTED)
        for i,(label,treatment) in enumerate(options):
            letter="ABC"[i]
            x=31+357*i
            swatch(board,role,letter,x,y+62)
            d.text((x,y+149),f"{role}{letter}   {label}",font=font(15,True),fill=INK)
            d.text((x+345,y+150),treatment,font=font(14),anchor="ra",fill=MUTED)
    board.save(HERE / f"choices-{first:02}-{last:02}.png", optimize=True)


if __name__ == "__main__":
    sheet(1,6)
    sheet(7,12)
