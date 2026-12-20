"""Endless reveal. Time all cut points against the remix's 160 BPM pulse."""
from pathlib import Path
import sys
import subprocess
import json
from bisect import bisect_right

import cut as c
from remix import beat as b, END, LOGO, LEAD
from functools import lru_cache

WORLDS = ['green_hill','casino_night','rooftop_run','aquarium_park',
          'egg_fleet','stardust_speedway','tapestry_heights','ice_cap']
# Group neighbouring palettes so that the darkest and lightest looks do
# not alternate. The IDs in the manifest stay stable across edit revisions.
WORLD_ORDER = (0,1,3,5,4,2,6,7)
LOOK_ORDER = (0,1,5,2,4,3, 7,8,6, 12,9,14,10,11,13, 18,15,17,16,19,20)
GATE = 616
# Start on the backbeat. The last three changes accelerate to every beat.
SWAPS = [b(x) for x in (18,19,21,23,25,26,27,28)]
LOOKS = {
    'green_hill': ('default','GH1','GH2','moonlit','GH3','hill_top'),
    'rooftop_run': ('RR1','spagonia_night','speed_highway'),
    'egg_fleet': ('default','EF1','EF2','EF6','egg_carrier','death_egg'),
    'tapestry_heights': ('default','windy_valley','kingdom_valley','sky_rail','toy_kingdom','stormwoven'),
}
VARIANTS = [(zone,variant,i,len(group)) for zone,group in LOOKS.items()
            for i,variant in enumerate(group)]
# The short pickups fall between related palettes. Leave the bright
# Rooftop Run change a full beat on either side.
BEATS = [b(x) for x in (58,60,61,61.5,62,63, 64,65,66,
                         67,68,69,70,70.5,71, 72,73,74,75,75.5,76)]
CALLS = [b(i) for i in range(160,176,2)]
SHOTS = [(121,126,'boost',500,'sonic','TARGET BOOST'),
         (126,131,'flight',568,'tails','SLOW YOUR FALL'),
         (131,138,'smash',543,'knuckles','TABLE SMASH'),
         (138,140,'cast_shadow',99,'shadow',None),
         (140,142,'rouge',96,'rouge',None),
         (142,144,'cast_amy',99,'amy',None),
         (144,146,'eggman',480,'eggman',None)]
FROG = 'buddy_froggy'
CHOCO = 'buddy_chocola'
# The same play from launch through three Ring / bumper pairs and the
# last enemy. These source frames are recorded events, never interpolated.
CHAIN = [(104,332),(105,343),(107,413),(108,430),(112,477),(112.25,479),
         (113,492),(114,511),(115.5,534),(116,547),(116.5,550),(121,591)]


def showing_hand(f):
    return b(84)<=f<b(92) or b(98)<=f<b(104)


def at(f, a, z, start, stop):
    """Sample real frames between two beat-aligned events without interpolation."""
    return start + round((stop-start)*(f-b(a))/(b(z)-b(a)))


def source(f):
    if f<48 or f>=b(159): return None
    if f<b(5): return 'openhill',165+f-b(0)
    if f<b(12): return 'openhill',363+f-b(8)
    if f<b(13): return 'openhill',at(f,12,13,550,564)
    if f<b(15): return 'openhill',at(f,13,15,564,580)
    if f<b(18): return 'openhill',at(f,15,18,580,GATE)
    if f<b(29):
        zone=WORLD_ORDER[bisect_right(SWAPS,f)-1]
        return ('icegate' if zone==7 else 'world'+str(zone)),GATE
    if f<b(36): return 'icegate',GATE+f-b(29)
    if f<b(44): return 'route',f-b(36)
    if f<b(56): return 'bridge',627+f-b(50)
    if f<BEATS[0]: return 'look0',365+f-BEATS[0]
    if f<b(78): return 'look'+str(LOOK_ORDER[bisect_right(BEATS,f)-1]),365
    if f<b(79): return FROG,at(f,78,79,67,80)
    if f<b(83): return FROG,at(f,79,83,80,122)
    if f<b(84): return FROG,122+f-b(83)
    if f<b(88): return FROG,min(145,at(f,84,88,136,146))
    if f<b(92): return FROG,at(f,88,92,147,188)
    if f<b(98): return FROG,at(f,92,98,404,449)
    if f<b(104): return CHOCO,at(f,98,104,147,188)
    if f<b(121):
        for (a,start),(z,stop) in zip(CHAIN,CHAIN[1:]):
            if f<b(z): return CHOCO,at(f,a,z,start,stop)
    for left,right,take,start,name,ability in SHOTS:
        if f<b(right):
            if take=='flight' and f>=b(128): return take,at(f,128,131,591,623)
            if take=='smash' and f>=b(132): return take,at(f,132,137,554,614)
            return take,start+f-b(left)
    t=f-b(146)
    return 'finale',('m%03d'%t if t<90 else t-90)


