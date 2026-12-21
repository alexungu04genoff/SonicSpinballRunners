"""Endless reveal. Time all cut points against the remix's 160 BPM pulse."""
from pathlib import Path
import sys
import subprocess
import json
import math
from bisect import bisect_right

import cut as c
from remix import beat as b, END, LOGO, LEAD
from functools import lru_cache

WORLDS = ['green_hill','casino_night','rooftop_run','aquarium_park',
          'egg_fleet','stardust_speedway','tapestry_heights','ice_cap']
WORLD_ORDER = (0,1,3,5,4,2,7,6)
GATE = 616
ICE_WIPE = b(6)
SWAPS = [b(i) for i in range(40,48)]
LOOKS = {
    'green_hill': ('default','GH1','hill_top','GH2','GH3','moonlit'),
    'rooftop_run': ('spagonia_night','speed_highway','empire_city','RR2','default','RR1'),
    'egg_fleet': ('EF6','default','death_egg','EF1','EF2','egg_carrier'),
    'tapestry_heights': ('sky_rail','default','kingdom_valley','windy_valley','toy_kingdom','stormwoven'),
}
VARIANTS = [(zone,variant) for zone,group in LOOKS.items() for variant in group]
BEATS = [b(80+i) for i in range(len(VARIANTS))]
CALLS = [b(i) for i in range(144,160,2)]
SHOTS = [(104,109,'boost',501,'sonic','HOMING ATTACK'),
         (109,114,'flight',568,'tails','FLY'),
         (114,120,'smash',532,'knuckles','SMASH'),
         (120,122,'cast_shadow',96,'shadow',None),
         (122,124,'rouge',96,'rouge',None),
         (124,126,'cast_amy',96,'amy',None),
         (126,130,'silver_flight',722,'silver',None)]
DRAFT = 'froggy_run'
ROUTES = ('stardust_link','casino_link')
CROSS = {}
# Anchors are (quarter note, recorded frame). Each note is measured from
# the first downbeat, including the count-in. Keep the remix at native speed.
OPEN = [(-4,180),(-1,221),(0,237),(1.5,261),(2,266),(3,285),(3.5,301)]
FIRST_LOOP = [(3.5,49),(4.5,70),(7.5,130),(8,138),(10,169),(12,196)]
# Keep the switch bank, Rings and the bumper that lights the Goal. Cut
# across the turnaround at the backstop on the downbeat.
SCORE = [(12,59),(14,80),(15,86)]
GOAL = [(15,111),(16.5,122),(18,134)]
# The real handoff takes 38 frames. Skip the wait in the launcher, never
# the transfer. The two lane bonuses follow the same pick and the same Ball.
PICK = [(24,189),(27.5,228),(28,234)]
LAUNCH = [(28,269),(29,282),(30,298),(31.5,311)]
LANES = [(31.5,346),(32.5,367),(34,399),(35,418),
         (35.5,426),(36,430),(38.5,477),(39.5,492),(40,499)]
# Flipper, bumper, then the speed pad and the entire Loop at the next cut.
RALLY = [(168,134),(170,165),(171,187)]
PAD = [(174,551),(175,564),(175.5,573),(176,580),(177,597)]
RETURN = [(177,57),(178,70),(182,130),(183,145),(185,169),
          (189,237),(190.5,261),(191,266),(192,285)]


def showing_hand(f):
    return b(18)<=f<b(24)


def retime(f, anchors):
    for (a,start),(z,stop) in zip(anchors,anchors[1:]):
        if b(a)<=f<b(z): return at(f,a,z,start,stop)
    raise ValueError(f'No shot at {f}')


def at(f, a, z, start, stop):
    """Sample real frames between two beat-aligned events without interpolation."""
    return start + round((stop-start)*(f-b(a))/(b(z)-b(a)))


