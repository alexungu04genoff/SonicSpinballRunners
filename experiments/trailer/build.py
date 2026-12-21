"""Record and edit the Green Hill reveal without changing a player profile."""
import argparse
import json
from pathlib import Path

import numpy as np

import cut
import edit
import record
import remix


def check(ok, message):
    if not ok:
        raise ValueError(message)


def verify_takes(folder):
    """Stop when a new game build no longer supports the locked edit."""
    edit.prepare(folder)
    manifest = json.loads((cut.HERE/'shots.json').read_text())
    jobs = {job['name']: job for groups in manifest.values() for group in groups for job in group}
    for key,job in jobs.items():
        if 'theme' in job:
            check(job == cut.meta(key)['request'], f'Capture does not match manifest for {key}')

    check(sorted(edit.WORLD_ORDER)==list(range(8)) and edit.WORLD_ORDER[-1]==6,
          'Save Tapestry Heights for the Zone reveal')
    reference=np.array(cut.meta('openhill')['trace'][:edit.GATE+1])
    check(reference[-1,10]>300, 'The next board should be in view at the hold')
    for cue,index in zip(edit.SWAPS,edit.WORLD_ORDER):
        key='heights' if index==6 else 'icegate' if index==7 else 'world'+str(index)
        shot=cut.meta(key)
        check((shot['board'],shot['next'],shot['theme'],shot['variant'],shot['seed']) ==
              ('Board 1','Board 2',edit.WORLDS[index],'default',197), f'{key}: wrong course')
        trace=np.array(shot['trace'][:edit.GATE+1])
        check(shot['request']['plate']==edit.GATE and
              np.allclose(trace,reference,rtol=0,atol=.01) and
              edit.source(cue)==(key,edit.GATE), f'{key}: divergent trajectory or visible ribbon')

    check(len(edit.VARIANTS)==len(set(edit.VARIANTS))==len(edit.BEATS)==24,
          'Need 24 distinct authored looks')
    for i,(theme,variant) in enumerate(edit.VARIANTS):
        key='dash'+str(i)
        shot=cut.meta(key)
        check(dict(edit.appearance_names(theme)).get(variant) and
              (shot['theme'],shot['variant'],shot['board'],shot['next'])==
              (theme,variant,'Board 1','Board 2'),f'{key}: wrong atmosphere or geometry')
        check(edit.source(edit.b(80+i))==(key,553+edit.b(80+i)-edit.b(80)),
              f'{key}: missing quarter note')
        if i:
            # Both sides of the wipe must depict the very same physics tick.
            before=cut.meta('dash'+str(i-1))['trace']
            start=553+edit.b(80+i)-edit.b(80)-4
            check(np.allclose(shot['trace'][start:start+8],before[start:start+8],
                              rtol=0,atol=.01),f'{key}: wipe would duplicate the Ball')
    check(cut.meta('dash0')['trace'][553][8]==0 and cut.meta('dash23')['trace'][-1][8]==1,
          'Missing crossing during the appearance comparison')

    def at_event(beat,key,tick,kind):
        check(edit.source(edit.b(beat))==(key,tick) and
              any(t==tick and (d[0] if k=='score' else k)==kind
                  for t,k,d in cut.meta(key)['events']),f'{key}: missing {kind} on beat {beat}')

    # The opening switches looks at the crown of the Loop. Verify both
    # sides describe the same moving Ball, controls and connected layout.
    green=cut.meta('green_loop')
    ice=cut.meta('ice_loop')
    check((green['theme'],ice['theme'])==('green_hill','ice_cap') and
          all(green[k]==ice[k] for k in ('board','next','seed')) and
          np.allclose(green['trace'][:202],ice['trace'][:202],rtol=0,atol=.01),
          'The Green Hill and Ice Cap loop takes must match')
    for take,left,right in [('ice_loop',edit.b(3.5),edit.b(12)),('green_loop',edit.b(177),edit.LOGO)]:
        shot=cut.meta(take)
        times=[edit.source(f)[1] for f in range(left,right)]
        check([70,'loop',True] in shot['events'] and [130,'loop',False] in shot['events']
              and times[0]<70<130<times[-1] and np.all(np.diff(times)<=3)
              and np.all(np.diff(times)>=0) and shot['trace'][-1][8]==2,
              f'{take}: preserve the full Loop and its exit')
    at_event(0,'green_loop',237,'flipper')
    at_event(1.5,'green_loop',261,'lane')
    at_event(2,'green_loop',266,'bumper')
    at_event(3,'green_loop',285,'bumper')
    at_event(4.5,'green_loop',70,'loop')
    at_event(7.5,'ice_loop',130,'loop')
    at_event(10,'ice_loop',169,'enemy')
    for channel in (12,13):
        axis=[green['trace'][edit.source(f)[1]][channel]
              for f in range(edit.b(0),edit.b(3.5))]
        check(min(axis)<0<max(axis),'Missing recorded steering or response')
    for beat,tick,kind in [(170,165,'flipper'),(172.5,363,'bumper'),(175,564,'enemy'),(176,580,'ring')]:
        at_event(beat,'openhill',tick,kind)
    pad=cut.meta('openhill')['trace']
    check(pad[573][11]>pad[571][11]+40,'Speed pad acceleration missing')
    for beat,tick,kind in [(182,130,'loop'),(185,169,'enemy'),(189,237,'flipper'),
                           (190.5,261,'lane'),(191,266,'bumper')]:
        at_event(beat,'green_loop',tick,kind)

    draft=cut.meta(edit.DRAFT)
    events=draft['events']
    check(draft['request']['hud'] and
          [134,'draft',['chocola','omochao','froggy']] in events and
          [189,'pick','froggy'] in events and [190,'visitor',['BigTheCat','Board 9']] in events and
          any(k=='offer' and d.startswith('Earn 20% more on lanes. Find Big fishing each Act.') for _,k,d in events),
          'Check the Common hand, Froggy choice and fishing visitor')
    used={edit.source(f)[1] for f in range(edit.b(12),edit.b(40))}
    check(draft['request']['hide_exit_marker'],'Unexpected striped exit marker')
    # Each approach reaches its smallest world Y at the backstop. Verify
    # clearance from the measured contacts, even if the edit is retimed.
    for approach in (range(59,134),range(282,500)):
        y={n:draft['trace'][n][2] for n in approach}
        check(min(y[n] for n in used.intersection(approach))-min(y.values())>48,
              'Cut away before the Ball meets the backstop')
    check(edit.FISHING_FRAME+len(edit.FISHING_ZOOM)==edit.b(31.5),
          'Return to the wide shot on the second lane approach')
    check(draft['trace'][122][3]==1114 and draft['trace'][188][8]==0 and
          draft['trace'][189][8]==1 and all(r[3]==1114 for r in draft['trace'][189:229]),
          'Keep the Act 1 score through the transfer')
    frames=[edit.source(f)[1] for f in range(edit.b(24),edit.b(27.5)+1)]
    check(set(range(189,229))<=set(frames),'Show the complete handoff to Act 2')
    for beat,tick,kind in [(14,80,'ring'),(16.5,122,'bumper'),(35,418,'lane'),
                           (35.5,426,'lane'),(36,430,'bumper'),(38.5,477,'flipper')]:
        at_event(beat,edit.DRAFT,tick,kind)
    check([(t,d[3]['froggy']) for t,k,d in events if k=='score' and 'froggy' in d[3]]
          ==[(418,31),(426,28)],'The two real lane bonuses should total 59')

    fly=np.array(cut.flight)
    check(fly.shape==(91,5) and set(fly[:,1])=={0,1,2} and
          np.all(np.diff(fly[:,0])==1) and np.all(np.diff(fly[:,4])<0),
          'The continuous Tapestry Heights camera must cross three boards')
    velocity=np.diff(fly[:,2:],axis=0)
    check(np.linalg.norm(velocity[0])<.01 and np.linalg.norm(velocity[-1])<.01
          and np.max(np.linalg.norm(np.diff(velocity,axis=0),axis=1))<.025,
          'The camera must ease into and out of the matched Tapestry Heights take')
    for i,link in enumerate(edit.ROUTES):
        mid=edit.CROSS[link]
        rows=cut.route_data[link][mid-79:mid+79]
        destination=[('stardust_speedway','Board 9'),('casino_night','Board 14')][i]
        check(len(rows)==158 and not any(r[-1] for r in rows) and
              all(r[1:5]==[0,2,'ice_cap','Board 1'] for r in rows[:79]) and
              all(r[1:5]==[1,0,*destination] for r in rows[79:]) and
              edit.source(edit.b(62+12*i))==(link,mid),f'Check the {link} crossing')
    for beat,shot in zip((105,111,116,127),(*edit.SHOTS[:3],edit.SHOTS[-1])):
        key,n=edit.source(edit.b(beat))
        check(key==shot[2] and [n,'special',shot[4]] in cut.meta(key)['events'],
              f'{key}: Special missed the accent')
    for f in range(48,edit.LOGO):
        if edit.b(143)<=f<edit.b(168): continue
        take,n=edit.source(f)
        theme=(cut.route_data[take][n][3] if take in cut.route_data
               else cut.meta(take)['request']['theme'])
        check(theme in edit.WORLDS,f'Unexpected Zone at frame {f}')

    morph=json.loads((folder/'finale/morph.json').read_text())
    check(len(morph)==90 and all(r[0]==i and r[4] for i,r in enumerate(morph))
          and morph[0][1]=='Hover' and morph[-1][1]=='Cyber Ball'
          and morph[0][2]==0 and morph[-1][2]==1
          and sum(0<r[2]<1 and r[3] for r in morph)>=12
          and [53,'launch',''] in cut.meta('finale')['events'],
          'Sage must enter, finish her dissolve and launch on the same take')
    grid=json.loads((folder/'grid/mask.json').read_text())
    allowed={'TEAM SONIC','TEAM DARK','TEAM ROSE'}
    check(grid['slots']==21 and grid['reveal']==jobs['grid']['reveal']==cut.REVEAL and
          cut.REVEAL==['sonic','tails','knuckles','shadow','rouge','amy','silver','sage']
          and all(set(h)<=allowed|{'???'} for h in grid['headers']) and
          set(grid['headers'][-1])==allowed|{'???'} and grid['headers'][-1].count('???')==4,
          'Check the 13 mystery slots and four masked team headings')
    print('Verified two Loops, Froggy, the handoff, 8 Zones, 24 moving looks, both routes, '
          'four Specials, Sage and the masked roster.', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path, help='External capture directory')
    parser.add_argument('output', type=Path, nargs='?', help='External MP4')
    parser.add_argument('--song', type=Path, help='Creator-supplied 176.65s Green Hill video mix')
    parser.add_argument('--screen', type=int, default=0, help='Godot index of the secondary display')
    parser.add_argument('--check', action='store_true', help='Verify takes and optionally check the soundtrack of an existing MP4')
    parser.add_argument('--edit-only', action='store_true', help='Reuse the original Godot takes')
    parser.add_argument('--reuse-display', action='store_true', help='Reuse the rendered CRT plates')
    parser.add_argument('--preview', action='store_true', help='Quick 540p15 cut without CRT')
    args = parser.parse_args()
    folder = args.folder.resolve()
    if folder.is_relative_to(cut.PROJECT):
        parser.error('Choose an external capture directory')
    if args.check:
        verify_takes(folder)
        if args.output and args.song:
            remix.verify_audio(args.output, args.song)
        return
    if not args.output or args.output.suffix.lower() != '.mp4' or args.output.resolve().is_relative_to(cut.PROJECT):
        parser.error('Choose an external output MP4')
    if not args.song or not args.song.is_file() or args.output.resolve() == args.song.resolve():
        parser.error('Supply --song with a recording distinct from the output')
    if args.reuse_display and not args.edit_only:
        parser.error('--reuse-display requires --edit-only')
    if not args.edit_only:
        groups = json.loads((cut.HERE/'shots.json').read_text())
        for method,batches in groups.items():
            for batch in batches:
                record.record(folder, batch, screen=args.screen, sparse=method == 'sparse')
    verify_takes(folder)
    remix.make_audio(folder, args.song)
    if not (args.preview or args.reuse_display):
        record.record(folder, [edit.display_job()], screen=args.screen, sparse=True)
    edit.encode(args.output, args.preview)
    if not args.preview:
        remix.verify_audio(args.output, args.song)


if __name__ == '__main__':
    main()
