"""Arrange selected albedos beside simple repeats, without repainting the artwork."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import json
import sys

ROOT=Path(__file__).resolve().parent
FONT="C:/Windows/Fonts/segoeui.ttf"
BOLD="C:/Windows/Fonts/segoeuib.ttf"

def font(size,bold=False):
    return ImageFont.truetype(BOLD if bold else FONT,size)

def text(d,xy,value,size=22,color="#c7d3e0",bold=False):
    d.text(xy,value,font=font(size,bold),fill=color)

def fitted(d,xy,value,width,size=22,color="#c7d3e0",bold=False):
    while size>16 and d.textlength(value,font=font(size,bold))>width:
        size-=1
    text(d,xy,value,size,color,bold)

def put(canvas,picture,rect):
    x,y,w,h=rect
    display=picture.copy()
    display.thumbnail((w,h),Image.Resampling.LANCZOS)
    canvas.paste(display,(x+(w-display.width)//2,y+(h-display.height)//2))

def make_row(entry):
    tile=Image.open(ROOT/f"{entry['id']}.png").convert("RGB")
    nx,ny=entry["repeat"]
    repeated=Image.new("RGB",(tile.width*nx,tile.height*ny))
    for y in range(ny):
        for x in range(nx):
            repeated.paste(tile,(x*tile.width,y*tile.height))
    repeated.save(ROOT/f"{entry['id']}-repeat.png")
    row=Image.new("RGB",(1500,460),"#151e2b")
    d=ImageDraw.Draw(row)
    text(d,(24,12),f"{entry['id']}  {entry['role']}",27,"#f0f4f8",True)
    fitted(d,(24,48),entry["title"],1040,21,"#a9c0dc")
    text(d,(1240,18),f"{tile.width} × {tile.height}",21,"#9aafc7")
    d.rounded_rectangle((24,86,665,385),10,fill="#202c3b")
    d.rounded_rectangle((685,86,1476,385),10,fill="#202c3b")
    text(d,(40,96),"REFINED ALBEDO",18,"#a2b5cc",True)
    repeat_label=f"REPEAT {nx} × {ny}"
    # Rotate only the board display of long route repeats, never the saved artifact.
    if tile.height>tile.width:
        repeated=repeated.transpose(Image.Transpose.ROTATE_90)
        repeat_label+=" / rotated for display"
    text(d,(701,96),repeat_label,18,"#a2b5cc",True)
    put(row,tile,(40,126,609,247))
    put(row,repeated,(701,126,759,247))
    fitted(d,(24,400),entry["note"],1452,20,"#cbd7e4")
    text(d,(24,431),entry.get("footer","Color only · no generated relief, lighting or emission · approval required before integration"),17,"#8da5bf")
    return row

def main():
    if "--red-structure" in sys.argv:
        manifest=json.loads((ROOT/"red-structures.json").read_text(encoding="utf-8"))
        sheet=Image.new("RGB",(1500,1492),"#101722")
        d=ImageDraw.Draw(sheet)
        text(d,(24,14),"EGG FLEET / MORE RED STRUCTURE",32,"#f0f4f8",True)
        text(d,(24,59),"Gray main deck · red raised structures · blue lower hull",23,"#a9c0dc")
        for offset,entry in enumerate(manifest["materials"]):
            row=make_row(entry)
            row.save(ROOT/f"{entry['id']}-review.png")
            sheet.paste(row,(0,106+offset*462))
        sheet.save(ROOT/"red-structure-review.png")
        print("Composed the three red structural variants and repeats.")
        return
    manifest=json.loads((ROOT/"materials.json").read_text(encoding="utf-8"))
    for page in range(5):
        sheet=Image.new("RGB",(1500,1490),"#101722")
        d=ImageDraw.Draw(sheet)
        text(d,(24,14),"EGG FLEET / SELECTED ALBEDO REVIEW",32,"#f0f4f8",True)
        text(d,(24,59),f"Phase 2 · one refined candidate per selection · sheet {page+1}/5",23,"#a9c0dc")
        for offset,entry in enumerate(manifest["materials"][page*3:page*3+3]):
            row=make_row(entry)
            row.save(ROOT/f"{entry['id']}-review.png")
            sheet.paste(row,(0,106+offset*462))
        sheet.save(ROOT/f"review-sheet-{page+1}.png")
    print("Composed 15 refined/repeat pairs and five review sheets.")

if __name__=="__main__":
    main()