def source(f):
    if b(168)<=f<LOGO:
        if f<b(171): return 'openhill',retime(f,RALLY)
        if f<b(174): return 'openhill',retime(f,[(171,340),(172.5,363),(174,386)])
        if f<b(177): return 'openhill',retime(f,PAD)
        return 'green_loop',retime(f,RETURN)
    if f<48 or f>=b(143): return None
    if f<b(12):
        take='green_loop' if f<ICE_WIPE else 'ice_loop'
        return take,retime(f,OPEN if f<b(3.5) else FIRST_LOOP)
    if f<b(18): return DRAFT,retime(f,SCORE if f<b(15) else GOAL)
    if f<b(24): return DRAFT,at(f,18,24,139,189)
    if f<b(28): return DRAFT,retime(f,PICK)
    if f<b(40): return DRAFT,retime(f,LAUNCH if f<b(31.5) else LANES)
    if f<b(48):
        zone=WORLD_ORDER[bisect_right(SWAPS,f)-1]
        return ('heights' if zone==6 else 'icegate' if zone==7 else 'world'+str(zone)),GATE
    if f<b(56): return 'heights',GATE+1+f-b(48)
    if f<b(80):
        key=ROUTES[int(f>=b(68))]
        mid=62 if key==ROUTES[0] else 74
        return key,CROSS[key]+retime(f,[(mid-6,-79),(mid,0),(mid+6,79)])
    if f<b(104): return 'dash'+str(bisect_right(BEATS,f)-1),553+f-b(80)
    for left,right,take,start,name,ability in SHOTS:
        if f<b(right):
            if take=='silver_flight': return take,at(f,126,130,start,start+49)
            if take=='flight' and f>=b(111): return take,at(f,111,114,591,623)
            if take=='smash' and f>=b(116): return take,at(f,116,120,554,628)
            return take,start+f-b(left)
    t=f-b(130)
    return 'finale',('m%03d'%t if t<90 else t-90)


def tracking(f,take,n):
    """Keep the CRT raster stationary by moving the camera before the shader."""
    scale,cx,cy=1.,800,450
    if take in ('green_loop','ice_loop'):
        # The game's loop camera already frames the crown. Move in for the
        # flipper strike and release as the lanes come into view.
        strike=b(0) if f<b(12) else b(189)
        amount=max(0,1-abs(f-strike)/36) if n>165 else 0
        scale=1+.44*c.ease(amount)+.11*c.ease((n-143)/34)
        cy=375
    if take=='openhill':
        scale=1.27+.18*c.ease(1-abs(f-b(170))/24)
        cy=354
    if b(40)<=f<b(48):
        scale=1+.095*c.ease((f-b(40))/(b(48)-b(40)))
        cy=320
    if b(48)<=f<b(56):
        scale=1+.095*(1-c.ease((f-b(48))/36))
        cy=320
    if b(104)<=f<b(130):
        x,y=c.meta(take)['trace'][n][6:8]
        scale=2.25 if take=='silver_flight' else (1.36 if f>=b(120) else 1.24)
        hold=.85 if f>=b(120) else .44
        return [scale,c.clamp(775+(.97-hold)*(x-810)-x*scale,1600*(1-scale),0),
                      c.clamp(480+.5*(y-485)-y*scale,900*(1-scale),0)]
    return [scale,cx*(1-scale),cy*(1-scale)]


def neighbour(f):
    """Second exposure of the same instant, for a wipe without a double Ball."""
    if -4<=f-ICE_WIPE<=3:
        return ('ice_loop' if f<ICE_WIPE else 'green_loop'),ICE_WIPE
    for i,cue in enumerate(BEATS[1:],1):
        if -4<=f-cue<=3:
            return 'dash'+str(i if f<cue else i-1),cue
    return None


def display_job():
    rows=[]
    for f in range(48,LOGO):
        if showing_hand(f) or b(143)<=f<b(168): continue
        take,n=source(f)
        name=n if isinstance(n,str) else '%05d'%n
        rows.append([f,f'{take}/{name}.jpg',*tracking(f,take,n)])
        other=neighbour(f)
        if other:
            rows.append([f+END,f'{other[0]}/{name}.jpg',*tracking(f,other[0],n)])
    for t in range(50):
        n=285+t
        rows.append([LOGO+t,f'green_loop/{n:05d}.jpg',*tracking(LOGO+t,'green_loop',n)])
    return {'name':'display','display':rows}


