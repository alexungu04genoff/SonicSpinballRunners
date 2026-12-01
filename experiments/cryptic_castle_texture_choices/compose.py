"""Lay out the vote at matched scales. The header illustrates the proposed bridge approach."""
import json
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent
ENTRIES = json.loads((ROOT / "materials.json").read_text(encoding="utf-8"))
W, M, GAP = 1240, 40, 28
COL = (W - 2 * M - GAP) // 2
PAPER, INK, SOFT = "#f4ecdf", "#30282a", "#6e615b"
RED, GOLD = "#823b36", "#efbd75"
GROUPS = (
    ("Causeway & battlements", 0, 4, "01-causeway-and-battlements.png"),
    ("Upper court & drawbridge", 4, 8, "02-upper-court-and-drawbridge.png"),
    ("The haunted keep", 8, 13, "03-the-haunted-keep.png"),
)
HEIGHTS = [143, 69, 139, 69, 146, 70, 135, 85, 142, 90, 133, 129, 128]


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def type_at(draw, xy, string, name, size, color, anchor=None):
    draw.text(xy, string, font=font(name, size), fill=color, anchor=anchor)


def title_art():
    """An original silhouette study. Keep a clear opening under the pumpkin and each bridge."""
    w, h = 900, 275
    with Image.open(ROOT / "swatches/13A.png") as src:
        sky = src.convert("RGB").resize((w, h), Image.Resampling.BICUBIC)
    sky = ImageChops.offset(sky, -142, 0)
    scenery = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(scenery)

    def poly(points, color):
        d.polygon(points, fill=color)

    def keep(x, ground, half, height, face, side, trim, lights, fork=False):
        top = ground - height
        poly([(x-half,ground),(x-half,top+8),(x,top+14),(x,ground)], face)
        poly([(x,ground),(x,top+14),(x+half,top+6),(x+half,ground)], side)
        poly([(x-half-4,top-5),(x,top+1),(x+half+4,top-6),(x+half+4,top+6),(x,top+16),(x-half-4,top+9)],trim)
        for i in (-1,0,1):
            xx=x+i*half*0.72
            yy=top+2-abs(i)*4
            if fork:
                poly([(xx-4,yy+4),(xx-5,yy-5),(xx+i*0.19*half, yy-18-(8 if i==0 else 0)),(xx+4,yy-4),(xx+4,yy+4)],trim)
            else:
                d.rectangle((xx-3,yy-7,xx+3,yy+3),fill=trim)
        for dy in (0.32,0.65):
            yy=top+height*dy
            for dx in (-0.53,0.38):
                xx=x+dx*half
                poly([(xx-1.6,yy+6),(xx-1.6,yy),(xx,yy-2.8),(xx+1.6,yy),(xx+1.6,yy+6)],lights)

    def viaduct(x1,x2,deck,base,bays,stone,cap):
        layer=Image.new("RGBA",(w,h))
        ld=ImageDraw.Draw(layer)
        ld.rectangle((x1,deck,x2,base), fill=stone)
        pitch=(x2-x1)/bays
        for i in range(bays):
            cx=x1+(i+0.5)*pitch
            rx=pitch*0.35
            ld.ellipse((cx-rx,deck+8,cx+rx,deck+8+rx*2),fill=(0,0,0,0))
            ld.rectangle((cx-rx,deck+8+rx,cx+rx,base+1),fill=(0,0,0,0))
        ld.rectangle((x1,deck-3,x2,deck+2),fill=cap)
        for xx in range(round(x1),round(x2)-3,13):
            ld.rectangle((xx,deck-6,xx+6,deck-2),fill=cap)
        scenery.alpha_composite(layer)

    poly([(0,166),(66,153),(127,172),(198,139),(264,153),(322,122),(370,145),(435,125),(506,143),(575,115),(628,137),(687,122),(762,134),(825,111),(900,128),(900,h),(0,h)],"#683e47")
    viaduct(95,899,158,253,16,"#503843","#583a42")
    for x, ground, radius, height in ((118,180,13,52),(205,172,11,45),(316,160,20,76),(351,160,10,52),(531,159,12,56),(675,170,17,65),(836,158,14,55),(881,162,20,68)):
        keep(x,ground,radius,height,"#4f3841","#563a43","#47323b","#a87559",x in (316,675,881))
    viaduct(196,652,195,275,7,"#393237","#51413e")
    for x, radius, height in ((255,17,75),(372,15,51),(529,20,73),(602,12,58)):
        keep(x,221,radius,height,"#44413b","#353635","#50473e","#c79056",True)

    # Faceted pumpkin gate. Its mouth is open to a visible bridge approach.
    x,y=735,155
    outline=[(-80,3),(-78,-24),(-62,-46),(-37,-57),(-20,-54),(0,-59),(18,-55),(36,-59),(63,-46),(81,-21),(84,4),(77,26),(61,42),(38,48),(0,51),(-36,48),(-62,38),(-76,24)]
    poly([(x+a,y+b) for a,b in outline],"#aa5126")
    for pts,c in [
        ([(-77,-18),(-61,-44),(-36,-55),(-49,-29),(-53,7),(-44,36),(-63,32),(-76,14)],"#ba652b"),
        ([(-38,-54),(-19,-51),(-28,-26),(-30,11),(-20,42),(-42,37),(-50,8),(-47,-21)],"#cf792f"),
        ([(-18,-52),(-1,-55),(9,-50),(15,-15),(16,19),(8,46),(-16,43),(-26,12),(-25,-20)],"#df8a3c"),
        ([(10,-51),(34,-56),(54,-42),(60,-16),(58,17),(44,37),(24,44),(33,16),(32,-20)],"#cf722f"),
        ([(53,-43),(69,-32),(80,-10),(78,11),(65,29),(61,31),(68,0),(65,-21)],"#bc5b27")]:
        poly([(x+a,y+b) for a,b in pts],c)
    poly([(x-6,y-54),(x-3,y-66),(x+8,y-76),(x+15,y-74),(x+6,y-63),(x+7,y-56)],"#474438")
    for s in (-1,1):
        poly([(x+s*50,y-10),(x+s*27,y-32),(x+s*20,y-5)],"#3a2a27")
    poly([(x,y-8),(x-8,y+5),(x+7,y+5)],"#4e2f26")
    poly([(x-69,y+11),(x-53,y+17),(x-39,y+15),(x-34,y+22),(x-18,y+21),(x-15,y+16),(x+8,y+18),(x+16,y+25),(x+28,y+20),(x+33,y+12),(x+50,y+11),(x+68,y+3),(x+53,y+27),(x+36,y+43),(x-32,y+45),(x-55,y+29)],"#30272c")
    for xx in (x-66,x+70):
        keep(xx,226,11,44,"#48453d","#383b36","#5b5241","#eeb05c",True)
    poly([(x-9,y+34),(x+9,y+34),(x+122,h),(x-151,h)],"#7e715b")
    poly([(x-8,y+35),(x+7,y+35),(x+95,h),(x-130,h)],"#9a896c")
    for yy in (199,209,224,246,272):
        k=(yy-(y+34))/(h-(y+34))
        d.line((x-8-120*k,yy,x+7+87*k,yy),fill="#706552",width=1)
    for xx, yy, k in ((x-17,204,0.68),(x+20,205,0.68),(x-53,230,1.05),(x+45,230,1.05)):
        d.line((xx,yy,xx,yy-9*k),fill="#343439",width=round(3*k))
        poly([(xx-5*k,yy-7*k),(xx,yy-3*k),(xx+5*k,yy-7*k)],"#443f45")
        poly([(xx-3*k,yy-8*k),(xx+2*k,yy-17*k),(xx+3*k,yy-9*k),(xx,yy-6*k)],"#b6aaff")
    sky.paste(scenery,(0,0),scenery)
    return sky