def tracking(f,take,n):
    """Reframe before the real display shader so the CRT raster never slides."""
    scale,cx,cy=1.,800,450
    if take=='openhill':
        # Meet the next upswing at the same screen position on the two cuts.
        x,y=c.meta(take)['trace'][n][6:8]
        match=max(max(0,1-abs(f-b(v))/24) for v in (5,12))
        scale+=.48*max(0,1-abs(f-b(0))/50)+.22*match
        dx=800-(x*match+800*(1-match))*scale
        return [scale,c.clamp(dx,1600*(1-scale),0),410*(1-scale)]
    if take==FROG and b(92)<=f<b(98):
        # Track the scenery socket after the draft. Keep the end of the
        # fishing rod in the shot as the camera travels up the board.
        x,y=c.meta(take)['trace'][n][10:12]
        t=c.clamp((f-b(92.5))/(b(94)-b(92.5)))
        t=t*t*(3-2*t)
        scale=1+2.2*t
        return [scale,c.clamp(t*(647-3.2*x),1600*(1-scale),0),
                      c.clamp(t*(603-3.2*y),900*(1-scale),0)]
    if b(121)<=f<b(146):
        x,y=c.meta(take)['trace'][n][6:8]
        scale=1.36 if f>=b(138) else 1.24
        # Reduce horizontal jumps on the rapid cast cuts. Let the player
        # follow more of the trajectory in the three longer ability shots.
        hold=.85 if f>=b(138) else .44
        return [scale,c.clamp(775+(.97-hold)*(x-810)-x*scale,1600*(1-scale),0),
                      c.clamp(480+.5*(y-485)-y*scale,900*(1-scale),0)]
    return [scale,cx*(1-scale),cy*(1-scale)]


def display_job():
    rows=[]
    for f in range(48,b(159)):
        if showing_hand(f):continue
        take,n=source(f)
        name=n if isinstance(n,str) else '%05d'%n
        rows.append([f,f'{take}/{name}.jpg',*tracking(f,take,n)])
    return {'name':'display','display':rows}


def raw(take,n):
    p=c.BASE/take/((n if isinstance(n,str) else '%05d'%n)+'.jpg')
    return c.Image.open(p).convert('RGB')



@lru_cache(16)
def palette_curve(gain,black):
    return [min(255,round(black+gain*i)) for i in range(256)]*3


def picture(f,full):
    take,n=source(f)
    if full:
        im=raw('display',f)
        # Match the brightest snow/sky highlights to neighbouring holds.
        # Work on the actual filtered frame, never blend moving trails.
        if take in ('look1','look6','look12','look15','look16','look17','look19'):
            im=im.point(palette_curve(.875,4))
        elif take in ('look3','look4','look7','look10','look11','look13','world5'):
            im=im.point(palette_curve(.96,12))
        elif b(121)<=f<b(146):
            im=im.point(palette_curve(.88,11))
        return im
    scale,x,y=tracking(f,take,n)
    im=raw(take,n)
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
    for cue in SWAPS[1:]+BEATS[1:]:
        snap=cue not in (b(25),b(66),b(67),b(72))
        if abs(f-cue)>(2 if snap else 4): continue
        before=im if f<cue else picture(cue-1,full)
        after=im if f>=cue else picture(cue,full)
        return c.Image.composite(after,before,soft_edge(im.size,f-cue,snap))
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
    ordered = (VARIANTS[i] for i in LOOK_ORDER)
    return [(v,names[v]) for z,v,_,_ in ordered if z==zone]