def raw(take,n):
    p=c.BASE/take/((n if isinstance(n,str) else '%05d'%n)+'.jpg')
    return c.Image.open(p).convert('RGB')


@lru_cache(16)
def palette_curve(gain,black):
    return [min(255,round(black+gain*i)) for i in range(256)]*3


FISHING_FRAME = b(30)
FISHING_ZOOM = (1.45,2.4,4.2,6.6,7.8,7.6,7.1,6.7,6.4,6.4,6.55,6.8,7.2,7.4,7.5,7.6,7.7)


def fishing_cut(im,f,n):
    """One slightly overzealous phone zoom, then straight back to the run."""
    age=f-FISHING_FRAME
    if not 0<=age<len(FISHING_ZOOM): return im
    x,y=c.meta(DRAFT)['trace'][n][10:12]
    punch=FISHING_ZOOM[age]
    # Overshoot Big's face and correct to include his fishing pole.
    w,h=im.size
    miss=1-c.ease((age-4)/5)
    cx=round((x+59-32*miss+4*math.sin(age*.8))*w/1600)
    cy=round((y-54-16*miss+3*math.cos(age*.9))*h/900)
    dx,dy=round(w/(2*punch)),round(h/(2*punch))
    cx,cy=c.clamp(cx,dx,w-dx),c.clamp(cy,dy,h-dy)
    return im.crop((cx-dx,cy-dy,cx+dx,cy+dy)).resize((w,h),c.Image.Resampling.NEAREST)


def picture(f,full,other=None):
    take,n=source(f)
    if other: take=other
    if full:
        im=raw('display',f+END if other else f)
        if take==DRAFT: return fishing_cut(im,f,n)
        # Match the brightest snow/sky highlights to neighbouring holds.
        if take in ('dash1','dash11','dash12','dash19','dash20','dash21','dash22'):
            im=im.point(palette_curve(.875,4))
        elif take in ('dash4','dash5','dash6','dash7','dash14','dash16','dash17','world5'):
            im=im.point(palette_curve(.96,12))
        elif b(104)<=f<b(130):
            im=im.point(palette_curve(.88,11))
        return im
    scale,x,y=tracking(f,take,n)
    im=raw(take,n)
    if take==DRAFT: return fishing_cut(im,f,n)
    if scale>1:
        im=c.zoom(im,scale,-x/(scale-1),-y/(scale-1),-x/(scale-1),-y/(scale-1))
    return im


@lru_cache(40)
def soft_edge(size,step,snap=False):
    # Cross centre just as the sound attacks. Shorten the overlap on
    # matched boards. Allow more time for large exposure changes.
    y,x=c.np.mgrid[0:90,0:160]
    diagonal=(.5-x/159)+(.5-y/89)*.19
    v=(.5+(step+.28)*.58+diagonal*1.6 if snap else
       .5+(step+.32)*.195+diagonal*.79)
    v=c.np.clip(v,0,1)
    return c.Image.fromarray((255*v*v*(3-2*v)).round().astype('uint8')).resize(size)


def sweep(f,full):
    im=picture(f,full)
    match=neighbour(f)
    if match:
        take,cue=match
        alt=picture(f,full,take)
        before,after=(im,alt) if f<cue else (alt,im)
        return c.Image.composite(after,before,soft_edge(im.size,f-cue))
    for cue in SWAPS[1:]:
        if abs(f-cue)>4: continue
        before=im if f<cue else picture(cue-1,full)
        after=im if f>=cue else picture(cue,full)
        return c.Image.composite(after,before,soft_edge(im.size,f-cue))
    return im