def sample(entry, letter, height):
    role = entry["id"]
    with Image.open(ROOT/"swatches"/f"{role}{letter}.png") as file:
        tile=file.convert("RGB")
    if role == 7:
        tile=tile.transpose(Image.Transpose.ROTATE_90)
    if role == 13:
        return tile.resize((COL,height),Image.Resampling.LANCZOS)
    field=Image.new("RGB",(COL,height),tile.getpixel((0,0)) if role == 12 else "#302b30")
    span=round(tile.width*height/tile.height)
    tile=tile.resize((span,height),Image.Resampling.LANCZOS)
    if role == 11:
        # Show a relief in its intended surround while keeping the source albedo rectangular.
        mask=Image.new("L",tile.size)
        md=ImageDraw.Draw(mask)
        if letter=="A":
            md.rounded_rectangle((2,2,span-3,height+30),radius=round(span*0.39),fill=255)
        else:
            md.polygon([(2,height),(2,height*0.20),(span*0.21,height*0.14),(span/2,1),
                        (span*0.79,height*0.14),(span-3,height*0.20),(span-3,height)],fill=255)
        for middle in (COL//4,3*COL//4):
            field.paste(tile,(middle-span//2,0),mask)
            ImageDraw.Draw(field).rectangle((middle-span//2-4,height-8,middle+span//2+4,height-1),fill="#686156")
    elif role == 12:
        for middle in (COL//4,3*COL//4):
            field.paste(tile,(middle-span//2,0))
    else:
        start=((COL-span)//2)%span-span
        for xx in range(start,COL,span):
            field.paste(tile,(xx,0))
    return field


def board(title, start, end, filename, art):
    head=194
    height=head+46+sum(HEIGHTS[i]+103 for i in range(start,end))+32
    sheet=Image.new("RGB",(W,height),PAPER)
    draw=ImageDraw.Draw(sheet)
    draw.rectangle((0,0,W,head),fill="#30232c")
    banner=art.resize((round(art.width*head/art.height),head),Image.Resampling.LANCZOS)
    # Fade the far skyline into the title field.
    mask=Image.new("L",banner.size)
    md=ImageDraw.Draw(mask)
    for xx in range(banner.width):
        md.line((xx,0,xx,head),fill=min(255,round(255*xx/85)))
    sheet.paste(banner,(W-banner.width,0),mask)
    type_at(draw,(M,27),"SHADOW THE HEDGEHOG   /   2005", "segoeuib.ttf",17,GOLD)
    type_at(draw,(M-2,46),"Cryptic Castle","georgia.ttf",58,"#fff0d9")
    type_at(draw,(M,133),title,"georgiai.ttf",26,"#e8c9b0")
    draw.rectangle((0,head-3,W,head),fill="#c38552")
    type_at(draw,(M,head+12),"MATERIAL VOTE", "segoeuib.ttf",16,RED)
    type_at(draw,(W-M,head+12),"C  /  N/A throughout · New zone", "segoeui.ttf",16,SOFT,"ra")
    yy=head+46
    for e in ENTRIES[start:end]:
        rid=e["id"]
        draw.line((M,yy,W-M,yy),fill="#cbbdb0")
        type_at(draw,(M,yy+9),f"{rid:02d}", "georgiab.ttf",24,RED)
        type_at(draw,(M+51,yy+8),e["role"],"georgiab.ttf",24,INK)
        type_at(draw,(W-M,yy+14),e["treatment"]+"   /   "+e["reason"],"segoeui.ttf",16,SOFT,"ra")
        hh=HEIGHTS[rid-1]
        for i,key in enumerate(("a","b")):
            left=M+i*(COL+GAP)
            sheet.paste(sample(e,key.upper(),hh),(left,yy+50))
            draw.rectangle((left,yy+50,left+COL-1,yy+49+hh),outline="#786b61",width=1)
            bottom=yy+hh+56
            type_at(draw,(left,bottom),f"{rid}{key.upper()}", "segoeuib.ttf",18,RED)
            type_at(draw,(left+46,bottom),e[key],"segoeui.ttf",18,INK)
        yy+=hh+103
    sheet.save(ROOT/filename,optimize=True)


if __name__=="__main__":
    panorama=title_art()
    for group in GROUPS:
        board(*group,panorama)