def variant_tag(im,f):
    index=max(0,bisect_right(BEATS,f)-1)
    zone,active,_,_=VARIANTS[index]
    c.strap(im,80,74,'BUT WAIT...' if f<BEATS[1] else 'VARIANTS!',c.GOLD,62)
    if f<BEATS[0]: return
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


def buddy_feedback(im,f,take,n):
    events=c.meta(take)['events']
    if showing_hand(f):
        choice='omochao' if f<b(88) else 'froggy' if f<b(92) else 'chocola'
        return c.draft(im,f-b(84),choice,events)
    if f<b(84):
        entries=[row for row in events if row[1]=='score' and row[0]<=n]
        chain=entries[-1][2][2]
        if chain>=2: c.strap(im,83,645,f'×{chain}  COMBO',c.GOLD,47)
    elif take==FROG:
        # Let the camera find Big before delivering the punchline.
        if f>=b(94)-3:
            dx=-720*(1-c.pop((f-b(94)+4)/6))
            c.strap(im,85+dx,688,'GET A CAT FREE.',c.GOLD,69)
    else:
        # Accumulate only recorded bonuses. Multiple Rings can arm one hit.
        ready=False
        picked=False
        awards=[]
        chain=0
        for tick,kind,data in events:
            if tick>n: break
            if kind=='pick': picked=(data=='chocola')
            if kind!='score' or not picked: continue
            chain=data[2]
            if data[0]=='ring': ready=True
            if 'chocola' in data[3]:
                awards.append(data[3]['chocola'])
                ready=False
        c.bumper_score(im,take,ready,awards,chain)
    return im