@lru_cache(4)
def appearance_names(zone):
    # Keep the actual names from the authored appearances, without the
    # editor's Authored suffix. Correct one spelling for the trailer only.
    cfg=c.PROJECT/'data'/'atmospheres'/f'{zone}.cfg'
    names={}
    for line in cfg.read_text(encoding='utf-8-sig').splitlines():
        if line.startswith('['): key=line.strip('[]')
        elif line.startswith('name='):
            name=json.loads(line[5:]).removesuffix(' · Authored')
            names[key]=name.replace('Windmil Isle','Windmill Isle')
    return [(v,names[v]) for v in LOOKS[zone]]


def variant_tag(im,f):
    index=max(0,bisect_right(BEATS,f)-1)
    zone,active=VARIANTS[index]
    c.strap(im,80,74,'6 LOOKS PER ZONE.',c.GOLD,49)
    rows=appearance_names(zone)
    top=831-52*len(rows)
    x=1051
    c.slab(im,x,top,462,840-top,c.INK,.08)
    c.slab(im,x+21,top-66,461,65,c.ICE)
    c.label(im,(x+251,top-37),zone.replace('_',' ').upper(),37,c.INK,'mm')
    for k,(key,name) in enumerate(rows):
        y=top+6+52*k
        left=x+round((840-y)*.08)
        if active==key:
            c.slab(im,left-16,y,483,49,c.GOLD)
        ink=c.INK if active==key else '#c0d8ed'
        px=34
        while c.font(px).getlength(name)>412: px-=1
        c.label(im,(left+21,y+21),name,px,ink)


def buddy_feedback(im,f):
    if showing_hand(f):
        return c.draft(im,f-b(18),c.meta(DRAFT)['events'])
    if f<b(18):
        c.strap(im,63,643,'HIT THE SCORE TARGET.' if f<b(15) else 'SHOOT THE GOAL RING.',c.GOLD,43)
    elif b(24)<=f<b(29):
        # The handoff happens in the game. Keep both playfields unobstructed.
        c.strap(im,67,644,'ACT 1  →  ACT 2',c.ICE,42)
    return im


def green_hill_joke(im,f):
    # Carry the question across the first wipe. Let the new scenery answer first.
    x=85-920*(1-c.ease((f-b(34))/6)+c.ease((f-b(48)+6)/6))
    c.strap(im,x,640,'ANOTHER GREEN HILL LEVEL?',c.ICE,40)
    if f>=b(41):
        c.strap(im,x-900*(1-c.ease((f-b(41))/6)),723,'DEPENDS ON THE RUN.',c.GOLD,55)


def entrance(im,f,take,n):
    if f<b(0):
        hits=(b(-4),b(-3),b(-2),b(-1)-1)
        i=bisect_right(hits,f)-1
        c.count_in(im,('1','2','3','GO!')[i],f-hits[i])
        c.small_tag(im,'GREEN HILL','ENDLESS')
        return
    if f<b(3.5):
        c.strap(im,76,71,'YOU’RE THE PINBALL.',c.GOLD,55)
    elif f<b(9):
        c.strap(im,85,756,'ANOTHER GREEN HILL LEVEL?',c.ICE,43)
    if f>=ICE_WIPE: c.small_tag(im,'ICE CAP','ENDLESS')
    if f>=b(3.5): return
    x=c.meta(take)['trace'][n][12]
    y=round(754+214*(1-c.ease((f-b(0))/5)+c.ease((f-b(3.5)+5)/5)))
    c.strap(im,85,y-32,'STEER',c.ICE,41)
    d=c.ImageDraw.Draw(im)
    d.rounded_rectangle((273,y-31,555,y+31),31,fill=c.INK)
    for side in (-1,1):
        tx=414+side*124
        d.polygon([(tx,y),(tx-side*15,y-14),(tx-side*15,y+14)],c.GOLD if x*side>0 else c.WHITE)
    d.line([(335,y),(493,y)],'#496591',5)
    u=414+int(74*x)
    d.ellipse((u-21,y-21,u+21,y+21),fill=c.GOLD)


