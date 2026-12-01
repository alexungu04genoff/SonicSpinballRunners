"""Lay out the rendered authored-slot models at inspection scale."""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = Path(__file__).resolve().parents[2] / "test-results/crazy-gadget"
DATA = ROOT / "catalog"
OUT = ROOT / "review"
ENTRIES = json.loads((DATA / "measurements.json").read_text())["crazy_gadget"]
FONT = Path("C:/Windows/Fonts")


def font(size, bold=False):
    for file in (("segoeuib.ttf" if bold else "segoeui.ttf"), "arial.ttf"):
        if (FONT / file).exists():
            return ImageFont.truetype(str(FONT / file), size)
    return ImageFont.load_default(size=size)


def sheet():
    canvas = Image.new("RGB", (1700, 1440), "#101922")
    pen = ImageDraw.Draw(canvas)
    pen.text((44,26),"Crazy Gadget",font=font(46,True),fill="#f0f3f5")
    pen.text((46,88),"Authored decor catalog   /   Dimensions in Act cells (width × depth × height)",font=font(23),fill="#adbece")
    for row,(kind,title,color) in enumerate([("small","Small","#72caa4"),("medium","Medium","#80a6d9"),
                                             ("large","Big","#e9ae61"),("landmark","Landmark","#b5a0e3")]):
        y=146+row*318
        pen.rectangle((45,y+4,51,y+27), fill=color)
        pen.text((64,y-4),title,font=font(25,True),fill="#e1e9ee")
        subset=[entry for entry in ENTRIES if entry["category"]==kind]
        for col,e in enumerate(subset):
            x=44+col*406
            card=Image.new("RGB",(392,268),"#1c2936")
            picture=Image.open(DATA/(e["id"]+".png")).convert("RGB")
            card.paste(ImageOps.fit(picture,(392,192)),(0,0))
            label=ImageDraw.Draw(card)
            label.text((13,197),str(e["index"])+"   "+e["id"].replace("_"," ").title(),font=font(22,True),fill="#eff4f5")
            dims=" × ".join(f"{e[k]:.2f}" for k in ("width","depth","height"))
            label.text((14,235),f"{dims} cells    ·    {e['triangles']} triangles",font=font(17),fill="#b1c1ce")
            canvas.paste(card,(x,y+34))
    OUT.mkdir(exist_ok=True,parents=True)
    canvas.save(OUT/"07-decor-catalog.png")


if __name__=="__main__":
    sheet()
