"""Picture edit for the nine-Zone trailer. All indices are at 30 fps."""
from pathlib import Path
import sys
import subprocess
import json
from bisect import bisect_right

import cut as c
from remix import beat as b, END

WORLDS = [0,1,3,9,13,7,5,4,2]
SWAPS = [296]+[b(x) for x in (19,21,23,25,27,29,30,31)]
SKIES = ['GREEN HILL','SNOW HILL','SUNSET HILL','MOONLIT HILL','PALMTREE PANIC  /  BAD FUTURE','HILL TOP']
VARIANTS = [b(x) for x in (67,70,71,72,73,74,74.5,75,75.5)]
CALLS = [b(i) for i in range(144,160,2)]
SHOTS = [(105,110,'move0',504,'sonic','TARGET BOOST'),
         (110,115,'flight',565,'tails','FLIGHT'),
         (115,122,'move2',550,'knuckles','TABLE SMASH'),
         (122,124,'cast_shadow',99,'shadow',None),
         (124,126,'rouge',96,'rouge',None),
         (126,128,'cast_amy',99,'amy',None),
         (128,130,'eggman',480,'eggman',None)]


def source(f):
    if f<48 or f>=b(143): return None
    if f<226: return 'steer', f+46
    if f<296: return 'gh',f
    if f<b(32): return c.zone(WORLDS[bisect_right(SWAPS,f)-1]),296
    if f<b(38): return 'z2',296+f-b(32)
    if f<b(46): return 'route',18+f-b(38)
    if f<b(62): return 'bridge',702+f-b(62)
    if f<VARIANTS[1]: return 'daylight',min(365,365+f-b(67))
    if f<b(76): return 'hill'+str([0,1,2,3,4,5,1,3,2][bisect_right(VARIANTS,f)-1]),365
    if f<b(80): return 'hill2',365+f-b(76)
    if f<b(84): return 'newpond',237+f-b(84)
    if f<b(93): return 'newpond',239+int((f-b(84))*51/(b(93)-b(84)))
    if f<b(101): return 'newpond',350+f-b(93)
    if f<b(105): return 'newpond',515+f-b(101)
    for left,right,take,start,name,ability in SHOTS:
        if f<b(right): return take,start+f-b(left)
    t=f-b(130)
    return 'finale',('m%03d'%t if t<90 else t-90)


def tracking(f,take,n):
    """Reframe before the real display shader so the CRT raster never slides."""
    scale,cx,cy=1.,800,450
    if f<135:
        scale+=.35*max(0,1-abs(f-93)/54)
        cy=525
    if 202<=f<265:
        scale=(1.28/1.17 if f>=226 else 1.) + .035*max(0,1-abs(f-226)/24)
        if f>=226:
            scale=1+(scale-1)*(1-c.ease((f-232)/33))
        cy=509
    if b(105)<=f<b(130):
        x,y=c.meta(take)['trace'][n][6:8]
        scale=1.36 if f>=b(122) else 1.24
        # Reduce horizontal jumps on the rapid cast cuts. Let the player
        # follow more of the trajectory in the three longer ability shots.
        hold=.85 if f>=b(122) else .44
        return [scale,c.clamp(775+(.97-hold)*(x-810)-x*scale,1600*(1-scale),0),
                      c.clamp(480+.5*(y-485)-y*scale,900*(1-scale),0)]
    return [scale,cx*(1-scale),cy*(1-scale)]


def display_job():
    rows=[]
    for f in range(48,b(143)):
        if b(84)<=f<b(93):continue
        take,n=source(f)
        name=n if isinstance(n,str) else '%05d'%n
        rows.append([f,f'{take}/{name}.jpg',*tracking(f,take,n)])
    return {'name':'display','display':rows}


def raw(take,n):
    p=c.BASE/take/((n if isinstance(n,str) else '%05d'%n)+'.jpg')
    return c.Image.open(p).convert('RGB')


