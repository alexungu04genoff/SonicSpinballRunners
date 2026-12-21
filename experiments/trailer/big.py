"""Add one clipped fishing call to a finished Endless master without re-encoding video."""
import argparse
from pathlib import Path
import subprocess

import numpy as np

import cut
import edit
import remix


def add_call(music, voice):
    # The initial consonant leads the zoom. Cut the vowel on the first wide frame.
    frame = remix.RATE // cut.FPS
    zoom = remix.LEAD + edit.FISHING_FRAME
    start = (zoom - 4) * frame
    end = (zoom + len(edit.FISHING_ZOOM)) * frame
    raw = subprocess.check_output([
        'ffmpeg', '-v', 'error', '-t', '0.6', '-i', str(voice), '-ac', '1',
        '-ar', str(remix.RATE), '-f', 'f32le', '-'])
    take = np.frombuffer(raw, '<f4')
    positions = np.arange(end - start) * .83
    if len(take) <= positions[-1] or not np.max(np.abs(take)) > 0:
        raise ValueError('Expected the start of the English fishing call')
    y = np.interp(positions, np.arange(len(take)), take)
    y = np.tanh(3 * y / np.max(np.abs(y)))
    # Tame the top end after saturation and leave room for the guitar.
    y = .38*y + .62*np.convolve(y, np.ones(10)/10, mode='same')
    y *= .56 / np.max(np.abs(y))
    envelope = np.ones(len(y))
    envelope[:144] = np.linspace(0, 1, 144)
    envelope[-96:] = np.linspace(1, 0, 96)
    mixed = music.copy()
    mixed[start:end] += (y[:, None] - .84 * music[start:end]) * envelope[:, None]
    if not np.max(np.abs(mixed)) < 1:
        raise ValueError('Check mix headroom')
    print(f'Call on frames {zoom-4} through {end//frame-1}, zoom at {zoom}.')
    return mixed


def video_hash(path):
    return subprocess.check_output([
        'ffmpeg', '-v', 'error', '-xerror', '-i', str(path), '-map', '0:v:0',
        '-c:v', 'copy', '-f', 'hash', '-hash', 'sha256', '-'])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('movie', type=Path, help='Full resolution song-only trailer')
    parser.add_argument('mix', type=Path, help='Lossless mix.wav from the same build')
    parser.add_argument('song', type=Path, help='Original 176.65s recording')
    parser.add_argument('voice', type=Path, help='Local SADX English 1322.adx')
    parser.add_argument('output', type=Path, help='Separate external MP4')
    args = parser.parse_args()
    output = args.output.resolve()
    sources = (args.movie, args.mix, args.song, args.voice)
    if (output.suffix.lower() != '.mp4' or output.is_relative_to(cut.PROJECT)
            or output in (p.resolve() for p in sources)):
        parser.error('Choose an external output MP4 distinct from all inputs')

    remix.verify_audio(args.movie, args.song)
    remix.verify_audio(args.mix, args.song)
    mixed = add_call(remix.decode_stereo(args.mix), args.voice)
    subprocess.run([
        'ffmpeg', '-v', 'error', '-xerror', '-y', '-i', str(args.movie),
        '-f', 'f32le', '-ar', str(remix.RATE), '-ac', '2', '-i', 'pipe:0',
        '-map', '0:v:0', '-map', '1:a:0', '-c:v', 'copy', '-c:a', 'aac',
        '-b:a', '256k', '-movflags', '+faststart',
        '-metadata', 'title=Sonic Spinball Runners | Endless', str(output)],
        input=mixed.astype('<f4', copy=False).tobytes(), check=True)
    remix.verify_samples(output, mixed[remix.LEAD * remix.RATE // cut.FPS:])
    if video_hash(args.movie) != video_hash(output):
        raise ValueError('Video stream changed during audio replacement')
    print('Verified unchanged H.264 stream and final mix.')


if __name__ == '__main__':
    main()
