"""Draw the orbital laboratory's original tiles in a 256-unit design grid.

Color, stamped depth and surface response are separate plates. Paint stencils
only affect color. Response channels carry roughness, exposed metal and light.
"""
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(__file__).resolve().parents[2] / "assets/textures/crazy_gadget"
SIZE = 256
PAINT = (174, 0, 0)
ALLOY = (142, 128, 0)
GASKET = (220, 0, 0)
DIODE = (126, 0, 130)


class Plate:
    def __init__(self, base="#26323c"):
        self.rgb = Image.new("RGB", (SIZE, SIZE), base)
        self.depth = Image.new("L", (SIZE, SIZE), 70)
        self.response = Image.new("RGB", (SIZE, SIZE), GASKET)

    def cut(self, points, color, height=None, response=None):
        for img, ink in ((self.rgb, color), (self.depth, height), (self.response, response)):
            if ink is not None:
                ImageDraw.Draw(img).polygon(points, fill=ink)

    def panel(self, x, y, w, h, corner, color, height=152, response=PAINT):
        c = corner
        self.cut([(x+c,y),(x+w-c,y),(x+w,y+c),(x+w,y+h-c),(x+w-c,y+h),
                  (x+c,y+h),(x,y+h-c),(x,y+c)], color, height, response)

    def line(self, pts, color, width=2):
        ImageDraw.Draw(self.rgb).line(pts, fill=color, width=width)

    def slot(self, x, y, w, color, light=False):
        self.panel(x,y,w,7,2,"#29343c",100,GASKET)
        self.panel(x+2,y+2,w-4,2,0,color,105,DIODE if light else ALLOY)

    def save(self, name):
        z = np.asarray(self.depth.filter(ImageFilter.GaussianBlur(1.15)), dtype=float)/255
        dx = (np.roll(z,-1,1)-np.roll(z,1,1))*1.65
        dy = (np.roll(z,-1,0)-np.roll(z,1,0))*1.65
        normal = np.stack((-dx,dy,np.ones_like(z)),axis=-1)
        normal /= np.linalg.norm(normal,axis=-1,keepdims=True)
        rgb = np.asarray(self.rgb,dtype=float)
        # Enamel and brushed alloy share a very broad reflection, never grain.
        y,x = np.mgrid[:SIZE,:SIZE]
        brushing = 1.4*np.sin(y*np.pi/32)+1.2*np.cos((x+y)*np.pi/128)
        illumination = np.clip((-dx-dy)*19,-12,12) + brushing
        Image.fromarray(np.uint8(np.clip(rgb+illumination[:,:,None],0,255))).save(OUT/(name+".png"))
        Image.fromarray(np.uint8(np.round((normal*.5+.5)*255))).save(OUT/(name+"_normal.png"))
        self.response.save(OUT/(name+"_response.png"))


def deck(upper=False):
    p = Plate("#456354" if upper else "#405b50")
    for row in range(2):
        offset = 48 if row else 0
        for start in [-256,0,256]:
            x,y = start+offset,row*128
            p.panel(x+2,y+2,252,124,6,"#a4b9ab" if upper else "#769383",145,ALLOY)
            p.panel(x+5,y+5,246,118,4,"#9db5a8" if upper else "#769788",159,PAINT)
            # Etched dog-leg and a quiet L-shaped registration mark.
            p.line([(x+7,y+87),(x+40,y+87),(x+57,y+104),(x+105,y+104)],"#7f9b8e" if upper else "#638373",4)
            p.line([(x+208,y+12),(x+229,y+12),(x+242,y+25)],"#bed0c2" if upper else "#97aea0",2)
            # Fine, asymmetric paired tracks suggest the machined traces in the
            # laboratory sheet. They occupy just one corner of each panel.
            trace = "#829d8b" if upper else "#678778"
            p.line([(x+147,y+11),(x+174,y+11),(x+191,y+28),(x+224,y+28)],trace,4)
            p.line([(x+163,y+18),(x+172,y+18),(x+189,y+35),(x+203,y+35)],trace,2)
            p.slot(x+18,y+14,21,"#b6f3b4" if upper else "#9acaa9",upper)
            if row:
                p.line([(x+215,y+107),(x+222,y+100),(x+232,y+100)],"#b2c8b7" if upper else "#93ac9a",3)
            elif not upper:
                # The repeating service cover carries one dark perforated corner.
                p.panel(x+174,y+83,62,20,5,"#5b7466",123,ALLOY)
                for r in range(2):
                    for col in range(7):
                        hx,hy=x+181+col*7+r*3,y+86+r*7
                        p.cut([(hx,hy+2),(hx+2,hy),(hx+4,hy),(hx+6,hy+2),
                               (hx+4,hy+5),(hx+2,hy+5)],"#3f5e50",102,GASKET)
            if upper:
                p.cut([(x+130,y+118),(x+147,y+101),(x+202,y+101),(x+213,y+90),
                       (x+219,y+90),(x+202,y+110),(x+153,y+110),(x+145,y+118)],"#749983")
    p.save("upper" if upper else "deck")


