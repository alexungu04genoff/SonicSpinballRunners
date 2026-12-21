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
LEAD = 2 * cut.FPS
# At 30 fps each beat spans 11.25 frames. Anchor the first strike
# to the count-in and round absolute cues to avoid drift.
def beat(n):
    return round(93 + n * 11.25)


LOGO = beat(192)
END = beat(224)


def master(root):
    """Keep transients intact while leaving headroom for AAC encoding."""
    command = ['ffmpeg', '-y', '-hide_banner', '-nostats', '-i', str(root / 'score.wav')]
    target = 'loudnorm=I=-14:TP=-1.6:LRA=10'
    scan = subprocess.run(command + ['-af', target + ':print_format=json', '-f', 'null', '-'],
                          stderr=subprocess.PIPE, text=True, check=True).stderr
    stats, _ = json.JSONDecoder().raw_decode(scan[scan.rfind('{'):])
    gain = min(-14.0 - float(stats['input_i']), -1.6 - float(stats['input_tp']))
    print(f'Continuous mix, constant gain {gain:.2f} dB', flush=True)
    subprocess.run(command + ['-af', f'volume={gain:.2f}dB', '-ar', str(RATE), '-c:a', 'pcm_s16le',
                              str(root / 'mix.wav')], check=True)


def decode_stereo(file):
    raw = subprocess.check_output([
        'ffmpeg', '-v', 'error', '-xerror', '-threads', '1', '-filter_threads', '1',
        '-i', str(file), '-map', '0:a:0', '-vn', '-ac', '2',
        '-ar', str(RATE), '-f', 'f32le', '-'])
    return np.frombuffer(raw, '<f4').reshape(-1, 2)


def verify_audio(movie, recording):
    """Check time alignment through the AAC encode, including the last chord."""
    first = round(IN_POINT * RATE)
    length = END * RATE // cut.FPS
    verify_samples(movie, decode_stereo(recording)[first:first+length])


def verify_samples(movie, expected):
    """Compare every music window with a reference that excludes the silent warning."""
    length = END * RATE // cut.FPS
    lead = LEAD * RATE // cut.FPS
    actual = decode_stereo(movie)
    if len(expected) != length or not lead+length <= len(actual) <= lead+length+1024:
        raise ValueError('Unexpected duration for the continuous music cut')
    if np.max(np.abs(actual[:lead-1024])) > .0001:
        raise ValueError('Audio during the static warning')
    # Zero-lag correlation is insensitive to the single mastering gain.
    # Check every tenth of a second so a local skip cannot hide in the mean.
    src = expected.reshape(-1, RATE // 5)
    out = actual[lead:lead+length].reshape(src.shape)
    def dot(a,b):
        return np.einsum('ij,ij->i',a,b,dtype=np.float64)
    corr = dot(src,out) / np.maximum(1e-14,np.sqrt(dot(src,src)*dot(out,out)))
    if not np.all(corr > .93):
        raise ValueError(f'Check soundtrack continuity near {lead/RATE + np.argmin(corr)/10:.1f}s')
    print(f'Audio verified in {len(corr)} windows. Lowest correlation {min(corr):.4f}.')


def make_audio(root, recording):
    song = decode_stereo(recording)
    if abs(len(song) / RATE - 176.646) > .25:
        raise ValueError('This cut needs the 176.65s video mix. Check the in point for other masters.')

    length = END * RATE // cut.FPS
    start = round(IN_POINT * RATE)
    track = song[start:start + length].copy()

    # One uninterrupted excerpt. All editorial timing lives in the picture.
    # Preserve the original guitar decay. Only soften the file boundaries.
    edge = RATE // 100
    ramp = np.linspace(0, 1, edge, dtype=np.float32)[:, None]
    track[:edge] *= ramp
    track[-edge:] *= ramp[::-1]
    track = np.pad(track, ((LEAD * RATE // cut.FPS, 0), (0, 0)))
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE),
                    '-ac', '2', '-i', '-', '-c:a', 'pcm_f32le', str(root / 'score.wav')],
                   input=track.astype('<f4', copy=False).tobytes(), check=True)
    master(root)