def layer(f, full):
    photo=None
    if f<48: im=c.opening(f)
    elif f>=LOGO: im=c.end_card(f-LOGO)
    elif f>=b(159):
        im=c.backdrop_grid(f-b(159),bisect_right(CALLS,f),f-CALLS[-1],f-b(180))
    else:
        take,n=source(f)
        if showing_hand(f):
            im=raw(take,n)
        elif full:
            photo=sweep(f,True)
            im=c.Image.new('RGBA',(1600,900))
        else:
            im=sweep(f,False)
        if f<b(18):
            if f<b(1):
                dx=-510*(1-c.ease((f-48)/9)+c.ease((f-b(1)+9)/9))
                c.strap(im,72+dx,715,'GREEN HILL',c.GOLD,43)
                if f<b(0)-2:
                    hits=(b(-4),b(-3),b(-2),b(-1)-1)
                    i=bisect_right(hits,f)-1
                    c.count_in(im,('1','2','3','GO!')[i],f-hits[i])
            if b(1)<=f<b(12):
                x=c.meta(take)['trace'][n][12]
                dy=214*int(100*(1-c.ease((f-b(1))/7)+c.ease((f-b(12)+7)/7)))/100
                y=round(754+dy)
                c.strap(im,85,y-32,'STEER',c.ICE,41)
                d=c.ImageDraw.Draw(im)
                d.rounded_rectangle((273,y-31,555,y+31),31,fill=c.INK)
                for side in (-1,1):
                    tx=414+side*124
                    d.polygon([(tx,y),(tx-side*15,y-14),(tx-side*15,y+14)],c.GOLD if x*side>0 else c.WHITE)
                d.line([(335,y),(493,y)],'#496591',5)
                u=414+int(74*x)
                d.ellipse((u-21,y-21,u+21,y+21),fill=c.GOLD)
            if b(12)<=f<b(18):
                dx=-995*(1-c.ease((f-b(12))/7)+c.ease((f-b(18)+5)/5))
                c.strap(im,74+dx,75,'ANOTHER GREEN HILL LEVEL?',c.GOLD,47)
                if f>=b(15):
                    chain=next(v[2] for tick,k,v in reversed(c.meta(take)['events'])
                               if k=='score' and tick<=n)
                    if chain>=2:
                        dx=-475*(1-c.pop((f-b(15)+2)/6)+c.ease((f-b(18)+5)/5))
                        c.strap(im,83+dx,698,f'×{chain}  COMBO',c.GOLD,47)
        elif f<b(29):
            idx=bisect_right(SWAPS,f)-1
            # One quiet beat on Green Hill. Let the first swap answer the joke.
            if f>=b(19)+5:
                dx=-655*(1-c.ease((f-b(19)-5)/6))
                c.strap(im,87+dx,626,'MANY BOARDS.',c.ICE,54)
            if f>=b(20)+3:
                dx=-950*(1-c.ease((f-b(20)-3)/6))
                c.slab(im,53+dx,718,847,110,c.INK)
                c.slab(im,61+dx,710,847,110,c.GOLD)
                c.label(im,(92+dx,758),'EVEN MORE WORLDS.',69,c.INK)
            if idx:c.small_tag(im,WORLDS[WORLD_ORDER[idx]].replace('_',' ').upper())
        elif take=='icegate':
            dx=-790*(1-c.ease((f-b(29))/8)+c.ease((f-b(36)+8)/8))
            c.strap(im,81+dx,705,'AS YOU REMEMBER IT.',c.ICE,54)
            if f>=b(31):
                tag=dx-570*(1-c.ease((f-b(31))/6))
                c.slab(im,98+tag,649,504,56,c.GOLD)
                c.label(im,(355+tag,673),'OBLIGATORY CRT FILTER',33,c.INK,'mm')
        elif take in ('route','bridge'):
            row=c.route_data[take][n]
            place=row[3].replace('_',' ').upper()+'    /    ACT '+str(row[2]+1)
            if f<b(42):
                title='3 ACTS PER ZONE.'
            elif f<b(48):
                title='PICK YOUR FINISH LINE.'
                place='1 TO 7 ZONES'
            else:
                title='OR GO ENDLESS.'
            c.strap(im,73,703,title,c.ICE,48)
            width=c.font(31).getlength(place)+64
            c.slab(im,94,647,width,56,c.ICE)
            c.label(im,(101+width/2,671),place,31,c.INK,'mm')
            if take=='bridge' and 586<=n<627: c.small_tag(im,'NEXT   /   STARDUST SPEEDWAY')
        elif b(56)<=f<b(78): variant_tag(im,f)
        elif take in (FROG,CHOCO): im=buddy_feedback(im,f,take,n)
        elif b(121)<=f<b(146):
            a,z,_,_,who,ability=next(j for j in SHOTS if f<b(j[1]))
            im=c.character(im,who,f-b(a),b(z)-b(a),ability)
        elif take=='finale' and f<b(150):
            c.sage_intro(im,f-b(146),b(148)-b(146),b(150)-b(146))
    if f>=END-36:
        t=(f-END+36)/35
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


JOINS = (48,b(36),b(44),b(56),b(78),b(84),b(92),b(98),b(104),b(121),b(126),
         b(131),b(138),b(140),b(142),b(144),b(146),b(159),LOGO)


@lru_cache(2)
def side(f,full):
    return layer(f,full)


def frame(f,full=False):
    im=layer(f,full)
    for cue in JOINS:
        if abs(f-cue)>4: continue
        before=im if f<cue else side(cue-1,full)
        after=im if f>=cue else side(cue,full)
        return c.Image.composite(after,before,soft_edge(im.size,f-cue,cue==48))
    return im


def prepare(folder):
    side.cache_clear()
    c.BASE=folder.resolve()
    c.route_data={k:json.loads((c.BASE/k/'route.json').read_text()) for k in ['route','bridge']}
    for f in range(END):
        s=source(f)
        if s:
            k,n=s
            p=c.BASE/k/((n if isinstance(n,str) else '%05d'%n)+'.jpg')
            if not p.exists(): raise ValueError(str(p))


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
         '-metadata','title=Sonic Spinball Runners | Green Hill Reveal',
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
