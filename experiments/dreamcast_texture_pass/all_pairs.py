"""Build the local visual review from the manifest and matched Prototype views."""
import json
import math
import os
import re
from html import escape
from pathlib import Path
from urllib.parse import quote

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "assets/textures"
OUT = ROOT / "test-results/dreamcast-texture-review/all-pairs"
ENTRIES = json.loads(Path(__file__).with_name("materials.json").read_text())
ZONES = ("green_hill", "ice_cap", "casino_night", "rooftop_run", "aquarium_park", "egg_fleet", "shared")
NAMES = {z: z.replace("_", " ").title() for z in ZONES}
NAMES["shared"] = "Shared materials"
ROLES = {
    "green_hill": {"1A":"Lower turf", "2B":"Grass border", "3A":"Checker cliff", "4B":"Hanging leaf fringe", "5B":"Upper checker turf", "6B":"Upper grass border", "8B":"Bamboo guard", "10A":"Foliage", "11B":"Rock", "ramp":"Wooden ramp"},
    "ice_cap": {"1A":"Packed snow and exposed ice", "2B":"Lower ice border", "3A":"Glacier wall", "5A":"Upper snowfield", "6A":"Upper ice border", "7B":"Ice-block ramp", "8A":"Crystal guard study (unused)", "9A":"Glacier cliff", "11A":"Snowy fir", "12B":"Frozen lake"},
    "casino_night": {"floor":"Cabinet floor", "2A":"Marquee border", "3A":"Casino wall", "4B":"Wall cap", "5A":"Upper cabinet panels", "6B":"Star trim", "8B":"Ramp guard", "9A":"Casino frontage", "10B":"Cabinet housing", "FourAces":"Playing-card ramp"},
    "rooftop_run": {"1A":"Street paving", "2A":"Grass verge", "wall":"District wall", "5A":"Terracotta roof", "top-border":"Upper stone border", "7B":"Brick ramp", "8B":"Ramp guard", "9B":"Arched facade", "foliage":"Foliage"},
    "aquarium_park": {"1-mixed-floor":"Flagstones with blue inlays", "2A-red-gold-studs":"Studded lacquer border", "3B":"Carved timber wall", "4B":"Decorative wall cap", "5A-red":"Red roof", "6A-red":"Roof trim", "7B":"Stone ramp", "8A":"Red and gold guard", "9A":"Window screen"},
}
fleet = json.loads((ROOT/"experiments/egg_fleet_texture_refined/materials.json").read_text())
ROLES["egg_fleet"] = {e["id"]: e["title"] for e in fleet["materials"]}
for key in ("3D", "4A", "5D"):
    ROLES["egg_fleet"][key+"-red"] = {"3D":"Red armor with safety belt","4A":"Raised red armor cap","5D":"Red hatch surround"}[key]
# Representative base tints from the decor libraries. A white texture multiplier
# was implicit on the old solid material. Both sides use the same sRGB tint.
TINT = {"stone":"c3b191","wood":"794637","metal":"9ba8b4","enamel":"d63630","frost":"cfdfeb","foliage":"458537"}
BG, PANEL, TEXT, MUTE, ACCENT = "#101822","#1e2a36","#f4f6f8","#b3c2cd","#91ddcc"
def font(size, bold=False):
    return ImageFont.truetype("C:/Windows/Fonts/arial"+("bd" if bold else "")+".ttf",size)

def url(path):
    return quote(os.path.relpath(path,OUT).replace("\\","/"),safe="/.")

def ordered(zone):
    def key(record):
        stem = Path(record.get("output", record["source"])).stem
        number = re.match(r"\d+",stem)
        return (int(number.group()) if number else 0 if stem=="floor" else 99,stem)
    return sorted((e for e in ENTRIES if e["theme"]==zone),key=key)

