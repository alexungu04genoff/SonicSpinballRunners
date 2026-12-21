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
    cut.meta.cache_clear()
    manifest = json.loads((cut.HERE/'shots.json').read_text())
    jobs = {job['name']: job for groups in manifest.values() for group in groups for job in group}
    check(sorted(edit.WORLD_ORDER) == list(range(8)) and
          sorted(edit.LOOK_ORDER) == list(range(21)), 'Missing or repeated appearance')
    for key,job in jobs.items():
        if 'theme' in job:
            check(job == cut.meta(key)['request'], f'Capture does not match manifest for {key}')
    steer = cut.meta('openhill')
    gate = edit.GATE
    reference = np.array(steer['trace'][:gate+1])
    check(steer['theme'] == 'green_hill' and reference[-1,10] > 300,
          'The next Act is not visible above the connector')
    for i,theme in enumerate(edit.WORLDS):
        key = 'icegate' if i == 7 else 'world'+str(i)
        shot = cut.meta(key)
        check((shot['board'],shot['next'],shot['theme'],shot['variant'],shot['seed']) ==
              ('Board 1','Board 2',theme,'default',197), f'{key}: wrong Endless course')
        trace = np.array(shot['trace'][:gate+1])
        check(shot['request']['plate'] == gate and trace.shape == reference.shape and
              np.allclose(trace,reference,rtol=0,atol=.01),
              f'{key}: camera, score or trajectory diverged before the hold')
    check(cut.meta('icegate')['trace'][645][8] == 1, 'Missing Act 2 entry on resume')

    check(len(edit.VARIANTS) == 21 and len(edit.SWAPS) == len(edit.WORLDS) == 8,
          'Incorrect number of worlds or authored appearances')
    for i,(theme,variant,_,_) in enumerate(edit.VARIANTS):
        shot = cut.meta('look'+str(i))
        check(dict(edit.appearance_names(theme)).get(variant),
              f'Missing appearance name for {theme}/{variant}')
        check(shot['variant'] == variant and shot['request']['theme'] == theme and
              shot['request']['plate'] == 365, f'Wrong appearance for {theme}/{variant}')
        check(np.allclose(shot['trace'][365][:10],cut.meta('look0')['trace'][365][:10],
                          rtol=0,atol=.01), f'{theme}/{variant}: mismatched freeze')

    check([165,'flipper',1] in steer['events'] and
          edit.source(edit.b(0)) == ('openhill',165), 'Missing opening flipper strike')
    check(edit.source(edit.b(15)) == ('openhill',580) and
          any(n == 580 and kind == 'score' and value[:3] == ['ring',32,2]
              for n,kind,value in steer['events']), 'Missing opening Ring combo')
    for cue,index in zip(edit.SWAPS,edit.WORLD_ORDER):
        check(edit.source(cue) == ('icegate' if index == 7 else 'world'+str(index),gate),
              'World change does not match the held frame')
    for cue,index in zip(edit.BEATS,edit.LOOK_ORDER):
        check(edit.source(cue) == ('look'+str(index),365),
              'Variant change does not match the held frame')
    for column in (12,13):
        axis = [steer['trace'][edit.source(f)[1]][column] for f in range(edit.b(1),edit.b(12))]
        check(min(axis)<0<max(axis),'Missing steering input or response')
    bridge = cut.route_data['bridge'][559:694]
    check(len(bridge) == 135 and not any(r[-1] for r in bridge) and
          bridge[67][1:5] == [0,2,'ice_cap','Board 1'] and
          bridge[68][1:5] == [1,0,'stardust_speedway','Board 9'],
          'The connected Act 3 crossing moved or waited on streaming')

    # One on-screen choice. The return to Green Hill is a separate run.
    hill = cut.meta(edit.HILL)
    chao = cut.meta(edit.CHOCO)
    for take,buddy in ((edit.HILL,'froggy'),(edit.CHOCO,'chocola')):
        draft = cut.meta(take)
        events = draft['events']
        check(draft['request']['second_board'] == 9 and
              [134,'draft',['chocola','omochao','froggy']] in events and
              [189,'pick',buddy] in events, f'Check the three Common choices in {take}')
    check(chao['request']['hud'] and not hill['request']['hud'] and
          hill['request']['theme']=='green_hill' and
          [190,'visitor',['BigTheCat','Board 9']] in hill['events'] and
          not any(k=='visitor' for _,k,_ in chao['events']) and
          any(k=='offer' and '30 extra points' in d for _,k,d in chao['events']),
          'Check the fishing visitor and Chocola card')
    for beat,n,kind,chain,bonus in [(79,80,'ring',2,0),(83,122,'bumper',3,0),
                                   (92,413,'ring',0,0),(93,430,'bumper',1,30),
                                   (96.25,479,'ring',1,0),(97,492,'bumper',2,30),
                                   (98,511,'ring',2,0),(100,547,'bumper',3,30),
                                   (100.5,550,'enemy',4,0)]:
        check(edit.source(edit.b(beat)) == (edit.CHOCO,n) and
              any(t==n and k=='score' and d[0]==kind and d[2]==chain and
                  d[3].get('chocola',0)==bonus for t,k,d in chao['events']),
              f'Missing on-beat {kind} at beat {beat}')
    check(sum(d[3].get('chocola',0) for t,k,d in chao['events'] if k=='score')==90,
          'Unexpected Chocola award total')
    frames = [edit.source(f) for f in range(edit.b(168),edit.LOGO)]
    check(all(k==edit.HILL for k,_ in frames) and
          all(0<=j-i<=2 for (_,i),(_,j) in zip(frames,frames[1:])),
          'Final shot must be one continuous pass through Green Hill')
    for beat,n,kind in [(171,413,'ring'),(172.5,430,'bumper'),(177,477,'flipper'),
                        (179,492,'bumper'),(182.5,534,'flipper'),(184,550,'enemy'),
                        (188,598,'flipper'),(190,621,'ring')]:
        check(edit.source(edit.b(beat)) == (edit.HILL,n) and
              any(t==n and (d[0] if k=='score' else k)==kind for t,k,d in hill['events']),
              f'Missing closing {kind} on beat {beat}')
    for beat,shot in zip((106,112,116),edit.SHOTS):
        take,n = edit.source(edit.b(beat))
        check(take == shot[2] and [n,'special',shot[4]] in cut.meta(take)['events'],
              f'{take}: Special moved off the beat')
    for f in range(48,edit.LOGO):
        if edit.b(143)<=f<edit.b(168): continue
        take,n = edit.source(f)
        check(take in jobs, f'Missing {take} in shots.json')
        theme = (cut.route_data[take][n][3] if take in cut.route_data
                 else cut.meta(take)['request']['theme'])
        check(theme in edit.WORLDS, f'Unannounced Zone at frame {f}')

    morph = json.loads((folder/'finale/morph.json').read_text())
    check(len(morph) == 90 and all(r[0] == i and r[4] for i,r in enumerate(morph))
          and morph[0][1] == 'Hover' and morph[-1][1] == 'Cyber Ball'
          and morph[0][2] == 0 and morph[-1][2] == 1
          and sum(0 < r[2] < 1 and r[3] for r in morph) >= 12
          and [53, 'launch', ''] in cut.meta('finale')['events'],
          'Sage must enter, finish her dissolve and launch on the same take')
    check(len(edit.CALLS) == len(cut.REVEAL) == 8 and
          set(cut.REVEAL) == {'sonic','tails','knuckles','amy','shadow','rouge','eggman','sage'},
          'Check trailer-only character masking')
    print('Verified 8 worlds, 21 looks, steering, crossings, one draft, wide Green Hill return, three Chocola awards, combo, Specials and Sage.', flush=True)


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