def trim(name, base, inset):
    p=Plate("#333d4b")
    p.panel(-10,6,276,244,0,base,148)
    p.panel(-8,37,272,174,0,"#64796d",157,ALLOY)
    p.panel(3,53,250,141,16,inset,169)
    p.line([(12,147),(60,147),(79,128),(150,128)],base,9)
    p.panel(184,75,47,26,6,"#303a43",115,GASKET)
    p.panel(192,82,28,10,2,"#c4f6c0",121,DIODE)
    p.save(name)


def bulkhead():
    p=Plate("#203e32")
    p.panel(3,3,250,250,12,"#849d8b",149,ALLOY)
    p.panel(10,12,236,231,9,"#587868")
    p.cut([(17,27),(119,27),(145,53),(222,53),(236,67),(236,88),(145,88),(119,63),(17,63)],"#a0b7a5",163,ALLOY)
    p.panel(16,96,225,109,8,"#263e32",95,GASKET)
    # Red-orange inspection glazing under graphite mullions, beside a dark vent.
    p.panel(24,105,129,89,3,"#a33823",112)
    p.cut([(25,164),(151,133),(151,191),(25,191)],"#db552c",112,PAINT)
    p.cut([(25,171),(151,148),(151,156),(25,178)],"#ea7237")
    for x in (24,87):
        p.cut([(x,109),(x+8,109),(x+63,181),(x+63,193),(x+54,193),(x,122)],"#263e32",148,GASKET)
    p.panel(84,101,8,97,0,"#3d5146",154,ALLOY)
    for x in range(169,230,18):
        p.cut([(x,109),(x+9,109),(x+2,190),(x-7,190)],"#7b9180",146,ALLOY)
    p.slot(167,217,55,"#a5e9ad",True)
    p.save("bulkhead")


def tread():
    p=Plate("#253b32")
    p.panel(2,2,252,252,5,"#628775")
    for x in [14,202]:
        p.panel(x,0,40,255,0,"#354a42",124,GASKET)
        p.panel(x+5,20,30,172,3,"#b9402a",139)
        p.line([(x+9,25),(x+9,171)],"#eb6743",4)
        for y in [201,217,233]:
            p.panel(x+5,y,30,6,0,"#819a87",146,ALLOY)
    for y in range(8,256,64):
        p.panel(60,y,136,54,4,"#91aa99",154,ALLOY)
        p.line([(69,y+39),(153,y+39),(163,y+29),(185,y+29)],"#6e8d7e",3)
    p.save("tread")


def module():
    # Neutral enamel receives one semantic color per module in the material.
    p=Plate("#86939d")
    p.panel(5,5,246,246,13,"#e3e7e8")
    p.panel(15,15,226,226,14,"#d4d8dc",155)
    p.line([(24,164),(55,164),(80,188),(166,188),(194,216),(228,216)],"#b4bac2",5)
    p.line([(24,155),(58,155),(80,177),(137,177)],"#edf0ec",2)
    for x,y in [(27,28),(205,28),(27,214)]:
        p.panel(x,y,22,6,2,"#abb2b7",126,ALLOY)
    p.save("module")


if __name__ == "__main__":
    OUT.mkdir(parents=True,exist_ok=True)
    deck()
    deck(True)
    trim("sill","#2e5a44","#77ab7c")
    trim("ledge","#73362c","#cd5039")
    trim("guard","#294737","#8dc49b")
    bulkhead()
    tread()
    module()