def entry_images(e):
    zone=e["theme"]
    name=Path(e.get("output",e["source"])).stem
    before=ASSETS/e["source"]
    after=ASSETS/"dreamcast"/e.get("output",e["source"])
    if zone=="shared":
        base=Image.new("RGB",(128,128),"#"+TINT[name])
        # sRGB multiplication approximates applying the neutral detail under a flat tint.
        before=OUT/(name+"-flat.png")
        rendered=OUT/(name+"-tinted.png")
        base.save(before)
        with Image.open(after) as detail: ImageChops.multiply(base,detail.convert("RGB")).save(rendered)
        return name,name.title()+" · #"+TINT[name].upper(),before,rendered,None
    prior=OUT/"previous"/zone/(name+".png")
    if zone == "green_hill":
        if name in ("1A", "5B"):
            return name, ROLES[zone][name], before, after, OUT/"grass-study"/(name+".png")
        return name, ROLES[zone][name], prior, before, None
    prior=prior if zone == "ice_cap" and name in ("1A","5A") else None
    return name,ROLES[zone][name],before,after,prior

def place(canvas, path, bounds):
    x,y,w,h=bounds
    with Image.open(path) as opened:
        image=opened.convert("RGBA")
    ratio=min(w/image.width,h/image.height)
    image=image.resize((round(image.width*ratio),round(image.height*ratio)),Image.Resampling.LANCZOS)
    at=(x+(w-image.width)//2,y+(h-image.height)//2)
    canvas.paste(image,at,image)

def pair_labels(zone, name):
    if zone == "green_hill":
        return ("Original", "Quiet turf") if name in ("1A", "5B") else ("Earlier study", "Original in use")
    return "Original", "Current"

def make_texture_sheet(zone,items):
    width,height=1220,314
    sheet=Image.new("RGB",(width,98+height*math.ceil(len(items)/2)),BG)
    draw=ImageDraw.Draw(sheet)
    draw.text((22,14),NAMES[zone],fill=TEXT,font=font(32,True))
    legend="Before and after with the same example tint" if zone=="shared" else "Original project texture   /   Current texture"
    if zone == "green_hill": legend = "Current turf and original scenery"
    draw.text((22,58),legend,fill=MUTE,font=font(20))
    for i,(name,title,before,after,_) in enumerate(items):
        x=14+i%2*606; y=94+i//2*height
        draw.rounded_rectangle((x,y,x+590,y+299),radius=8,fill=PANEL)
        draw.text((x+12,y+9),title,fill=TEXT,font=font(21,True))
        draw.text((x+12,y+36),name,fill=MUTE,font=font(15))
        labels = pair_labels(zone, name)
        for j,(label,path) in enumerate(zip(labels,(before,after))):
            left=x+12+j*289
            draw.text((left,y+59),label,fill=ACCENT if j else MUTE,font=font(16))
            place(sheet,path,(left,y+85,274,202))
    sheet.save(OUT/(zone+"-textures.png"),optimize=True)

def figure(label,path,game=False):
    kind="game" if game else "tile"
    if not game:
        with Image.open(path) as tile:
            label += f" · {tile.width} × {tile.height}"
    return f'<figure><figcaption>{escape(label)}</figcaption><a href="{url(path)}"><img class="{kind}" loading="lazy" alt="{escape(label)}" src="{url(path)}"></a></figure>'

def view_path(zone,version):
    return OUT/f"{zone}-{version}.png"

def view_stages(zone):
    if zone == "green_hill":
        return [("Grass study","grass-study"), ("Original stripes","restored"), ("Quiet turf","display-current")]
    if zone == "ice_cap":
        return [("Original","before"), ("Previous pass","previous"), ("Current","after")]
    return [("Original","before"), ("Current","after")]

def make_ice_display_comparison():
    # Equal output pixels from the same camera, pasted at their original size.
    bounds = (445, 220, 865, 520)
    board = Image.new("RGB", (864, 350), BG)
    draw = ImageDraw.Draw(board)
    for index, (version, label) in enumerate([
        ("current", "Current · 480-line Retro stack"),
        ("off", "Same texture · display effects off"),
    ]):
        x = 8 + index * 428
        draw.text((x, 10), label, font=font(20, True), fill=TEXT)
        with Image.open(OUT / f"ice_cap-display-{version}.png") as frame:
            board.paste(frame.crop(bounds), (x, 42))
    board.save(OUT / "ice-cap-display-crops.png")

def compare_crops(zone, filename, rows, box):
    width, height = box[2] - box[0], box[3] - box[1]
    board = Image.new("RGB", (2 * (width + 8) + 8, len(rows) * (height + 48)), BG)
    draw = ImageDraw.Draw(board)
    for row, pair in enumerate(rows):
        for col, (version, title) in enumerate(pair):
            x = 8 + col * (width + 8)
            y = row * (height + 48)
            draw.text((x, y + 8), title, font=font(18, True), fill=TEXT)
            with Image.open(view_path(zone, version)) as frame:
                board.paste(frame.crop(box), (x, y + 36))
    board.save(OUT / filename)

def scale_summary():
    rows = []
    for zone in ZONES[:-1]:
        measurement = json.loads((OUT / f"{zone}-density.json").read_text())
        lower = measurement["surfaces"]["floor_material"]
        upper = measurement["surfaces"]["top_material"]
        spans = [f'{s["output_px"][0]:.1f} / {s["output_px"][1]:.1f}' for s in (lower, upper)]
        rows.append(f'<tr><td><a href="#{zone}">{NAMES[zone]}</a></td><td>{lower["size"][0]} × {lower["size"][1]}</td>'
                    f'<td>{lower["repeat"][0]:.2f} × {lower["repeat"][1]:.2f}</td><td>{spans[0]}</td><td>{spans[1]}</td></tr>')
    return ('<section id="scale"><h2>Texture scale in gameplay</h2>'
            '<p>The white bumper star is a raised mesh. A painted edge on the floor is limited by the number of texture pixels across it. '
            'These measurements project one texel along each ground axis at the same screen position near the centre of the Act player. '
            'The foreground renders at 682 × 480 and the output frame is 1280 × 900. Coverage varies with camera distance and surface orientation.</p>'
            '<div style="overflow-x:auto"><table><thead><tr><th>Zone</th><th>Floor texture</th><th>World units per tile</th>'
            '<th>Floor output px/texel · X / Z</th><th>Upper output px/texel · X / Z</th></tr></thead><tbody>'
            + ''.join(rows) + '</tbody></table></div></section>')

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    sections=[]
    for zone in ZONES:
        entries = ordered(zone)
        items=[entry_images(e) for e in entries]
        make_texture_sheet(zone,items)
        parts=[f'<section id="{zone}"><h2>{NAMES[zone]}</h2>']
        if zone!="shared":
            stages = view_stages(zone)
            parts.append('<div class="views">'+''.join(figure(label,view_path(zone,v),True) for label,v in stages)+'</div>')
            if zone == "green_hill":
                compare_crops(zone, "green-hill-quiet.png",
                              [[("restored","Original stripes"),("display-current","Quiet turf · current")]],
                              (230, 225, 660, 510))
                parts.append('<p><a href="green-hill-quiet.png">Inspect the turf change at 1:1</a></p>')
            elif view_path(zone, "native-current").is_file():
                filename = f"{zone}-size-crops.png"
                compare_crops(zone, filename, [
                    [("display-current","Current artwork · CRT"), ("native-current","Larger artwork trial · CRT")],
                    [("display-off","Current artwork · effects off"), ("native-off","Larger artwork trial · effects off")],
                ], (445, 220, 865, 520))
                parts.append(f'<p><a href="{filename}">Compare texture sizes at 1:1</a> · '
                             f'<a href="{url(view_path(zone,"native-current"))}">Full-size trial frame</a></p>')
            if zone == "ice_cap" and (OUT / "ice_cap-display-off.png").is_file():
                make_ice_display_comparison()
                parts.append('<p><a href="ice-cap-display-crops.png">Compare the same ice at 1:1 with and without the display effects</a></p>')
        else:
            parts.append('<p>Each pair uses the same example material tint. The original is a solid swatch. The current swatch shows the tint with its detail map.</p>')
        parts.append('<div class="cards">')
        for entry, (name,title,before,after,prior) in zip(entries, items):
            parts.append(f'<article><h3>{escape(title)}</h3><small>{escape(name)}</small><div class="views">')
            first, last = pair_labels(zone, name)
            parts.append(figure(first,before))
            if prior: parts.append(figure("Grass revision" if zone == "green_hill" else "Previous pass",prior))
            parts.append(figure(last,after)+'</div>')
            if zone == "shared":
                neutral = ASSETS / "dreamcast" / "shared" / (name + ".png")
                parts.append(f'<a href="{url(neutral)}">View neutral detail map</a>')
            trial = OUT / "native-size" / entry.get("output", entry["source"])
            if trial.is_file():
                with Image.open(trial) as image:
                    parts.append(f'<p><a href="{url(trial)}">Size trial · {image.width} × {image.height}</a></p>')
            parts.append('</article>')
        sections.append(''.join(parts)+'</div></section>')
    style="""*{box-sizing:border-box}html{scroll-behavior:smooth}body{margin:0;background:#101822;color:#f4f6f8;font:16px system-ui,sans-serif}main{max-width:1550px;margin:auto;padding:1.5rem clamp(.8rem,3vw,3rem)}h1{font-size:clamp(1.8rem,4vw,3.6rem);margin:.2em 0}h2{font-size:2rem;margin:1.2em 0 .35em}h3{margin:0;font-size:1.15rem}p,small,figcaption{color:#bac9d1}nav{display:flex;flex-wrap:wrap;gap:.65rem 1rem;padding:.6rem 0}a{color:#91ddcc}.views{display:flex;gap:.65rem}figure{flex:1;min-width:0;margin:.4em 0}figcaption{font-size:.85rem;margin:.2em 0}img{width:100%;display:block;background:#18212b;object-fit:contain}.game{aspect-ratio:1280/900}.tile{height:clamp(6rem,15vw,14rem)}.cards{margin:1rem 0;display:grid;grid-template-columns:repeat(auto-fit,minmax(min(390px,100%),1fr));gap:.65rem}article{background:#1e2a36;border-radius:8px;padding:.85rem}section{scroll-margin-top:1em}"""
    style += 'table{border-collapse:collapse;text-align:left}td,th{padding:.55rem .8rem;border-bottom:1px solid #405061}th{font-size:.88rem}'
    navigation='<a href="#scale">Texture scale</a>'+''.join(f'<a href="#{z}">{NAMES[z]}</a>' for z in ZONES)
    sections.insert(0, scale_summary())
    html='<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Texture comparison</title><style>'+style+'</style><main><h1>Texture comparison</h1><p>Six zones, 72 texture pairs. Each gameplay row uses one camera position and the same CRT settings. Select an image to inspect its full resolution.</p><nav>'+navigation+'</nav>'+''.join(sections)+'</main></html>'
    (OUT/"index.html").write_text(html,encoding="utf-8")
    # Prioritize the immediate feedback. The gallery retains all full-size frames.
    board=Image.new("RGB",(1536,810),BG)
    d=ImageDraw.Draw(board)
    for row,zone in enumerate(ZONES[:2]):
        y=row*405
        d.text((12,y+5),NAMES[zone],font=font(26,True),fill=TEXT)
        for col,(label,version) in enumerate(view_stages(zone)):
            x=col*512
            d.text((x+12,y+42),label,font=font(20),fill=ACCENT if col==2 else MUTE)
            place(board,view_path(zone,version),(x+6,y+70,500,328))
    board.save(OUT/"green-hill-ice-cap.png")
    board=Image.new("RGB",(1600,3*330),BG)
    d=ImageDraw.Draw(board)
    for i,zone in enumerate(ZONES[:-1]):
        x=(i%2)*800; y=(i//2)*330
        d.text((x+10,y+5),NAMES[zone],font=font(23,True),fill=TEXT)
        stages = (("restored","Original"),("display-current","Quiet turf")) if zone == "green_hill" else (("before","Original"),("after","Current"))
        for j,(version,label) in enumerate(stages):
            left=x+j*397+6
            d.text((left,y+36),label,font=font(16),fill=ACCENT if j else MUTE)
            place(board,view_path(zone,version),(left,y+61,390,260))
    board.save(OUT/"all-gameplay.png")

if __name__=="__main__":
    main()
