"""Song-only cut for the creator's Green Hill Zone [Indie-Rock Remix] upload.

Supply the recording locally. The source timing here is for _EAVEbmW6rY,
including its opening seconds of camera audio. There are no added sounds.
"""
import json
import subprocess

import numpy as np

import cut

RATE = 48000
IN_POINT = 86.92
LEAD = 4 * cut.FPS
# At 30 fps each beat spans 11.25 frames. Anchor the first strike
# to the count-in and round absolute cues to avoid drift.
def beat(n):
    return round(93 + n * 11.25)


LOGO = beat(188)
END = beat(212)


def master(root):
    """Keep transients intact while leaving headroom for AAC encoding."""
    command = ['ffmpeg', '-y', '-hide_banner', '-nostats', '-i', str(root / 'score.wav')]
    target = 'loudnorm=I=-14:TP=-1.6:LRA=10'
    scan = subprocess.run(command + ['-af', target + ':print_format=json', '-f', 'null', '-'],
                          stderr=subprocess.PIPE, text=True, check=True).stderr
    stats, _ = json.JSONDecoder().raw_decode(scan[scan.rfind('{'):])
    measured = (f":measured_I={stats['input_i']}:measured_LRA={stats['input_lra']}"
                f":measured_TP={stats['input_tp']}:measured_thresh={stats['input_thresh']}"
                f":offset={stats['target_offset']}:linear=true:print_format=summary")
    subprocess.run(command + ['-af', target + measured, '-ar', str(RATE), '-c:a', 'pcm_s16le',
                              str(root / 'mix.wav')], check=True)


def make_audio(root, recording):
    # Decode to float so peaks above full scale in the source survive until mastering.
    raw = subprocess.check_output([
        'ffmpeg', '-v', 'error', '-threads', '1', '-filter_threads', '1',
        '-i', str(recording), '-map', '0:a:0', '-vn', '-ac', '2',
        '-ar', str(RATE), '-f', 'f32le', '-'])
    song = np.frombuffer(raw, '<f4').reshape(-1, 2)
    if abs(len(song) / RATE - 176.646) > .25:
        raise ValueError('This cut needs the 176.65s video mix. Check the in point for other masters.')

    length = END * RATE // cut.FPS
    start = round(IN_POINT * RATE)
    track = song[start:start + length].copy()

    def splice(cue, source_cue, fade, advance=0.):
        # Anchor in samples so even an eighth note retains its exact length.
        # Fade into the attack without mixing a second copy of the downbeat.
        m = round((beat(0) / cut.FPS + cue * 60 / 160 - advance) * RATE)
        n = m - round(fade * RATE)
        offset = start + round((source_cue - cue) * 60 / 160 * RATE)
        overlaps = np.linspace(0, np.pi / 2, m - n, dtype=np.float32)[:, None]
        track[n:m] *= np.cos(overlaps)
        track[n:m] += song[offset+n:offset+m] * np.sin(overlaps)
        track[m:] = song[offset+m:offset+length]

    # Borrow the four-bar guitar break from earlier in the same recording
    # for Big. Bring back the band on Chocola's first bumper. The eight
    # vocal calls keep their original relationship to the roster.
    splice(92, -32, .048)
    splice(108, 92, .12)
    # Skip five bars before the last guitar hit and let the delay ring out.
    splice(188, 192, .18, .03)
    track[:960] *= np.linspace(0, 1, 960)[:, None]
    tail = int(4.5 * RATE)
    track[-tail:] *= np.cos(np.linspace(0, np.pi / 2, tail))[:, None] ** 2
    track = np.pad(track, ((LEAD * RATE // cut.FPS, 0), (0, 0)))
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE),
                    '-ac', '2', '-i', '-', '-c:a', 'pcm_f32le', str(root / 'score.wav')],
                   input=track.astype('<f4', copy=False).tobytes(), check=True)
    master(root)
