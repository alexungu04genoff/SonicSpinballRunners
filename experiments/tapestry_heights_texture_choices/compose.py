"""Lay out the Godot albedos at matched scales and diagram the proposed valley section."""
import json
import math
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont


ROOT = Path(__file__).resolve().parent
MATERIALS = json.loads((ROOT / "materials.json").read_text(encoding="utf-8"))
WIDTH, MARGIN, GAP = 1280, 40, 30
COLUMN = (WIDTH - 2 * MARGIN - GAP) // 2
PAPER, INK, HEADER, ACCENT = "#f6f0e2", "#2f303d", "#332c43", "#98364e"
MUTED, RULE = "#5b625e", "#c8c0af"
BOARDS = (
    ("Courts and supports", range(1, 5), "01-courts-and-supports.png"),
    ("Terraces and runners", range(5, 9), "02-terraces-and-runners.png"),
    ("The weaving workshop", range(9, 13), "03-weaving-workshop.png"),
    ("Mountain ledges and valley", range(13, 15), "04-mountain-ledges-and-valley.png"),
)
HEIGHTS = (176, 77, 156, 77, 148, 77, 166, 83, 171, 106, 115, 163, 128, 124)


@lru_cache(maxsize=None)
def font(name, size):
    return ImageFont.truetype(name, size)


