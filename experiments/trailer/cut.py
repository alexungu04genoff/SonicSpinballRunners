"""Frame-accurate edit. Source shots are rendered in Godot by record.py."""
import io
import json
import math
import os
import xml.etree.ElementTree as ET
from functools import lru_cache
from pathlib import Path

import numpy as np
import resvg_py
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
FONTS = Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts"
W,H = 1600,900
FPS = 30
INK = '#071943'
GOLD = '#ffda32'
ICE = '#50f1ff'
WHITE = '#fffefd'
RED = '#ff3c4c'
HD = Image.Resampling.LANCZOS
BASE = None
# Render the contour trace at twice the largest on-screen size. Keep it
# out of the game's importer and leave assets/ui/runners/title.png intact.
LOGO = Image.open(io.BytesIO(resvg_py.svg_to_bytes(
    svg_path=str(HERE/'art/title.svg'), zoom=4, skip_system_fonts=True))).convert('RGBA')

REVEAL = ['sonic','tails','knuckles','shadow','rouge','eggman','sage','amy']
TINT = {'shadow':'#ff4147','sonic':'#139bff','eggman':'#ff6530','tails':'#ffae22',
        'knuckles':'#fb3e4b','rouge':'#bc77fd','amy':'#ff61b8','sage':'#e4315a'}
def clamp(a,lo=0,hi=1):
    return min(hi,max(lo,a))


def ease(x):
    return 1-(1-clamp(x))**3


def pop(x):
    return 1+2.35*(clamp(x)-1)**3+1.35*(clamp(x)-1)**2


@lru_cache(60)
def font(size,kind='heavy'):
    return ImageFont.truetype(str(FONTS/{'heavy':'seguibli.ttf','plain':'seguibl.ttf','wide':'arialbd.ttf'}[kind]),size)


def put(a,b,x=0,y=0):
    a.paste(b,(round(x),round(y)),b if b.mode=='RGBA' else None)


def resize(a,width):
    return a.resize((round(width),round(width*a.height/a.width)),HD)


def label(im,xy,s,px,fill=WHITE,align='lm',stroke=0,kind='heavy',shade=INK):
    ImageDraw.Draw(im).text(tuple(map(round,xy)),s,font=font(px,kind),fill=fill,anchor=align,
                             stroke_width=stroke,stroke_fill=shade)


def slab(im,x,y,w,h,tint,slope=.23):
    q=h*slope
    ImageDraw.Draw(im).polygon([(x+q,y),(x+w+q,y),(x+w,y+h),(x,y+h)],fill=tint)


def zoom(im,factor,cx=800,cy=450,ax=800,ay=450):
    if factor <= 1.001: return im
    x=clamp(cx-ax/factor,0,W-W/factor)
    y=clamp(cy-ay/factor,0,H-H/factor)
    return im.resize((W,H),Image.Resampling.BICUBIC,box=(x,y,min(W,x+W/factor),min(H,y+H/factor)))


