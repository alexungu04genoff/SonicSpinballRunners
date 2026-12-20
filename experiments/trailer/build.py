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
    for i in edit.WORLDS:
        key = cut.zone(i)
        shot = cut.meta(key)
        check(shot['request']['board'] == 1, f'{key}: expected Board 1')
        a = np.array([row[:10] for row in shot['trace'][:297]])
        b = np.array([row[:10] for row in cut.meta('gh')['trace'][:297]])
        check(a.shape == b.shape and np.allclose(a, b, rtol=0, atol=.01),
              f'{key}: Ball, HUD or projection changed before the first hold')

    for i, variant in enumerate(['default', 'GH1', 'GH2', 'moonlit', 'GH3', 'hill_top']):
        shot = cut.meta('hill'+str(i) if i else 'daylight')
        check(shot['variant'] == variant and shot['request']['theme'] == 'green_hill',
              f'Wrong appearance for {variant}')
        check(np.allclose(shot['trace'][365][:10], cut.meta('daylight')['trace'][365][:10],
                          rtol=0, atol=.01), f'{variant}: mismatched freeze')

    steer = cut.meta('steer')
    check([139, 'flipper', 1] in steer['events'], 'Missing opening flipper strike')
    for column in (12, 13):
        axis = [r[column] for r in steer['trace'][182:272]]
        check(min(axis) < 0 < max(axis), 'Missing steering or steering response')
    bridge = cut.route_data['bridge'][522:702]
    check(len(bridge) == 180 and not any(r[-1] for r in bridge) and
          bridge[104][1:5] == [0,2,'ice_cap','Board 1'] and
          bridge[105][1:5] == [1,0,'stardust_speedway','Board 9'],
          'The connected Act 3 crossing moved or waited on streaming')

    events = cut.meta('newpond')['events']
    check([237, 'draft', ['chocola','omochao','froggy']] in events and
          [292, 'pick', 'froggy'] in events, 'Different reward hand')
    check(any(n == 220 and kind == 'score' and data[2] == 4 for n,kind,data in events),
          'Missing combo')
    check(any(n == 397 and kind == 'score' and data[3].get('froggy') == 31
              for n,kind,data in events), 'Missing real payout')
    for left,right,take,start,name,ability in edit.SHOTS:
        if ability:
            check(any(start <= n < start+edit.b(right)-edit.b(left) and kind == 'special'
                      and actor == name for n,kind,actor in cut.meta(take)['events']),
                  f'Missing {name} special')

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
    print('Verified both holds, flipper, steering, crossing, draft, payout, Specials and Sage.', flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path, help='External capture directory')
    parser.add_argument('output', type=Path, nargs='?', help='External MP4')
    parser.add_argument('--song', type=Path, help='Creator-supplied 176.65s Green Hill video mix')
    parser.add_argument('--screen', type=int, default=0, help='Godot index of the secondary display')
    parser.add_argument('--check', action='store_true', help='Verify existing takes only')
    parser.add_argument('--edit-only', action='store_true', help='Reuse the original Godot takes')
    parser.add_argument('--reuse-display', action='store_true', help='Reuse the rendered CRT plates')
    parser.add_argument('--preview', action='store_true', help='Quick 540p15 cut without CRT')
    args = parser.parse_args()
    folder = args.folder.resolve()
    if folder.is_relative_to(cut.PROJECT):
        parser.error('Choose an external capture directory')
    if args.check:
        verify_takes(folder)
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


if __name__ == '__main__':
    main()