def cloth_sample(identifier, height, role):
    with Image.open(ROOT / "swatches" / f"{identifier}.png") as file:
        tile = file.convert("RGB")
    if role == 7:
        # Both strips run along the course. Rotate the display, never the source tile.
        tile = tile.transpose(Image.Transpose.ROTATE_90)
    span = round(tile.width * height / tile.height)
    period = tile.resize((span, height), Image.Resampling.LANCZOS)
    if identifier == "5B":
        # Show adjoining corners as one complete rosette at the tile junction.
        period = ImageChops.offset(period, 0, height // 2)
    sample = Image.new("RGB", (COLUMN, height))
    start = ((COLUMN - span) // 2) % span - span
    for left in range(start, COLUMN, span):
        sample.paste(period, (left, 0))
    if role == 1:
        # Insert a single patterned panel among plain repeats, without shifting the weave.
        with Image.open(ROOT / "swatches" / f"{identifier}-inlay.png") as file:
            accent = file.convert("RGB").resize(period.size, Image.Resampling.LANCZOS)
        sample.paste(accent, (start + span * 2, 0))
    return sample


def valley_section():
    """Illustrative section. Only endpoints and depth relationships are prescribed."""
    w, h = 1200, 274
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        f = y / h
        d.line((0, y, w, y), fill=(int(143 + 63*f), int(191 + 32*f), int(216 + 10*f)))
    # Two ridge profiles keep a sky window between the crest and the works.
    d.polygon([(0,110),(81,71),(135,95),(205,42),(247,82),(280,74),(343,126),(420,103),
               (461,117),(522,69),(564,100),(637,43),(664,68),(707,28),(757,88),(805,66),
               (875,113),(955,73),(1000,92),(1079,37),(1134,96),(1200,56),(1200,274),(0,274)], fill="#879cb5")
    for shape in [[(170,76),(205,42),(227,65),(211,59),(201,65),(201,56)],
                  [(675,60),(707,28),(735,61),(714,48),(707,55),(695,51)],
                  [(1046,65),(1079,37),(1104,64),(1085,55),(1076,59),(1076,49)]]:
        d.polygon(shape, fill="#e2eceb")
    d.polygon([(0,167),(89,132),(156,150),(236,124),(296,148),(364,130),(440,170),
               (554,133),(628,151),(763,103),(853,156),(945,118),(1040,151),(1132,105),
               (1200,136),(1200,h),(0,h)], fill="#8ca6ae")
    d.polygon([(0,187),(142,170),(224,178),(343,167),(437,180),(523,168),(643,175),
               (753,160),(860,178),(948,169),(1070,178),(1200,158),(1200,236),(0,236)], fill="#ebeeee")
    d.polygon([(0,213),(110,192),(244,204),(390,187),(515,201),(649,191),(797,202),
               (948,187),(1085,201),(1200,187),(1200,247),(0,247)], fill="#d2e0e0")

    def terrace(points, toe, rise, top, stone):
        start, end = points[0], points[-1]
        d.polygon(points + [(end[0]-toe, h), (start[0]+toe, h)], fill=stone)
        d.polygon(points + [(x, y+rise) for x, y in reversed(points)], fill=top)

    terrace([(389,165),(407,147),(475,142),(522,147),(546,165)], 38, 6, "#a9ae81", "#85828c")
    terrace([(628,161),(655,135),(702,129),(736,138),(759,160)], 22, 6, "#acb087", "#898894")
    terrace([(817,167),(842,144),(913,139),(952,156)], 22, 6, "#a8ac81", "#81808a")

    def sail_wheel(cx, cy, radius):
        d.line((cx, cy, cx, cy+radius+7), fill="#73503e", width=5)
        for i in range(6):
            angle = i*math.tau/6 - .14
            def at(r, a):
                return (cx + r*math.cos(a), cy + r*math.sin(a))
            d.polygon([at(radius*.27,angle), at(radius,angle), at(radius*.87,angle+.50)],
                      fill="#f3d9ac", outline="#ac7353")
            d.line([at(radius*.82,angle), at(radius*.74,angle+.48)], fill="#ad4a62", width=2)
        d.ellipse((cx-3,cy-3,cx+3,cy+3), fill="#76503c")

    def loom(cx, base, span, height):
        x1, x2 = cx-span/2, cx+span/2
        top = base-height
        d.polygon([(x1-3,base),(x1+2,top),(x1+8,top),(x1+6,base)], fill="#795640")
        d.polygon([(x2-4,base),(x2-6,top),(x2,top),(x2+5,base)], fill="#795640")
        d.line((x1-5,top+4,x2+5,top+4), fill="#aa7652", width=5)
        for j in range(1,10):
            xx=x1+4+(span-9)*j/10
            d.line((xx,top+7,xx,top+height*.31),fill="#ede2c9",width=1)
        cloth_top, cloth_base = top+height*.30, base-6
        d.rectangle((x1+8,cloth_top,x2-8,cloth_base),fill="#ac4563")
        mid=(cloth_top+cloth_base)/2
        for sx, sy, col in [(.29,.26,"#ecc994"),(.19,.17,"#d69a4f"),(.09,.08,"#418e8e")]:
            d.polygon([(cx,mid-height*sy),(cx+span*sx,mid),(cx,mid+height*sy),(cx-span*sx,mid)],fill=col)
        d.line((x1+4,base-5,x2-4,base-5),fill="#895f46",width=4)

    # The left hamlet terraced into the cliff and the right drying court flank
    # a single high pass. The summit shares one roller between two mill towers.
    for x, y, width in [(410,132,22),(434,125,36),(472,133,35)]:
        d.rectangle((x,y,x+width,y+13),fill="#af9177")
        d.polygon([(x-3,y),(x+width*.48,y-9),(x+width+4,y)],fill="#605768")
        for window in range(x+4,x+width-2,8):
            d.rectangle((window,y+3,window+3,y+10),fill="#775e5b")
    d.line([(414,151),(474,148),(501,153)],fill="#726373",width=3)
    loom(692,131,82,69)
    d.polygon([(657,111),(727,111),(719,159),(702,156),(688,166),(681,159),(663,162)],fill="#ac4563")
    d.polygon([(668,130),(692,113),(715,130),(692,150)],fill="#eacb8f")
    d.polygon([(678,130),(692,120),(706,130),(692,142)],fill="#509697")
    for x, top in [(650,69),(735,65)]:
        d.polygon([(x-10,134),(x-7,top+9),(x+5,top+9),(x+9,134)],fill="#af927d")
        d.polygon([(x-10,top+13),(x,top+2),(x+9,top+13)],fill="#735966")
        d.line((x-8,102,x+8,102),fill="#795946",width=3)
        sail_wheel(x,top,21)
    d.polygon([(853,142),(855,124),(916,121),(919,142)],fill="#b39581")
    d.polygon([(850,124),(861,115),(908,110),(923,121)],fill="#725e6c")
    for x in (860,870,880):
        d.rectangle((x,126,x+5,137),fill="#438c8e")
    d.line((897,122,897,137),fill="#765143",width=3)
    d.line((910,121,910,137),fill="#765143",width=3)
    # The suspension curves terminate on headstocks set into each terrace.
    def span(x1,y1,x2,y2,sag):
        points=[]
        for i in range(25):
            t=i/24
            points.append((x1+(x2-x1)*t,y1+(y2-y1)*t+4*sag*t*(1-t)))
        d.line(points,fill="#6c5350",width=2)
        d.line([(x,y+8) for x,y in points],fill="#94715a",width=3)
        for i in range(2,24,3):
            x,y=points[i]
            d.line((x,y,x,y+7),fill="#a37953",width=1)
        for x,y in [(x1,y1),(x2,y2)]:
            d.line((x,y-3,x,y+11),fill="#705345",width=4)
    span(509,139,661,124,25)
    span(737,130,850,132,17)
    for x,y,scale in [(560,52,12),(927,66,8)]:
        d.polygon([(x-scale,y),(x,y-scale*.66),(x+scale,y),(x,y+scale*.85)],fill="#c05673")
        d.polygon([(x,y-scale*.66),(x+scale,y),(x,y+scale*.85)],fill="#dbab55")
        d.line([(x,y+scale*.85),(x+5,y+scale*1.30),(x+14,y+scale*1.23),(x+20,y+scale*1.60)],fill="#538e96",width=2)
    terrace([(-10,120),(91,111),(146,132),(239,136),(291,153),(306,171)], 60, 9, "#798368", "#695d6b")
    terrace([(965,199),(1001,179),(1068,178),(1101,161),(1210,156)], 28, 8, "#82886a", "#786778")
    for tri in [[(0,141),(50,145),(32,259)],[(144,155),(209,157),(167,249)],
                [(249,163),(297,177),(257,243)],[(1000,191),(1051,190),(1031,260)],
                [(1116,179),(1192,177),(1136,252)]]:
        d.polygon(tri, fill="#847487")
    # Near terrace section: slab, trestle, loom bay and cloth dropped below its deck.
    for x in (47,142,232):
        d.line((x,115,x+6,163),fill="#714b3e",width=8)
        d.line((x+4,151,x+40,117),fill="#8e6047",width=5)
    d.polygon([(0,109),(238,112),(252,119),(0,116)],fill="#b57f54")
    loom(102,110,93,78)
    for x,y,col in [(28,102,"#477f83"),(43,105,"#9f4162"),(136,107,"#b48648")]:
        d.rectangle((x-6,y-11,x+6,y),fill=col)
        d.line((x-8,y-11,x+8,y-11),fill="#be925c",width=3)
        d.line((x-8,y,x+8,y),fill="#a7784e",width=3)
    for x in (160,185,210):
        d.polygon([(x,118),(x+16,118),(x+16,143),(x+8,150),(x,143)],fill="#ae4c67")
        d.polygon([(x+8,124),(x+13,133),(x+8,141),(x+3,133)],fill="#f0d195")
    span(245,110,411,136,18)
    return img


def board(title, row_ids, filename):
    last = row_ids[-1] == 14
    extra = 356 if last else 0
    height = 145 + sum(103 + HEIGHTS[i - 1] for i in row_ids) + extra
    sheet = Image.new("RGB", (WIDTH, height), PAPER)
    d = ImageDraw.Draw(sheet)
    d.rectangle((0, 0, WIDTH, 102), fill=HEADER)
    d.line((0, 102, WIDTH, 102), fill="#d4aa60", width=3)
    d.text((MARGIN, 8), "Tapestry Heights", font=font("georgia.ttf", 44), fill="#fff1d2")
    d.text((MARGIN, 69), "ORIGINAL ZONE   /   MATERIAL VOTE", font=font("segoeuib.ttf", 15), fill="#d6b97c")
    d.text((WIDTH - MARGIN, 73), title, font=font("georgia.ttf", 25), fill="#f7e9d4", anchor="rs")
    y = 120
    for i in row_ids:
        row, h = MATERIALS[i-1], HEIGHTS[i-1]
        d.text((MARGIN, y), f"{i:02}", font=font("segoeuib.ttf", 24), fill=ACCENT)
        d.text((MARGIN+50, y), row["role"], font=font("segoeuib.ttf", 24), fill=INK)
        d.text((WIDTH-MARGIN, y+22), f"{i}C   Current · N/A", font=font("segoeui.ttf", 17), fill=MUTED, anchor="rs")
        for x, letter in ((MARGIN, "A"), (MARGIN+COLUMN+GAP, "B")):
            d.text((x, y+36), f"{i}{letter}", font=font("segoeuib.ttf", 18), fill=ACCENT)
            d.text((x+46, y+36), row[letter.lower()], font=font("segoeui.ttf", 18), fill=INK)
            sheet.paste(cloth_sample(f"{i}{letter}",h,i), (x, y+62))
            d.rectangle((x,y+62,x+COLUMN-1,y+61+h),outline=RULE)
        d.text((MARGIN,y+h+68), row["treatment"]+"   ·   "+row["reason"], font=font("segoeui.ttf", 16), fill=MUTED)
        y += h+103
        if i != row_ids[-1] or last:
            d.line((MARGIN,y-8,WIDTH-MARGIN,y-8),fill=RULE)
    if last:
        d.text((MARGIN,y+2), "Proposed valley section", font=font("georgia.ttf", 27), fill=INK)
        sheet.paste(valley_section(), (MARGIN,y+47))
        d.text((MARGIN,y+327), "Near timber apron", font=font("segoeuib.ttf",16), fill=MUTED)
        d.text((WIDTH//2,y+327), "Mid-valley loom terraces and bridge landings", font=font("segoeuib.ttf",16),fill=MUTED,anchor="mt")
        d.text((WIDTH-MARGIN,y+327), "Far ridges, clouds and kites", font=font("segoeuib.ttf",16),fill=MUTED,anchor="rt")
    sheet.save(ROOT / filename, optimize=True)


if __name__ == "__main__":
    for section in BOARDS:
        board(*section)
