"""Triage flash candidates in a 30 fps SDR export. Not a compliance or medical test.

Use every frame, reduced spatially for screening. Report changes in global
brightness, local contrast reversals and transitions involving saturated red.
Reference: https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html
"""
import sys
import subprocess

import numpy as np


def screen(movie, width=320):
    height = width * 9 // 16
    size = (height, width)
    lut = np.arange(256, dtype=np.float32) / 255
    lut = np.where(lut <= .04045, lut / 12.92, ((lut + .055) / 1.055) ** 2.4)
    cmd = ['ffmpeg','-v','error','-xerror','-threads','2','-filter_threads','1','-i',movie,
           '-map','0:v:0','-vf',f'scale={width}:{height}:flags=area:in_color_matrix=bt709',
           '-pix_fmt','rgb24','-f','rawvideo','-']
    edges = np.zeros((30, 2, height, width), dtype=np.uint8)
    counts = np.zeros_like(edges[0])
    rows = []
    with subprocess.Popen(cmd, stdout=subprocess.PIPE) as pipe:
        while True:
            frame = pipe.stdout.read(width * height * 3)
            if not frame:
                break
            rgb = lut[np.frombuffer(frame, np.uint8).reshape(height, width, 3)]
            r, g, b = np.moveaxis(rgb, -1, 0)
            y = .2126729*r + .7151522*g + .0721750*b
            x = .4124564*r + .3575761*g + .1804375*b
            z = .0193339*r + .1191920*g + .9503041*b
            denom = np.maximum(1e-8, x + 15*y + 3*z)
            u, v = 4*x/denom, 9*y/denom
            red = (r >= .8*(r+g+b)) & (r > 0)
            n = len(rows)
            if n == 0:
                prev, last_red, pu, pv = y, red, u, v
                low = high = y
                direction = np.zeros(size, dtype=np.int8)

            # Hysteresis counts cumulative rises/falls even across several frames.
            rise = (low < .8) & (y-low >= .1) & (direction != 1)
            fall = (y < .8) & (high-y >= .1) & (direction != -1)
            direction[rise] = 1
            direction[fall] = -1
            low = np.where(fall, y, np.minimum(low, y))
            high = np.where(rise, y, np.maximum(high, y))
            red_step = (red | last_red) & ((u-pu)**2 + (v-pv)**2 > .04)
            head = edges[n % 30]
            counts -= head
            head[0] = rise | fall
            head[1] = red_step
            counts += head
            # Find concentrations of four or more potential flash pairs at
            # the same pixels over one second. A sliding window approximates
            # local area. This is not a calibrated viewing-angle measurement.
            crowded = []
            for count in counts:
                if count.max() < 8:
                    crowded.append(0.)
                    continue
                mask = count >= 8
                a, b = height//3, width//3
                area = np.pad(mask, ((1,0),(1,0))).cumsum(0,dtype=np.int32).cumsum(1,dtype=np.int32)
                hits = area[a:,b:] + area[:-a,:-b] - area[a:,:-b] - area[:-a,b:]
                crowded.append(hits.max()/(a*b))
            rows.append([y.mean(),abs(y.mean()-prev.mean()),(abs(y-prev)>=.1).mean(),
                         red_step.mean(),*crowded])
            prev, last_red, pu, pv = y, red, u, v
        if pipe.wait():
            raise ValueError('Decode failed')
    return np.array(rows)


if __name__ == '__main__':
    data = screen(sys.argv[1],int(sys.argv[2]) if len(sys.argv)>2 else 320)
    print(len(data),'frames screened at 30 fps')
    labels = ['mean luminance','global change','area changing by 0.1',
              'red step area','repeated contrast area','repeated red area']
    for label, series in zip(labels, data.T):
        peaks = []
        for n in np.argsort(-series):
            if all(abs(n-other)>10 for other in peaks):
                peaks.append(n)
            if len(peaks)==6 or series[n]==0: break
        print(label, ' '.join(f'{n/30:.2f}s={series[n]:.4f}' for n in peaks))