@lru_cache(1)
def field():
    y,x=np.ogrid[:H,:W]
    radial=np.sqrt(((x-780)/1100)**2 + ((y-390)/820)**2)
    s=np.maximum(0,1.05-radial)
    checker=(((x+y*.22)//90+y//90)%2)*np.minimum(.1,radial**3*.25)
    arr=np.stack([6+4*s+30*checker,18+76*s+90*checker,62+157*s+140*checker],axis=2)
    im=Image.fromarray(np.uint8(arr))
    d=ImageDraw.Draw(im)
    for i in range(-9,27):
        for j in range(0,15):
            r=5-j*.31
            x=i*22+5*j
            y=H-j*22
            d.ellipse((x-r,y-r,x+r,y+r),fill='#1351a7')
    return im

@lru_cache(40)
def meta(take):
    return json.loads((BASE/take/'take.json').read_text(encoding='utf-8'))


@lru_cache(1)
def hill_portrait(folder):
    # A callback in the caption area only. The real grid stays at 21 tiles.
    with Image.open(folder/'openhill'/'00058.jpg') as frame:
        return frame.crop((974,0,1374,400)).resize((149,149),HD)


def backdrop_grid(t, count, last, gag=-1):
    im=speedfield(t)
    slot=Image.open(BASE/'grid'/f'{count:02}.png').convert('RGB')
    # The same control positions and exact portraits as the game's 7x3 picker.
    strip=slot.crop((0,209,W,537))
    put(im,strip,0,292)
    d=ImageDraw.Draw(im)
    d.rectangle((0,287,1599,292),ICE)
    d.rectangle((0,620,1599,625),GOLD)
    label(im,(800,172),'CHOOSE YOUR SPINBALLER',81,WHITE,'mm',6)
    if count and last<28:
        name=REVEAL[count-1]
        text={'amy':'AMY ROSE','eggman':'DR. EGGMAN'}.get(name,name.upper())
        w=font(54).getlength(text)+164
        slab(im,800-w/2-9,697,w,92,INK)
        slab(im,800-w/2-15,697,18,92,TINT[name])
        slab(im,800+w/2-10,697,18,92,TINT[name])
        label(im,(800,736),text,54,WHITE,'mm')
    elif last>=28:
        # Keep the actual eight portraits in place for the whole final hold.
        slab(im,446,699,702,88,INK)
        reply="YOU HAD YOUR TURN." if gag>=43 else "WHO'S NEXT?"
        label(im,(799,737),reply,51,GOLD,'mm')
        if 0<=gag<45:
            alt=im.copy()
            slab(alt,443,689,709,111,INK)
            slab(alt,443,689,14,111,GOLD)
            label(alt,(885,737),'GREEN HILL?!',58,WHITE,'mm')
            tile_x=505+round(22*(1-pop((gag+1)/7)))
            tile_y=665
            draw=ImageDraw.Draw(alt)
            draw.rounded_rectangle((tile_x-8,tile_y-8,tile_x+156,tile_y+156),10,fill=GOLD)
            put(alt,hill_portrait(BASE),tile_x,tile_y)
            cursor=tile_x-12-round(6*math.cos(gag*math.tau/11.25))
            draw.polygon([(cursor,740),(cursor-39,715),(cursor-39,765)],GOLD)
            slab(alt,cursor-113,715,81,50,GOLD)
            label(alt,(cursor-64,736),'P1',31,INK,'mm')
            im=Image.blend(im,alt,min(1,(gag+1)/4,(45-gag)/4))
    return im


def character(im,name,t,n,ability=None):
    # The left two thirds retain the actual camera. The right wedge is the
    # project's animated picker portrait, from its own transparent viewport.
    accent=TINT[name]
    # Keep one steady frame for the whole lineup. Only the first and last
    # shots move the panel. This avoids large white and red sweeps per cut.
    slide=round(650*((1-ease((t+1)/8) if name=='sonic' else 0)+
                     (ease((t-n+8)/8) if name=='eggman' else 0)))
    start=1060+slide
    d=ImageDraw.Draw(im)
    top=start+153
    def wedge(offset,tint):
        d.polygon([(top+offset,0),(W,0),(W,H),(start-30+offset,H)],fill=tint)
    wedge(-31,INK)
    wedge(-22,accent)
    wedge(-9,WHITE)
    wedge(0,INK)
    wedge(175,'#0e3274')
    wedge(302,'#154b9d')
    for j in range(5):
        cx=top+80+slide+110*j-26
        base_y=(t*12+113*j)%1270-210
        slab(im,cx-0.21*base_y,base_y,34,204,'#1c5cb1')
    px=1295+slide
    radius=205+9*math.sin(math.pi*t/12)
    d.ellipse((px-radius,415-radius,px+radius,415+radius),fill=accent,outline=WHITE,width=6)
    d.arc((px-228,187,px+228,643),start=205+5*t,end=470+5*t,fill=GOLD,width=6)
    stage=Image.open(BASE/'actors'/f'{name}{int(t*39/(n-1)):03}.png').convert('RGBA')
    size=round((485+15*math.sin(math.pi*t/n))*(.74+.26*pop((t+1)/7) if name=='sonic' else 1))
    rig=resize(stage,size)
    # A thin arcade-style keyline on the portrait, never on the physics ball.
    edge=rig.getchannel('A').filter(ImageFilter.MaxFilter(7))
    im.paste(INK,(px-size//2,414-size//2,px-size//2+size,414-size//2+size),edge)
    put(im,rig,px-size//2,414-size//2)
    s={'amy':'AMY ROSE','eggman':'DR. EGGMAN'}.get(name,name.upper())
    slab(im,1020+slide,670,558,108,accent)
    slab(im,1006+slide,659,560,107,INK)
    label(im,(1300+slide,705),s,65,WHITE,'mm')
    if ability:
        # The team passive stays put across the three cuts. The lower tag
        # changes with the actual runner type and the move on screen.
        strap(im,81,69,'TEAM SONIC   /   +5% SCORE',ICE,36)
        kind={'sonic':'SPEED','tails':'FLIGHT','knuckles':'POWER'}[name]
        strap(im,81,715,ability,accent,48)
        slab(im,96,660,337,55,GOLD)
        label(im,(270,684),kind+'  SPECIAL',32,INK,'mm')
    return im


def warning():
    """Unanimated warning, independent of the game display filter."""
    im=Image.new('RGB',(W,H),'#08162c')
    d=ImageDraw.Draw(im)
    d.polygon([(800,142),(724,269),(876,269)],GOLD)
    d.rounded_rectangle((792,183,808,229),radius=6,fill=INK)
    d.ellipse((792,237,808,253),fill=INK)
    label(im,(800,365),'PHOTOSENSITIVITY WARNING',68,WHITE,'mm',kind='plain')
    d.rectangle((598,448,1002,452),'#416284')
    label(im,(800,551),'Rapid flashes and color changes may trigger',49,WHITE,'mm',kind='wide')
    label(im,(800,620),'seizures in people with photosensitive epilepsy.',49,WHITE,'mm',kind='wide')
    return im


def draft(im,t,choice,events):
    # Reframe the live hand. Read the focused description from the same
    # recording, keeping the other cards' hidden hints out of the picture.
    screen=speedfield(t)
    cards=resize(im.crop((326,384,1276,569)),1382)
    x=(W-cards.width)//2
    put(screen,cards,x,226)
    title='WHAT IF WE PICK CHOCOLA?' if choice=='chocola' else 'A SONIC PINBALL ROGUELITE.'
    label(screen,(800,106),title,72,WHITE,'mm',5)
    hand=next(d for _,kind,d in events if kind=='draft')
    slot=hand.index(choice)
    center=round(x+cards.width*(.175+.325*slot))
    left=center-209
    slab(screen,left,495,423,10,GOLD)
    ImageDraw.Draw(screen).polygon([(center-21,501),(center,520),(center+21,501)],GOLD)
    slab(screen,120,536,1325,210,INK,.12)
    slab(screen,120,536,13,210,ICE,.12)
    if choice=='froggy':
        # Keep the second half of the joke and Big's playable slot a surprise.
        label(screen,(800,632),'PICK A FROG.',95,GOLD,'mm')
    else:
        label(screen,(800,582),choice.upper(),43,GOLD,'mm')
        event='alternate' if choice=='omochao' else 'offer'
        text=next(d for _,kind,d in events if kind==event)
        lines=text.replace(' on your next bumper.', '\non your next bumper.').splitlines()
        for i,line in enumerate(lines):
            label(screen,(800,676+(i-(len(lines)-1)/2)*51),line,38,WHITE,'mm',kind='wide')
    footer='RUN 2   /   SAME HAND' if choice=='chocola' else 'DRAFT A BUDDY   /   5 OPEN SLOTS'
    label(screen,(800,807),footer,38,WHITE,'mm',4)
    return screen


@lru_cache(1)
def chocola_icon(folder):
    with Image.open(folder/'00165.jpg') as frame:
        return frame.crop((435,392,541,498)).resize((112,112),HD)


def bumper_score(im,take,ready,awards,chain):
    """Editorial tally of Chocola's contributions, separate from the HUD."""
    if chain>=4: strap(im,87,490,f'×{chain}  COMBO',GOLD,48)
    accent=ICE if ready else GOLD
    slab(im,64,589,472,159,INK,.12)
    slab(im,64,589,11,159,accent,.12)
    put(im,chocola_icon(BASE/take),103,612)
    label(im,(234,625),'CHOCOLA',32,WHITE)
    if not awards or ready:
        label(im,(234,688),'HIT A BUMPER!' if ready else 'GET A RING!',38,accent)
    else:
        label(im,(234,686),f'+{sum(awards)} TOTAL',43,GOLD)
    # Keep earlier rewards visible when the next Ring arms the next hit.
    for i,points in enumerate(awards):
        x=551+i*103
        slab(im,x,662,94,68,INK)
        slab(im,x,658,94,64,GOLD)
        label(im,(x+52,685),f'+{points}',36,INK,'mm')


def speedfield(f):
    im=field().copy()
    d=ImageDraw.Draw(im)
    for i in range(36):
        y=(i*167+74)%1090
        x=(f*(19+i%7*4)+i*367)%2600-710
        l=100+76*(i%7)
        thick=1+i%5
        d.polygon([(x,y),(x+l,y-l*.15),(x+l-22,y-l*.15+thick)],['#156cde','#1f79dd','#2899fd','#09347a'][i%4])
    for y,c,th in [(836,'#072767',121),(875,'#1072d6',11),(907,ICE,4),(140,'#0c55bd',43),(120,'#0980e1',6)]:
        d.polygon([(0,y),(W,y-175),(W,y-175+th),(0,y+th)],c)
    return im


def flare(im,x,y,r):
    if r<1: return
    d=ImageDraw.Draw(im)
    for angle in [0,math.pi*.25]:
        pts=[]
        for i in range(8):
            a=angle+math.pi*i*.25
            radius=r*(.48 if angle else 1)*(.14 if i%2 else 1)
            pts.append((x+radius*math.cos(a),y+radius*math.sin(a)))
        d.polygon(pts,WHITE)


@lru_cache(1)
def title_top():
    """Render the top word and comet from the same outlined logo."""
    root=ET.parse(HERE/'art/title.svg').getroot()
    href='{http://www.w3.org/1999/xlink}href'
    for node in root.iter():
        if node.get('id') in ('runners','spinball'):
            node[:] = []
        if node.get(href) in ('#runners','#spinball'):
            node.set('display','none')
    for child in list(root[-1]):
        if child.tag.endswith('path') and child.get('fill') in ('#081e55','#d9ffff'):
            root[-1].remove(child)
    svg=ET.tostring(root,encoding='unicode')
    a=Image.open(io.BytesIO(resvg_py.svg_to_bytes(
        svg_string=svg, zoom=4, skip_system_fonts=True))).convert('RGBA')
    return a.crop((0,0,a.width,a.getbbox()[3]))


def opening(t):
    # Two accents in the recording, followed by the four-count over play.
    # Lift the first line into its final position before the rest lands.
    im=speedfield(2*t)
    d=ImageDraw.Draw(im)
    for start in (2,25):
        age=t-start
        if not 0<=age<15: continue
        for i,col in enumerate((GOLD,ICE,'#2380e0')):
            r=114+age*71-i*53
            if r>15:
                d.ellipse((800-r,450-r,800+r,450+r),outline=col,width=max(2,20-age))
        for i in range(34):
            a=i*math.tau/34
            r=195+age*46+i%5*44
            q=r+92+(i%4)*64
            dx,dy=math.cos(a)*1.6,math.sin(a)
            d.polygon([(800+dx*r,450+dy*r),(800+dx*q-dy*7,450+dy*q+dx*4),
                       (800+dx*q+dy*7,450+dy*q-dx*4)],fill=('#196ede','#339dfa','#1254ad')[i%3])
    if t<25:
        fly=ease((t+1)/4)
        lift=ease((t-19)/6)
        w=round(1140+132*(1-ease((t-3)/6))+54*lift+2*min(t,19))
        part=resize(title_top(),w)
        x=800-part.width/2-1060*(1-fly)
        y=451-part.height/2-(w*LOGO.height/LOGO.width-part.height)*.5*lift
        put(im,part,x,y)
        flare(im,x+.89*w,y+.40*part.height,73*clamp(1-abs(t-9)/6))
    else:
        w=round(1130+161*(1-ease((t-25)/6))+3*(t-25))
        logo=resize(LOGO,w)
        x,y=800-logo.width*.5,446-logo.height*.5
        put(im,logo,x,y)
        flare(im,x+.18*w,y+logo.height*.78,68*clamp(1-abs(t-34)/6))
    if t<3: im=Image.blend(Image.new('RGB',(W,H),INK),im,(t+1)/3)
    return im


def end_card(t):
    im=speedfield(t)
    y=376
    for i in range(3):
        rad=round((t-3*i+2)*32)
        if rad<6 or rad>1140: continue
        x=800
        ImageDraw.Draw(im).ellipse((x-rad,y-rad,x+rad,y+rad),outline=[ICE,GOLD,'#2184ff'][i],width=max(2,round(34-rad/37)))
    scale=pop((t+1)/13)
    w=1100*scale+115*ease(t/246)
    logo=resize(LOGO,w)
    x=800-logo.width*.5-850*(1-ease((t+1)/9))
    top=y-logo.height/2
    put(im,logo,x,top)
    for k,j in [(0,18),(1,26)]:
        r=clamp(1-abs(t-j)/7)
        flare(im,x+logo.width*(.87 if k==0 else .18),top+logo.height*(.21 if k==0 else .78),r*59)
    flare(im,x+logo.width*.855,top+logo.height*.24,49*clamp(1-abs(t-90)/9))
    z=ease((t-12)/9)
    x=800+1400*(1-z)
    slab(im,x-273,726,530,80,INK)
    slab(im,x-273,726,13,80,GOLD)
    slab(im,x+244,726,13,80,GOLD)
    label(im,(x,760),'IN DEVELOPMENT',47,WHITE,'mm')
    return im


def count_in(im,word,t):
    # Sit over the checkerboard margin, away from contact with the flipper.
    go=word=='GO!'
    scale=1+.22*(1-ease(t/5))
    x=200 if go else 189
    y=591
    size=round((142 if go else 162)*scale)
    label(im,(x-6,y+9),word,size,'#104eb6','mm',11)
    label(im,(x,y),word,size,GOLD if go else WHITE,'mm',8)
    for i in range(3):
        slab(im,112+i*48,684,39,9,GOLD if go or i<int(word) else INK)


def sage_intro(im,t,second,end):
    # The reveal stays in the margin. The continuous character animation
    # and its own dissolve occupy the centre of the frame.
    out=ease((t-end+7)/7)
    x=55-650*(1-ease((t+1)/8)+out)
    d=ImageDraw.Draw(im)
    for i in range(17):
        y=438+(i*79)%348
        w=8+(i*11)%23
        start=x+(i*107)%475+round(t*(1.9 if i%2 else -.8))
        d.rectangle((start,y,start+w*2,y+w),fill=('#cf4662','#50d2e8','#5f558e')[i%3])
    slab(im,x+7,501,456,159,'#963d62')
    slab(im,x,492,456,159,'#110f2b')
    slab(im,x+7,492,10,159,'#fa557d')
    for dx,dy,col in [(-6,4,'#e8446a'),(5,-3,'#40bbe4'),(0,0,WHITE)]:
        label(im,(x+254+dx,559+dy),'SAGE',151,col,'mm')
    if t>=second-3:
        left=x+126-560*(1-ease((t-second+4)/4))
        slab(im,left-7,661,323,77,'#13122e')
        slab(im,left,654,323,77,'#ff738c')
        label(im,(left+170,687),'IS HERE!',61,'#110f2b','mm')


def strap(im,x,y,text,accent=GOLD,px=40):
    width=font(px).getlength(text)+66
    slab(im,x-30,y+7,width+26,px+32,accent)
    slab(im,x-17,y,width+5,px+32,INK)
    label(im,(x+width*.5-5,y+px*.5+12),text,px,WHITE,'mm')


def small_tag(im,text,number=None):
    if number is not None: text=number+'   /   '+text
    w=font(31).getlength(text)+67
    slab(im,W-w-60,768,w,61,INK)
    slab(im,W-w-60,768,11,61,ICE)
    label(im,(W-83,795),text,31,WHITE,'rm')