def route_caption(im,f,take,n):
    if take=='heights':
        dx=-920*(1-c.ease((f-b(48)+3)/6)+c.ease((f-b(56)+5)/5))
        c.slab(im,98+dx,600,300,65,c.GOLD)
        c.label(im,(252+dx,627),'NEW ZONE',39,c.INK,'mm')
        c.strap(im,67+dx,663,'TAPESTRY HEIGHTS',c.ICE,66)
        act=c.flight[n-GATE][1]+1
        c.small_tag(im,'ACT '+str(act)+' / 3')
        # A one-second aside, only on the first flight over the Zone.
        if b(50)<=f<b(50)+c.FPS:
            text='Romania mentioned'
            x=1522-round(c.font(25).getlength(text))-77
            c.slab(im,x,57,1522-x,53,c.INK,.16)
            d=c.ImageDraw.Draw(im)
            for i,colour in enumerate(('#164bb0','#fcd116','#ce2338')):
                left=x+19+i*13
                d.rectangle((left,71,left+12,96),colour)
            c.label(im,(x+69,81),text,25,c.WHITE)
        return
    # Hold the first route as a reference while the second one plays.
    # Neither destination is shown ahead of the actual camera.
    for i,key in enumerate(ROUTES):
        mid=62+i*12
        if f<b(mid-6): break
        y=764-i*90
        active=key==take
        col=(c.ICE,c.GOLD)[i]
        c.slab(im,77,y,992,78,c.INK)
        c.slab(im,77,y,163,78,col if active else '#163b67')
        c.label(im,(168,y+35),f'RUN {i+1}',36,c.INK if active else c.WHITE,'mm')
        text='ICE CAP  3'
        if f>=b(mid)-9:
            zone=c.route_data[key][CROSS[key]][3].replace('_',' ').upper()
            text+='   →   '+zone+'  1'
        c.label(im,(275,y+35),text,39,c.WHITE if active else '#b0cee9')
    if f<b(62):
        c.strap(im,71,71,'3 ACTS MAKE A ZONE.',c.ICE,46)
    if f>=b(70):
        dx=-1200*(1-c.ease((f-b(70))/6))
        c.strap(im,71+dx,71,'BOARDS AND ZONES SHUFFLE EVERY RUN.',c.GOLD,42)


def layer(f, full):
    photo=None
    if f<48: im=c.opening(f)
    elif f>=LOGO:
        t=f-LOGO
        bg=None
        if t<50:
            if full: bg=raw('display',LOGO+t).resize((1600,900),c.HD)
            else: bg=raw('green_loop',285+t)
        im=c.end_card(t,bg)
    elif b(143)<=f<b(168):
        im=c.backdrop_grid(f-b(143),bisect_right(CALLS,f),f-b(160))
    else:
        take,n=source(f)
        if showing_hand(f):
            im=raw(take,n)
        elif full:
            photo=sweep(f,True)
            im=c.Image.new('RGBA',(1600,900))
        else:
            im=sweep(f,False)
        if f<b(12): entrance(im,f,take,n)
        elif take==DRAFT: im=buddy_feedback(im,f)
        elif f<b(48):
            idx=bisect_right(SWAPS,f)-1
            if idx<7: c.small_tag(im,WORLDS[WORLD_ORDER[idx]].replace('_',' ').upper())
        elif take=='heights' or take in c.route_data: route_caption(im,f,take,n)
        elif f<b(104): variant_tag(im,f)
        elif f<b(130):
            a,z,_,_,who,ability=next(j for j in SHOTS if f<b(j[1]))
            im=c.character(im,who,f-b(a),b(z)-b(a),ability)
        elif take=='finale' and f<b(134):
            c.sage_intro(im,f-b(130),b(132)-b(130),b(134)-b(130))
        elif f>=b(168):
            if f<b(173):
                c.small_tag(im,'GREEN HILL','ENDLESS')
            if b(175.95)<=f<b(177):
                c.strap(im,78,625,'×2  COMBO',c.GOLD,48)
            if f>=b(185):
                c.strap(im,70,688,'HOW FAR CAN YOU GO?',c.GOLD,57)
                c.slab(im,91,627,231,61,c.ICE)
                c.label(im,(215,655),'ENDLESS',36,c.INK,'mm')
    if b(34)<=f<b(48): green_hill_joke(im,f)
    if f>=END-72:
        t=(f-END+72)/71
        im=c.Image.blend(im,c.Image.new('RGB',im.size,'black'),t*t*(3-2*t))
    if photo is not None:
        # Preserve the physical CRT line spacing. Only the editorial overlay
        # needs to be scaled to delivery size.
        box=im.getbbox()
        if box:
            p,q,r,s=[round(i*1.2) for i in box]
            c.put(photo,im.crop(box).resize((r-p,s-q),c.HD),p,q)
        return photo
    if full:return im.resize((1920,1080),c.HD)
    return im


