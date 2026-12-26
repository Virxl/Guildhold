"""
Guildhold
Measures every sound, since nobody can listen while it is being made.

Usage:
    python measure_sounds.py ./sounds

LUFS     loudness as people hear it (ITU-R BS.1770, silence left out)
harsh    share of the energy between 2 and 5 kHz, in percent, where the ear tires first
low      share below 150 Hz, which small speakers cannot play
ends     the first and last samples, and for a loop the jump over the seam against a usual step
"""

import sys
import wave
from pathlib import Path
import numpy as np

LOOPS = ('music_', 'fire_loop', 'night_loop')
ONCE = ('music_sunday', 'music_win')


def read(path):
    with wave.open(str(path)) as w:
        n, rate = w.getnchannels(), w.getframerate()
        return np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, n).T / 32768, rate


def weight(f):
    """The K curve: a shelf of 4 dB for the head, and less of the low end."""
    s = 2j*np.pi*f
    w = 2*np.pi*1681.97
    vh, vb, q = 10**(3.99984/20), 10**(3.99984/20*.4996667), .7071752
    shelf = (vh*s*s + vb*w/q*s + w*w) / (s*s + w/q*s + w*w)
    w = 2*np.pi*38.1355
    q = .5003270
    return np.abs(shelf * s*s/(s*s + w/q*s + w*w))


def lufs(x, rate):
    n = x.shape[1]
    y = np.fft.irfft(np.fft.rfft(x)*weight(np.fft.rfftfreq(n, 1/rate)), n)
    size, hop = min(n, int(.4*rate)), int(.1*rate)
    power = np.concatenate([[0], np.cumsum((y*y).sum(axis=0) * (2 if len(x) == 1 else 1))])   # mono comes out of both speakers
    at = np.arange(0, n-size+1, hop)
    p = (power[at+size]-power[at])/size
    p = p[p > 10**(-6.9309)]
    if not len(p):
        return -99.
    p = p[p > p.mean()*.1]
    return -.691+10*np.log10(p.mean())


def measure(path):
    x, rate = read(path)
    n = x.shape[1]
    f = np.fft.rfftfreq(n, 1/rate)
    e = (np.abs(np.fft.rfft(x))**2).sum(axis=0)
    share = lambda a, b: 100*e[(f >= a) & (f < b)].sum()/e.sum()
    if path.stem.startswith(LOOPS) and path.stem not in ONCE:
        step = np.median(np.abs(np.diff(x[:, :rate*4])), axis=1)
        ends = 'seam %.1fx' % (np.abs(x[:, 0]-x[:, -1])/np.maximum(step, 1/32768)).max()
    else:
        ends = 'ends %.4f %.4f' % (np.abs(x[:, 0]).max(), np.abs(x[:, -1]).max())
    return dict(name=path.stem, sec=n/rate, lufs=lufs(x, rate), peak=20*np.log10(max(1e-9, np.abs(x).max())),
                low=share(0, 150), mid=share(150, 2000), harsh=share(2000, 5000), top=share(5000, rate), ends=ends, mb=path.stat().st_size/1e6)


if __name__ == '__main__':
    rows = [measure(p) for p in sorted(Path(sys.argv[1]).glob('*.wav'))]
    print('name             sec   LUFS   peak    low    mid  harsh    top   MB  ends')
    for r in rows:
        print('{name:14}{sec:6.1f}{lufs:7.1f}{peak:7.1f}{low:7.1f}{mid:7.1f}{harsh:7.2f}{top:7.2f}{mb:5.1f}  {ends}'.format(**r))
    print('%d files, %.1f MB' % (len(rows), sum(r['mb'] for r in rows)))