def frame(f, full=False):
    photo=None
    if f<48: im=c.title(f,False)
    elif f>=b(170): im=c.title(f-b(170),True)
    elif f>=b(143):
        im=c.backdrop_grid(f-b(143),bisect_right(CALLS,f),f-CALLS[-1])
    else:
        take,n=source(f)
        if full and not b(84)<=f<b(93):
            photo=raw('display',f)
            im=c.Image.new('RGBA',(1600,900))
        else:
            im=raw(take,n)
            scale,x,y=tracking(f,take,n)
            if scale>1:
                im=c.zoom(im,scale,-x/(scale-1),-y/(scale-1),-x/(scale-1),-y/(scale-1))
        if f<296:
            if f<114:
                dx=-510*(1-c.ease((f-48)/9)+c.ease((f-105)/9))
                c.strap(im,72+dx,715,'GREEN HILL',c.GOLD,43)
            if 136<=f<226:
                x=c.meta('steer')['trace'][n][12]
                dy=214*int(100*(1-c.ease((f-136)/7)+c.ease((f-219)/7)))/100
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
            if 230<=f<296:
                dx=-995*(1-c.ease((f-230)/7)+c.ease((f-291)/5))
                c.strap(im,74+dx,75,'ANOTHER GREEN HILL LEVEL?',c.GOLD,47)
        elif f<b(32):
            idx=bisect_right(SWAPS,f)-1
            # One quiet beat on Green Hill. Let the first swap answer the joke.
            if f>=b(19)+5:
                dx=-655*(1-c.ease((f-b(19)-5)/6))
                c.strap(im,87+dx,626,'ONE BOARD.',c.ICE,54)
            if f>=b(20)+3:
                dx=-760*(1-c.ease((f-b(20)-3)/6))
                c.slab(im,53+dx,718,639,110,c.INK)
                c.slab(im,61+dx,710,639,110,c.GOLD)
                c.label(im,(92+dx,758),'MANY WORLDS.',73,c.INK)
            if idx:c.small_tag(im,c.ZONES[WORLDS[idx]].upper())
        elif take in ('route','bridge'):
            row=c.route_data[take][n]
            c.strap(im,73,703,row[3].replace('_',' ').upper()+'    /    ACT '+str(row[2]+1),c.ICE,38)
            c.slab(im,93,648,238,55,c.ICE)
            c.label(im,(218,670),'ENDLESS',33,c.INK,'mm')
            if take=='bridge' and 586<=n<627: c.small_tag(im,'NEXT   /   STARDUST SPEEDWAY')
        elif b(67)<=f<b(76):
            c.strap(im,80,74,'BUT WAIT...' if f<b(69) else 'VARIANTS!',c.GOLD,66)
            c.small_tag(im,SKIES[0 if take=='daylight' else int(take[-1])])
        elif take=='newpond':
            if b(84)<=f<b(93): im=c.draft(im,int((f-b(84))*.5))
            elif 397<=n<440:
                extra=c.meta(take)['events']
                value=sum(r[2][3].get('froggy',0) for r in extra if r[1]=='score' and r[0]<=n)
                c.strap(im,92,663,f'FROGGY   +{value}',c.GOLD,47)
            elif 220<=n<237: c.strap(im,96,677,'×4  COMBO',c.GOLD,51)
        elif b(105)<=f<b(130):
            a,z,_,_,who,ability=next(j for j in SHOTS if f<b(j[1]))
            im=c.character(im,who,f-b(a),b(z)-b(a),ability)
        elif take=='finale' and f<b(130)+62:
            c.strap(im,79,709,'SAGE',c.RED,46)
    for pt in (48,b(38),b(46),b(62),b(80),b(84),b(93),b(101),b(105),b(130),b(143),b(170)):
        if -4<=f-pt<4:c.wipe(im,f-pt)
    if f>=END-10: im=c.Image.blend(im,c.Image.new('RGB',im.size,c.INK),(f-END+10)/9)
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


def prepare(folder):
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
