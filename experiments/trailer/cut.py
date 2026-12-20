"""Frame-accurate edit. Source shots are rendered in Godot by record.py."""
import io
import json
import math
import os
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
ZONES = json.loads((PROJECT/'scripts/themes/theme_roster.gd').read_text(encoding="utf-8").split('const NAMES := ')[1].splitlines()[0])

REVEAL = ['sonic','tails','knuckles','shadow','rouge','eggman','sage','amy']
TINT = {'shadow':'#ff4147','sonic':'#139bff','eggman':'#ff6530','tails':'#ffae22',
        'knuckles':'#fb3e4b','rouge':'#bc77fd','amy':'#ff61b8','sage':'#e4315a'}
def clamp(a,lo=0,hi=1):
    return min(hi,max(lo,a))


def ease(x):
    return 1-(1-clamp(x))**3


def pop(x):
    return 1+2.35*(clamp(x)-1)**3+1.35*(clamp(x)-1)**2


def zone(i):
    return 'gh' if not i else 'z'+str(i)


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


def backdrop_grid(t, count, last):
    im=speedfield(t)
    slot=Image.open(BASE/'grid'/f'{count:02}.png').convert('RGB')
    # The same control positions and exact portraits as the game's 7x3 picker.
    strip=slot.crop((0,209,W,537))
    put(im,strip,0,292)
    d=ImageDraw.Draw(im)
    d.rectangle((0,287,1599,292),ICE)
    d.rectangle((0,620,1599,625),GOLD)
    label(im,(800,172),'CHOOSE YOUR RUNNER',87,WHITE,'mm',6)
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
        label(im,(799,737),"WHO'S NEXT?",51,GOLD,'mm')
    return im


def character(im,name,t,n,ability=None):
    # The left two thirds retain the actual camera. The right wedge is the
    # project's animated picker portrait, from its own transparent viewport.
    accent=TINT[name]
    slide=round(650*(1-ease((t+1)/6)+ease((t-n+5)/5)))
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
    size=round((485+15*math.sin(math.pi*t/n))*(.74+.26*pop((t+1)/7)))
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
        strap(im,81,708,ability,accent,51)
        slab(im,98,655,279,55,GOLD)
        label(im,(241,678),'SPECIAL',35,INK,'mm')
    return im


def draft(im,t):
    # Keep the draft portraits and actual selection border. Crop off the
    # explanatory copy that gives away Big's playable slot.
    screen=speedfield(t)
    crop=im.crop((326,373,1276,565))
    width=round(1410+73*ease(t/16))
    cards=resize(crop,width)
    top=296
    x=(W-width)//2
    slab(screen,-130,top-23,1810,cards.height+46,INK)
    put(screen,cards,x,top)
    label(screen,(800,170),'CHOOSE A BUDDY',79,WHITE,'mm',6)
    if t>=10:
        center=round(x+width*.827)
        amount=ease((t-10)/6)
        for i in range(3):
            y=top+cards.height+17+i*21+9*math.sin(t*.4)
            if amount>.15+i*.21:
                ImageDraw.Draw(screen).polygon([(center-33,y+17),(center,y),(center+33,y+17),(center+21,y+17),(center,y+7),(center-21,y+17)],GOLD)
        slab(screen,441,712,695,78,GOLD)
        label(screen,(800,746),'FROGGY    +20% ON LANES',44,INK,'mm')
    return screen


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


def title(t,outro):
    im=speedfield(t)
    y=394 if outro else 445
    speed=1 if outro else 1.5
    for i in range(3):
        rad=round((t*speed-3*i+2)*32)
        if rad<6 or rad>1140: continue
        x=800
        ImageDraw.Draw(im).ellipse((x-rad,y-rad,x+rad,y+rad),outline=[ICE,GOLD,'#2184ff'][i],width=max(2,round(34-rad/37)))
    scale=pop((t+1)/13)
    w=(1100 if outro else 1050)*scale + min(t,55)*.76
    logo=resize(LOGO,w)
    x=800-logo.width*.5-850*(1-ease((t+1)/9))
    top=y-logo.height/2
    put(im,logo,x,top)
    for k,j in [(0,18),(1,26)]:
        r=clamp(1-abs(t-j)/7)
        flare(im,x+logo.width*(.87 if k==0 else .18),top+logo.height*(.21 if k==0 else .78),r*59)
    if outro:
        z=ease((t-12)/9)
        x=800+1400*(1-z)
        slab(im,x-413,718,814,73,INK)
        slab(im,x-413,718,15,73,GOLD)
        slab(im,x+383,718,15,73,GOLD)
        label(im,(x,752),'A FAN GAME IN DEVELOPMENT',44,WHITE,'mm')
    if not outro and t<3: im=Image.blend(Image.new('RGB',(W,H),INK),im,(t+1)/3)
    return im


def wipe(im,t):
    # Short diagonal whip. A delayed second strip leaves the action visible.
    d=ImageDraw.Draw(im)
    x=round((t+4)*332)-410
    for a,b,color in [(0,38,WHITE),(-75,47,GOLD),(-325,230,'#1554d7'),(-357,30,ICE)]:
        d.polygon([(x+a+265,0),(x+a+265+b,0),(x+a+b,H),(x+a,H)],color)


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
