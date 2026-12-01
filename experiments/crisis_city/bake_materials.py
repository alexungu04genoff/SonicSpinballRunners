"""Bake original Crisis City artwork and aligned linear material maps.

Run with Pillow and NumPy from any directory. The height field describes
fractures and construction joints only. Road paint changes color and roughness.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
DEST = ROOT / "assets/textures/crisis_city"
N = 512


class Tile:
    def __init__(self, base, roughness, metal=0, height=N):
        self.color = Image.new("RGB", (N, height), base)
        self.depth = Image.new("L", self.color.size, 128)
        self.response = Image.new("RGB", self.color.size, (roughness, metal, 0))

    def polygon(self, points, color, depth=None, response=None):
        ImageDraw.Draw(self.color).polygon(points, fill=color)
        if depth is not None:
            ImageDraw.Draw(self.depth).polygon(points, fill=depth)
        if response is not None:
            ImageDraw.Draw(self.response).polygon(points, fill=response)

    def rect(self, xy, color, depth=None, response=None):
        x, y, u, v = xy
        self.polygon([(x,y),(u,y),(u,v),(x,v)], color, depth, response)

    def crack(self, points, width=5, stone=False):
        for offset in (-N, 0, N):
            path = [(x+offset,y) for x,y in points]
            color = ImageDraw.Draw(self.color)
            color.line([(x+2,y+2) for x,y in path],
                       fill="#98918a" if stone else "#666668", width=width+2)
            color.line(path, fill="#454445" if stone else "#343437", width=width)
            ImageDraw.Draw(self.depth).line(path, fill=82, width=width+1)

    def save(self, name):
        # Periodic coarse aggregate gives surfaces body without pixel grit.
        y, x = np.indices((self.color.height, N))
        tau = 2*np.pi
        grain = (1.3*np.sin(tau*(3*x/N + 2*y/self.color.height)) +
                 0.9*np.cos(tau*(7*x/N - 4*y/self.color.height)))
        rgb = np.asarray(self.color).astype(float) + grain[:,:,None]
        Image.fromarray(rgb.clip(0,255).astype('uint8')).save(DEST / f"{name}.png")
        h = np.asarray(self.depth.filter(ImageFilter.GaussianBlur(1.25)), dtype=float)/255
        dx = (np.roll(h,-1,1)-np.roll(h,1,1))*3
        dy = (np.roll(h,-1,0)-np.roll(h,1,0))*3
        normal = np.stack((-dx,dy,np.ones_like(h)),axis=2)
        normal /= np.linalg.norm(normal,axis=2,keepdims=True)
        Image.fromarray(np.uint8((normal*.5+.5)*255)).save(DEST / f"{name}_normal.png")
        # Store a reflected-fire mask beside roughness and metal. The diffuse
        # asphalt and its painted markings stay neutral when lit from the cool side.
        response = np.asarray(self.response).copy()
        u, v = x/N, y/self.color.height
        def pool(cx, cy, wx, wy):
            dx = np.mod(u-cx+.5,1.0)-.5
            dy = np.mod(v-cy+.5,1.0)-.5
            return np.exp(-2*((dx/wx)**2+(dy/wy)**2))
        if name == "avenue":
            bounce = .054*pool(.16,.66,.28,.36)+.026*pool(.92,.10,.26,.38)
        elif name == "roof":
            bounce = .08*pool(.77,.61,.25,.40)
        elif name == "viaduct":
            bounce = .11*(np.exp(-u*19)+np.exp((u-1)*19))*(.25+.75*pool(.5,.4,2,.48))
        elif name == "abutment":
            bounce = .16*pool(.53,.13,.33,.68)
        elif name in ("curb","guard"):
            bounce = .18*pool(.25,.5,.28,.7)
        else:
            bounce = np.zeros_like(u)
        response[:,:,2] = np.maximum(response[:,:,2],np.uint8(bounce*255))
        Image.fromarray(response).save(DEST / f"{name}_response.png")


def roads():
    asphalt = Tile("#494a4d", 227)
    asphalt.polygon([(0,50),(89,73),(134,137),(108,170),(0,154)], "#505054")
    asphalt.polygon([(286,353),(328,306),(422,319),(456,410),(391,437)], "#454649")
    # Two pieces of the same worn marking; keep the lane spacing generous.
    asphalt.polygon([(248,70),(256,70),(256,150),(253,161),(248,159)], "#a4a295",response=(195,0,0))
    asphalt.rect((248,175,256,199),"#90918a",response=(202,0,0))
    # Spalled repair with a sunken corner and the chipped ends of a second marking.
    asphalt.polygon([(34,294),(132,274),(170,306),(160,361),(92,371),(43,340)], "#414449",116)
    asphalt.polygon([(34,294),(75,287),(65,298),(87,306),(57,315)], "#595957",121)
    asphalt.polygon([(134,276),(172,304),(163,329),(155,310)], "#66645e",120)
    asphalt.polygon([(248,351),(255,347),(255,402),(250,409),(248,397)], "#8d8c83",response=(199,0,0))
    asphalt.polygon([(247,418),(254,411),(255,430),(249,433)], "#8d8c83",response=(199,0,0))
    asphalt.crack([(41,340),(18,356),(-1,354)],3)
    asphalt.crack([(-17,42),(38,64),(64,93),(98,100),(123,140),(163,146),(187,175)],4)
    asphalt.crack([(98,100),(94,77),(78,62)],2)
    asphalt.crack([(335,463),(361,432),(384,438),(407,406),(454,394)],3)
    asphalt.save("avenue")
    roof = Tile("#636467",217)
    roof.rect((0,0,511,4),"#42454b",105)
    roof.rect((0,254,511,258),"#48494b",107)
    for x,y in [(86,0),(372,258)]:
        roof.rect((x,y,x+4,y+253),"#494b50",102)
    roof.crack([(373,311),(346,334),(339,357),(292,381),(265,383)],4)
    roof.rect((104,31,161,39),"#959186")
    roof.save("roof")
    deck = Tile("#55595d",215)
    for x in [16,488]:
        deck.rect((x,0,x+6,511),"#a89a70",response=(192,0,0))
    deck.rect((0,384,511,390),"#393c40",88)
    deck.rect((0,391,511,395),"#727473",133)
    deck.crack([(15,228),(46,219),(76,236),(102,222),(136,225)],4)
    deck.save("viaduct")


def concrete():
    wall = Tile("#878580",229,height=160)
    wall.rect((0,112,511,159),"#706f70")
    wall.rect((80,0,84,159),"#56585b",84)
    wall.rect((86,0,89,159),"#aaa8a1",134)
    wall.polygon([(235,0),(305,0),(284,23),(295,31),(269,53),(250,39)],"#626263",89)
    for x in (259,272,285):
        wall.rect((x,0,x+3,24),"#765849",106,(183,90,0))
    wall.crack([(251,38),(236,59),(236,79),(210,94),(202,112)],5,True)
    wall.crack([(236,79),(259,82),(272,96)],3,True)
    # Fire inside a missing panel shows between surviving steel ties.
    wall.polygon([(244,7),(295,4),(278,19),(286,26),(268,44),(251,33)],"#302625",73)
    wall.polygon([(249,15),(263,22),(277,11),(269,29),(278,26),(266,39),(256,34)],"#cc542a",73,(230,0,168))
    wall.rect((259,8,262,36),"#51403a",110,(173,100,0))
    wall.save("abutment")
    curb = Tile("#999991",224,height=96)
    curb.rect((0,62,511,95),"#747578",119)
    curb.rect((0,5,511,12),"#bab7aa",133)
    for x in (42,279):
        curb.polygon([(x,0),(x+6,0),(x+3,39),(x+9,60),(x+6,95),(x,95),(x+3,59),(x-2,41)],"#505258",86)
    curb.polygon([(195,0),(243,0),(232,14),(217,19)],"#696a6b",106)
    curb.rect((85,29,143,45),"#b9a15d",response=(181,0,0))
    curb.rect((89,30,138,39),"#b77642",response=(172,5,72))
    curb.save("curb")
    guard = Tile("#697478",153,168,height=96)
    for y,c,h in [(8,"#a4a8a2",148),(24,"#414e55",108),(52,"#8a9495",144),(78,"#485558",114)]:
        guard.rect((0,y,511,y+6),c,h)
    guard.rect((71,0,78,95),"#555d60",105)
    for y in (18,63):
        guard.rect((82,y,89,y+6),"#a3aaa6",148)
    guard.rect((284,31,346,45),"#b48245",response=(163,23,0))
    guard.rect((289,31,340,36),"#be7943",response=(153,12,81))
    guard.save("guard")


def facade():
    tower = Tile("#565a61",216)
    for row in range(4):
        for col in range(4):
            x,y=col*128,row*128
            shade=["#49565e","#526670","#586a70","#39464f"][(row*3+col)%4]
            tower.rect((x+10,y+9,x+116,y+88),shade,104,(72,70,0))
            tower.polygon([(x+12,y+11),(x+92,y+11),(x+27,y+81),(x+12,y+81)],"#65777d",response=(82,70,0))
            tower.rect((x,y+97,x+127,y+106),"#858381",145)
    for x,y in ((128,128),(256,256),(384,128)):
        tower.polygon([(x+10,y+16),(x+48,y+31),(x+63,y+15),(x+79,y+46),(x+114,y+29),(x+114,y+88),(x+10,y+88)],"#292e36",72,(233,0,0))
    tower.save("curtain_wall")


def fire_district():
    """Lit office bays and a lower street grid, seen between the flyovers."""
    facade = Image.open(DEST / "curtain_wall.png").convert("RGB")
    emission = Image.new("RGB",facade.size)
    front, light = ImageDraw.Draw(facade), ImageDraw.Draw(emission)
    for col,row in [(0,1),(1,1),(2,1),(3,2),(0,3)]:
        x,y = col*128,row*128
        rect = (x+10,y+9,x+116,y+88)
        front.rectangle(rect,fill="#592e28")
        light.rectangle(rect,fill="#541307")
        for shift in [0,42]:
            hot = [(x+12+shift,y+88),(x+18+shift,y+65),(x+29+shift,y+71),
                   (x+36+shift,y+30),(x+51+shift,y+52),(x+58+shift,y+88)]
            front.polygon(hot,fill="#e87039")
            light.polygon(hot,fill="#ff6523")
        front.rectangle((x+57,y+9,x+62,y+88),fill="#363b40")
        light.rectangle((x+57,y+9,x+62,y+88),fill="black")
    facade.save(DEST / "burning_offices.png")
    emission.save(DEST / "office_fire.png")

    # Warm shafts between charred offices sit below the main roads. Include roof
    # parapets, ducts and concrete slab outlines to retain the city's structure.
    streets = Image.new("RGB",(512,512),"#51403e")
    glow = Image.new("RGB",(512,512))
    d,e = ImageDraw.Draw(streets),ImageDraw.Draw(glow)
    for x,y,w,h in [(12,8,162,100),(210,6,104,144),(364,16,131,117),
                    (7,174,89,158),(119,154,192,87),(354,173,140,159),
                    (122,273,190,75),(14,385,146,111),(206,391,119,107),(367,378,139,125)]:
        d.rectangle((x-5,y-4,x+w+4,y+h+4),fill="#352c32")
        d.rectangle((x,y,x+w,y+h),fill="#72635e")
        d.rectangle((x+5,y+5,x+w-5,y+h-5),fill="#504e52")
        d.rectangle((x+13,y+12,x+w*.63,y+h*.54),fill="#393f46")
        d.rectangle((x+16,y+14,x+w*.61,y+17),fill="#807772")
        if (x+y)%3:
            # A sheared skylight opens into two charred storeys below.
            pts=[(x+w*.13,y+h*.65),(x+w*.63,y+h*.65),(x+w*.79,y+h*.55),
                 (x+w*.76,y+h*.85),(x+w*.13,y+h*.85)]
            d.polygon(pts,fill="#884e3a")
            e.polygon(pts,fill="#893114")
            for fraction in (.29,.48,.68):
                xx=x+w*fraction
                d.rectangle((xx,y+h*.59,xx+4,y+h*.87),fill="#4a4243")
                e.rectangle((xx,y+h*.59,xx+4,y+h*.87),fill="#100907")
    for x in range(0,512,45):
        d.rectangle((x,358,x+19,360),fill="#a29c8c")
    streets.save(DEST / "lower_blocks.png")
    glow.save(DEST / "lower_blocks_fire.png")


def smoke_sky():
    # A seamless equirectangular cloud bank for the existing procedural sky.
    yy,xx=np.indices((256,512))
    u=xx/512*2*np.pi
    v=yy/256
    base=.455+.052*np.sin(2*u+.4)+.023*np.cos(5*u)+.014*np.sin(9*u)
    waves=(.55+.26*np.sin(3*u+v*15)+.15*np.cos(7*u-v*22))
    broad=np.exp(-((v-base)/.032)**2)*waves
    high=np.exp(-((v-base+.100-.022*np.sin(u))/.052)**2)*(.51+.30*np.cos(2*u))
    weight=np.clip(broad+high,0,1)
    rgba=np.zeros((256,512,4),dtype='uint8')
    rgba[:,:,:3]=[84,60,67]
    rgba[:,:,3]=(weight*196).astype('uint8')
    Image.fromarray(rgba).save(DEST / "smoke_bank.png")


def signage():
    from PIL import ImageFont
    board = Image.new("RGB",(512,172),"#295356")
    d = ImageDraw.Draw(board)
    d.rectangle((3,3,508,168),outline="#d4c9a7",width=5)
    bold = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf",48)
    small = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf",24)
    d.rounded_rectangle((24,23,100,94),9,fill="#9a6342")
    d.text((34,20),"06",font=bold,fill="#f3d9aa")
    d.text((114,18),"SOLEANNA",font=bold,fill="#ded8bd")
    d.text((118,79),"CENTRAL EXPRESSWAY",font=small,fill="#c9ceba")
    d.polygon([(394,120),(442,72),(422,66),(482,48),(473,114),(458,94),(414,139)], fill="#e1d8b8")
    d.rectangle((22,123,340,131),fill="#87a19a")
    d.polygon([(0,141),(38,130),(65,138),(101,121),(86,143),(60,161),(0,171)],fill="#4c4645")
    board.save(DEST / "expressway_sign.png")



if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    roads()
    concrete()
    facade()
    signage()
    fire_district()
    smoke_sky()