JOINS = (48,b(3.5),b(12),b(15),b(18),b(24),b(40),b(56),b(68),b(80),
         *(b(row[0]) for row in SHOTS),b(130),b(143),b(168),b(171),b(174),b(177),LOGO)


@lru_cache(2)
def side(f,full):
    return layer(f,full)


def frame(f,full=False):
    im=layer(f,full)
    for cue in JOINS:
        if abs(f-cue)>4: continue
        before=im if f<cue else side(cue-1,full)
        after=im if f>=cue else side(cue,full)
        return c.Image.composite(after,before,soft_edge(im.size,f-cue,cue in (48,b(3.5),b(15),b(171),b(174),b(177))))
    return im


def prepare(folder):
    side.cache_clear()
    c.meta.cache_clear()
    c.BASE=folder.resolve()
    c.route_data={k:json.loads((c.BASE/k/'route.json').read_text())
                  for k in ROUTES}
    c.flight=json.loads((c.BASE/'heights'/'movement.json').read_text())
    for k in ROUTES:
        CROSS[k]=next(row[0] for row in c.route_data[k] if row[1]==1)
    for f in range(END):
        s=source(f)
        if s:
            k,n=s
            p=c.BASE/k/((n if isinstance(n,str) else '%05d'%n)+'.jpg')
            if not p.exists(): raise ValueError(str(p))
    for _,path,*_ in display_job()['display']:
        if not (c.BASE/path).exists(): raise ValueError(path)


def encode(path, preview=False):
    if path.resolve().is_relative_to(c.PROJECT):
        raise ValueError('Keep video output outside the checkout.')
    path.parent.mkdir(parents=True,exist_ok=True)
    size,rate=('1600x900','15') if preview else ('1920x1080','30')
    width,height=(960,540) if preview else (1920,1080)
    vf=f'scale={width}:{height}:flags=bicubic:out_color_matrix=bt709,setsar=1,format=yuv420p'
    cmd=['ffmpeg','-v','error','-y','-filter_threads','1','-f','rawvideo','-pix_fmt','rgb24',
         '-s',size,'-r',rate,'-i','-','-i',str(c.BASE/'mix.wav'),'-vf',vf,
         '-c:v','libx264','-preset','ultrafast' if preview else 'veryfast','-threads','2',
         '-crf','20' if preview else '15','-g','60','-color_primaries','bt709','-colorspace','bt709','-color_trc','bt709',
         '-c:a','aac','-b:a','256k','-ar','48000','-movflags','+faststart',
         '-metadata','title=Sonic Spinball Runners | Endless Reveal',
         '-metadata','comment=Music: General Offensive - Green Hill Zone [Indie-Rock Remix]',str(path)]
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as w:
        still=c.warning()
        if not preview: still=still.resize((1920,1080),c.HD)
        lead=still.tobytes()
        for _ in range(0,LEAD,2 if preview else 1): w.stdin.write(lead)
        for i in range(0,END,2 if preview else 1):
            im=frame(i,not preview)
            if im.mode!='RGB' or im.size!=((1600,900) if preview else (1920,1080)):
                raise ValueError(f'Unexpected image format on frame {i}')
            w.stdin.write(im.tobytes())
            if i%150==0:print(i,flush=True)
        w.stdin.close()
        if w.wait():raise SystemExit(1)


if __name__=='__main__':
    prepare(Path(sys.argv[1]))
    encode(Path(sys.argv[2]), '--preview' in sys.argv)
