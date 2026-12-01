"""Place the twelve voted albedos beside repeats at the same viewing scale."""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
CHOICES = HERE.parent / "emerald_coast_texture_choices"
NAMES = ["Shell sand", "Rope-bound timber curb", "Split limestone and lichen",
         "Limestone coping", "Upper-floor salt grass", "White-banded teak",
         "Cross-laid pier boards", "Hawser on timber", "Striped beach hut",
         "Offshore glints", "Feathered palm", "Trade-wind cumulus"]
STRIPS = {2, 4, 6, 8, 9, 12}
IDS = list(json.loads((CHOICES / "selections.json").read_text())["selected"].values())

def font(size, bold=False):
    return ImageFont.truetype("C:/Windows/Fonts/segoeui" + ("b" if bold else "") + ".ttf", size)

def sheet(start):
    board = Image.new("RGB", (1160, 1040), "#f4f1e7")
    draw = ImageDraw.Draw(board)
    draw.rectangle((0, 0, 1160, 74), fill="#163f41")
    draw.text((24, 10), "Emerald Coast", font=font(36, True), fill="#f4f1e7")
    draw.text((1134, 24), "Selected albedos", anchor="ra", font=font(20), fill="#c0dbcb")
    draw.text((354, 83), "Single tile", font=font(17, True), fill="#345653")
    draw.text((601, 83), "Repeated", font=font(17, True), fill="#345653")
    for row in range(6):
        role = start+row
        key = IDS[role-1]
        y = 117+row*153
        draw.line((24,y,1135,y),fill="#c6cfc3")
        draw.text((24,y+16), key, font=font(25, True), fill="#187575")
        draw.text((24,y+54), NAMES[role-1], font=font(21, True), fill="#1a3434")
        im = Image.open(HERE / "swatches" / (key+".png")).convert("RGB")
        draw.text((24,y+92), f"{im.width} × {im.height}", font=font(16), fill="#4a6966")
        if role in STRIPS:
            scale = min(200/im.width,114/im.height)
            across, down = 3, 1
        else:
            scale = min(108/im.width,68/im.height)
            across, down = 5, 2
        w,h = round(im.width*scale),round(im.height*scale)
        tile=im.resize((w,h),Image.Resampling.LANCZOS)
        board.paste(tile,(354,y+(149-h)//2))
        for j in range(down):
            for i in range(across):
                x=601+i*w
                if x>=1135: continue
                board.paste(tile.crop((0,0,min(w,1135-x),h)),(x,y+(149-down*h)//2+j*h))
    board.save(HERE / f"selected-{start:02}-{start+5:02}.png")

if __name__ == "__main__":
    sheet(1)
    sheet(7)
