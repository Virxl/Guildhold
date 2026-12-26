"""
Guildmoor
The music, and the sounds that have notes in them. The basic instruments are in make_sounds.py.

Usage:
    python make_music.py ./sounds [names]

Dependencies:
    Python 3
    NumPy >= 1.20

Output:
    24000 Hz stereo music (nothing here reaches above 8 kHz), 44100 Hz stereo effects
    Signed 16-bit PCM WAV; Godot packs it to a fifth on import (QOA)

A small harp, a lute with double strings, a wooden flute, a bowed viol, soft strings and a hand drum.
Horns and the big drum only for a raid and its end.

Every piece has a written tune with a first and a second part, and comes back dressed differently each time:
who plays the tune, who answers below it, how the hand picks, whether the drum plays. In between it rests.
"""

import sys
from pathlib import Path
import numpy as np
import make_sounds as s
from make_sounds import put, pluck, sustain, flute, horn, drum, rub, timber, frames, blank, edge, time, rise, hz
from measure_sounds import lufs

LOUD = -23.0        # every piece, in LUFS


# ------------------------------------------------------------
# CHORDS
#
# Up to six strings, lowest first, as they lie under the hand.
# ------------------------------------------------------------

CHORDS = {k: v.split() for k, v in {
    'D':    'D2 A2 D3 F#3 A3 D4',
    'D/F#': 'F#2 D3 A3 D4 F#4',
    'G':    'G2 D3 G3 B3 D4',
    'G/B':  'B2 D3 G3 B3 D4',
    'A':    'A2 E3 A3 C#4 E4',
    'A/C#': 'C#3 E3 A3 C#4 E4',
    'Asus': 'A2 E3 A3 D4 E4',
    'Bm':   'B2 F#3 B3 D4 F#4',
    'F#m':  'F#2 C#3 F#3 A3 C#4',
    'Em':   'E2 B2 E3 G3 B3 E4',
    'C':    'C3 G3 C4 E4 G4',
    'F':    'F2 C3 F3 A3 C4 F4',
    'Am':   'A2 E3 A3 C4 E4',
    'Dm':   'D2 A2 D3 F3 A3 D4',
    'Gm':   'G2 D3 G3 A#3 D4',
    'A#':   'A#2 F3 A#3 D4 F4'
}.items()}


# ------------------------------------------------------------
# PICKING
#
# One character for every eighth note of a bar.
# b is the lowest string of the chord, a the next one up.
# 1 to 4 count the strings from the top. A dot is a rest.
# ------------------------------------------------------------

HANDS = {
    # four in a bar
    'still': ['b...3...', 'b.3.....', 'b...2...'],
    'slow':  ['b..32...', 'b.3.2...', 'b..3.2..', 'b...3.2.'],
    'open':  ['b.3.2.3.', 'b.3.1.2.', 'b..32.3.', 'b.3.2...'],
    'roll':  ['b.32a.23', 'b.3a2.3.', 'ba32.123', 'b.32a.3.'],
    'walk':  ['b.3a.2a3', 'b.2a3.a.', 'b.3a2.a3', 'b.2a3...'],
    # three in a bar, or six
    'airy':  ['b..2..', 'b.3...', 'b...2.'],
    'waltz': ['b.32..', 'b.3.2.', 'b.32.3', 'b.3.1.'],
    'flow':  ['ba3231', 'b.3213', 'ba32.3', 'b.323.'],
    'jig':   ['b.32a3', 'b.3a.2', 'b.31a2', 'b.32.3'],
}

# d is the low middle of the drum, t the rim, . nothing; small letters are softer
DRUMS = {
    'soft4': ['d.....t.', 'd...t...'],
    'step4': ['D..td.t.', 'D..td..t', 'D..td.t.', 'D.t.d.tt'],
    'soft3': ['d.....', 'd...t.'],
    'step3': ['D.t.t.', 'D.t.tt'],
    'jig':   ['D.td.t', 'D.td..', 'D.td.t', 'D.tdtt'],
}


def midi(note):
    return round(69+12*np.log2(hz(note)/440))


def name(m):
    return 'C C# D D# E F F# G G# A A# B'.split()[m % 12]+str(m//12-1)


def read(tune, width):
    """'A4/2 D5/1 r/5 | ...' to (bar, eighth, note, eighths it lasts). Every bar has to add up."""
    out = []
    for bar, part in enumerate(p for p in tune.split('|') if p.strip()):
        at = 0
        for word in part.split():
            note, long_ = word.split('/')
            if note != 'r':
                out.append((bar, at, note, float(long_)))
            at += float(long_)
        assert at == width, (bar, part)
    return out


# ------------------------------------------------------------
# INSTRUMENTS that only the music uses
# ------------------------------------------------------------

def lute(note, s_):
    """Two gut strings to a note, a hair apart, played nearer the bridge than the harp: more wood, a shorter ring."""
    t = time(s_)
    y = np.zeros_like(t)
    f0 = hz(note)

    for cents, late in [(-2.2, 0), (2.6, .004)]:
        f = f0*2**(cents*s.rng.uniform(.7, 1.3)/1200)
        for k in range(1, 20):
            g = f*k*np.sqrt(1+.00006*k*k)
            if g > 6800:
                break
            a = np.sin(np.pi*.21*k)/k**1.45/(1+(g/2600)**2)
            a *= 1+.55*np.exp(-((g-230)/80)**2)+.30*np.exp(-((g-520)/150)**2)
            d = 1.05*(220/f0)**.42/(1+.20*(k-1))
            y += a*np.sin(s.TAU*g*np.maximum(0, t-late))*(.6*np.exp(-t/(.30*d))+.4*np.exp(-t/d))

    y[:frames(.02)] += .02*rub(.02, 500, 2400, .001, .018)
    return y*edge(t, .003, min(.35, .4*s_))


def viol(note, s_):
    """One bowed string: a soft start, a slow vibrato that comes in late, a body that answers at three places."""
    f = hz(note)*s.rng.uniform(.9988, 1.0012)
    t = time(s_)
    late = rise((t-.25)/.6)
    phase = s.TAU*f*t+late*(.0042*f/5.2)*np.sin(s.TAU*5.2*t+s.rng.uniform(0, 6))-.25*np.exp(-t/.05)
    y = np.zeros_like(t)
    bow = .80+.20*np.sin(np.pi*np.clip(t/s_, 0, 1))

    for k in range(1, 18):
        g = f*k
        if g > 6000:
            break
        a = 1/k**1.05/(1+(g/1900)**2)
        a *= .55+.9*np.exp(-((g-290)/110)**2)+.8*np.exp(-((g-560)/170)**2)+.35*np.exp(-((g-1250)/300)**2)
        y += a*bow**(1+.25*k)*np.sin(k*phase+.4*k)

    y += .018*s.air(s_, 700, 2600)*bow
    return y*edge(t, min(.11, .3*s_), min(.28, .4*s_))


def choir(note, s_):
    """Six soft strings on one note, none quite together."""
    f0 = hz(note)
    t = time(s_)
    y = np.zeros_like(t)

    for _ in range(4):
        f = f0*2**(s.rng.uniform(-6, 6)/1200)
        phase = s.TAU*f*t+(.0030*f/5)*np.sin(s.TAU*s.rng.uniform(4.4, 5.6)*t+s.rng.uniform(0, 6))+s.rng.uniform(0, 6)
        for k in range(1, 11):
            if f*k > 4200:
                break
            y += np.sin(k*phase)/k**1.15/(1+(f*k/1300)**2)

    y += .10*s.air(s_, 400, 1800)
    return .30*y*edge(t, min(.75, .35*s_), min(1.2, .40*s_))


def hand(kind):
    """A frame drum on the knee."""
    if kind == 'd':
        t = time(.7)
        f = 92*s.rng.uniform(.985, 1.015)
        y = np.sin(s.TAU*(f*t+1.6*(1-np.exp(-t/.03))))*np.exp(-t/.15)+.35*np.sin(s.TAU*1.59*f*t)*np.exp(-t/.08)
        y += .22*np.sin(s.TAU*2.14*f*t)*np.exp(-t/.06)
        return (y+.10*rub(.7, 200, 1400, .002, .1)*np.exp(-t/.02))*edge(t, .004, .2)
    t = time(.2)
    y = sum(a*np.sin(s.TAU*f*t+s.rng.uniform(0, 6))*np.exp(-t/d) for f, a, d in [(372, .5, .035), (548, .4, .028), (811, .22, .02)])
    return (y+.20*rub(.2, 500, 3000, .001, .05)*np.exp(-t/.014))*edge(t, .002, .08)


KEPT = {}


def play(what, note, seconds, takes=2):
    """The same note is made twice at most, and then used again: a player has only so many ways to play it."""
    key = (what.__name__, note, round(seconds, 1), int(s.rng.integers(takes)))
    if key not in KEPT:
        KEPT[key] = what(note, max(.2, key[2]))
    return KEPT[key]


# ------------------------------------------------------------
# PUTTING A PIECE TOGETHER
# ------------------------------------------------------------

LEVEL = {'flute': .40, 'viol': .46, 'harp': .98, 'lute': .74, 'horn': .24}
WITH = {'flute': flute, 'viol': viol, 'harp': pluck, 'lute': lute, 'horn': horn}
SIDE = {'flute': -.26, 'viol': .20, 'harp': -.18, 'lute': .24, 'horn': .30}


def above(rest, tune, over, start=0., end=None):
    """How much the tune has to be turned up or down to stand so many dB over what plays under it, from start to end."""
    a, b = frames(start), frames(end) if end else rest.shape[1]
    return 10**((lufs(rest[:, a:b], s.SR)+over-lufs(tune[:, a:b], s.SR))/20)


def piece(sections, width, eighth):
    """
    sections: dicts with
        bars   the chords, 'D | G | A/C# ...'
        tune   see read(), or nothing
        lead   who plays it, and up: how many octaves higher
        under  who plays a second voice below it, from the notes of the chord
        hands  how the chords are picked, by which: harp or lute
        pad    how loud the strings are, drum: a line of DRUMS, gain: the whole section
    """
    total = sum(len(q['bars'].split('|')) for q in sections)
    seconds = total*width*eighth
    x, wet = blank(seconds, 2), blank(seconds, 2)
    tunes = []
    here = 0
    voices = [57, 62, 66]

    def lean(bar):        # a slow breath over four bars, and time that gives a little at the end of a phrase
        return .014*np.sin(s.TAU*bar/8)

    for q in sections:
        chords = [CHORDS[c.strip()] for c in q['bars'].split('|')]
        gain = q.get('gain', 1.)*(1 if q.get('tune') else 1.55)        # without a tune the hand plays out
        by = q.get('by', 'harp')
        pick = HANDS[q['hands']] if q.get('hands') else None

        for i, strings in enumerate(chords):
            start = (here+i)*width*eighth+lean(here+i)
            same = i+1 < len(chords) and chords[i+1] == strings
            last = i == len(chords)-1

            # ---- the hand on the strings
            if pick:
                way = pick[(i % 4)] if len(pick) > 3 else pick[i % len(pick)]
                for j, key in enumerate(way):
                    if key == '.' or (last and j > width*.7):
                        continue
                    note = strings[0] if key == 'b' else strings[1] if key == 'a' else strings[-int(key)]
                    left = ((2 if same else 1)*width-j)*eighth
                    a = (.95 if key == 'b' else .66 if key == 'a' else .60)*(1-.10*np.cos(s.TAU*(i*width+j)/(4*width)))
                    put(x, start+j*eighth+s.rng.uniform(.003, .018),
                        play(WITH[by], note, min(4.2 if by == 'harp' else 2.6, left+.35)),
                        .40*gain*a*s.rng.uniform(.86, 1.08)*(.78 if by == 'harp' else .80), .16 if key in 'ba' else .30, True)

            # ---- soft strings: the nearest notes of the chord, so that every voice moves as little as it can
            pad = q.get('pad', .05)
            if pad:
                have = {midi(n) % 12 for n in strings}
                near = []
                for v in voices:
                    tones = [m for m in range(52, 72) if m % 12 in have and m not in near]
                    near.append(min(tones, key=lambda m: (abs(m-v), m)))
                voices = sorted(near)
                long_ = width*eighth
                for v, side in zip(voices, (-.45, .05, .5)):
                    put(wet, start-.35, play(choir, name(v), long_+1.1), pad*gain, side, True)
                root = midi(strings[0])
                put(wet, start-.25, play(choir, name(root+12 if root < 40 else root), long_+1.0), pad*1.25*gain, -.05, True)

            # ---- the drum
            if q.get('drum'):
                lines = DRUMS[q['drum']]
                for j, key in enumerate(lines[i % len(lines)]):
                    if key == '.':
                        continue
                    kind = key.lower()
                    k = (kind, int(s.rng.integers(4)))
                    if k not in KEPT:
                        KEPT[k] = hand(kind)
                    put(x, start+j*eighth+s.rng.uniform(0, .008), KEPT[k],
                        gain*(.30 if key == 'D' else .19 if key == 'd' else .10)*s.rng.uniform(.8, 1.1), .02 if kind == 'd' else -.14, True)

        # ---- the tune, and a second voice under its longer notes
        if q.get('tune'):
            lead = q.get('lead', 'flute')
            song = blank(seconds, 2)
            for bar, at, note, long_ in read(q['tune'], width):
                m = midi(note)+12*q.get('up', 0)
                start = (here+bar)*width*eighth+at*eighth+lean(here+bar)+s.rng.uniform(.004, .022)
                ring = long_*eighth
                held = min(4.2, ring+.9) if lead in ('harp', 'lute') else ring*.96+.12
                strong = 1.08 if at == 0 else 1.0 if at == width/2 else .92
                put(song, start, play(WITH[lead], name(m), held), .40*gain*LEVEL[lead]*strong*s.rng.uniform(.94, 1.06), SIDE[lead], True)

                if q.get('under') and long_ >= 2:
                    have = {midi(n) % 12 for n in chords[bar]}
                    low = [m-d for d in (4, 3, 5, 8, 9, 7) if (m-d) % 12 in have]
                    if low:
                        u = q['under']
                        put(song, start+.012, play(WITH[u], name(low[0]), min(4.2, ring+.9) if u in ('harp', 'lute') else ring*.96+.12),
                            .40*gain*LEVEL[u]*.55, -SIDE[lead], True)

            tunes.append((song, here*width*eighth, (here+len(chords))*width*eighth, 1.5 if lead in ('harp', 'lute') else 2.5))
            assert len(q['tune'].strip().strip('|').split('|')) == len(chords)

        here += len(chords)

    # The tune always stands a little over the rest, whoever plays it.
    rest = x+wet
    out = rest.copy()
    for song, a, b, over in tunes:
        out += song*above(rest, song, over, a, b)
    return out


def hall(x, wet, long_=.55, loop=True):
    """A larger, softer room than the one for the effects. For a loop its tail runs on into the beginning."""
    n = x.shape[1]
    t = time(3.0)
    out = x.copy()
    for c in range(2):
        h = s.rng.normal(size=len(t))*np.exp(-t/long_)*rise((t-.018)/.05)
        spec = np.fft.rfft(h)
        f = np.fft.rfftfreq(len(t), 1/s.SR)
        h = np.fft.irfft(spec/(1+(f/2300)**2)*(1-np.exp(-(f/220)**2)), len(t))
        h /= np.sqrt(np.sum(h*h))
        size = n if loop else n+len(t)
        send = .72*x[c]+.28*x[1-c]
        out[c] += wet*np.fft.irfft(np.fft.rfft(send, size)*np.fft.rfft(h, size), size)[:n]
    return out


def master(name_, x, wet, loop=True, loud=LOUD, fade=.035, long_=.55):
    """Room, less of the deepest tones, a soft ceiling, and the same loudness for all."""
    x = hall(x, wet, long_, loop)
    n = x.shape[1]
    f = np.fft.rfftfreq(n, 1/s.SR)
    curve = (f/48)**4/(1+(f/48)**4)*(1-.42*np.exp(-(f/120)**4))*(1+2.0*rise((f-900)/2200))        # clear on small speakers too
    x = np.fft.irfft(np.fft.rfft(x)*curve, n)
    top = 4.6*s.rms(x)
    x = top*np.tanh(x/top)
    level = loud-lufs(x, s.SR)+s.db(s.rms(x))
    s.save(name_, x, level, -9, 0, loop, fade)


# ------------------------------------------------------------
# DAY: "The Valley"   D major, 4/4, 60 bars, 171 seconds
# ------------------------------------------------------------

V1 = '''A4/2 D5/1 E5/1 F#5/3 E5/1 | D5/2 B4/2 G4/4 | A4/2 D5/1 C#5/1 D5/2 F#5/2 | E5/6 r/2
      | F#5/3 E5/1 D5/2 B4/2 | B4/2 D5/2 G5/4 | F#5/2 E5/1 D5/1 E5/2 B4/2 | A4/6 r/2'''
V1c = 'D | G | D/F# | A | Bm | G | Em | A'
V2 = '''A4/2 D5/1 E5/1 F#5/3 E5/1 | D5/2 B4/2 G4/4 | A4/2 D5/1 C#5/1 D5/2 A5/2 | F#5/6 r/2
      | G5/2 F#5/1 E5/1 D5/2 B4/2 | C#5/2 D5/1 E5/1 A4/4 | D5/6 r/2 | r/8'''
V2c = 'D | G | D/F# | Bm | G | A | D | D'
V3 = '''B4/3 A4/1 G4/2 B4/2 | A4/6 r/2 | D5/3 C#5/1 B4/2 F#4/2 | B4/6 r/2
      | B4/3 D5/1 G5/2 F#5/2 | F#5/2 E5/1 D5/1 A4/4 | G4/2 B4/2 E5/2 D5/2 | C#5/4 E5/4'''
V3c = 'G | D/F# | Bm | Bm | G | D/F# | Em | A'
V4 = '''r/2 E4/1 G4/1 B4/4 | D5/3 C#5/1 B4/4 | C5/2 B4/1 A4/1 G4/4 | B4/6 r/2
      | r/2 E4/1 G4/1 B4/2 E5/2 | D5/3 E5/1 F#5/4 | G5/2 F#5/1 E5/1 D5/2 B4/2 | A4/6 r/2'''
V4c = 'Em | Bm | C | G | Em | D/F# | G | A'

VALLEY = [
    dict(bars='D | G | D | A', hands='open', pad=.03, gain=.85),
    dict(bars=V1c, tune=V1, hands='open', lead='flute', pad=.04),
    dict(bars=V2c, tune=V2, hands='roll', lead='flute', under='viol', pad=.05),
    dict(bars=V3c, tune=V3, hands='slow', lead='viol', pad=.055),
    dict(bars=V2c, tune=V2, hands='walk', lead='flute', under='viol', pad=.05, drum='step4'),
    dict(bars=V4c, tune=V4, hands='slow', lead='lute', pad=.06, gain=.90),
    dict(bars=V3c, tune=V3, hands='roll', by='lute', lead='flute', under='viol', pad=.05, drum='soft4'),
    dict(bars=V2c, tune=V2, hands='open', lead='harp', pad=.04, gain=.92)
]


# ------------------------------------------------------------
# DAY: "Market Day"   G major, 6/8, 92 bars, 166 seconds
# ------------------------------------------------------------

M1 = '''G4/2 A4/1 B4/2 D5/1 | E5/2 D5/1 C5/2 E5/1 | D5/2 B4/1 G4/2 B4/1 | A4/5 r/1
      | G4/2 A4/1 B4/2 D5/1 | E5/2 G5/1 E5/2 C5/1 | D5/2 C5/1 A4/2 F#4/1 | G4/5 r/1'''
M1c = 'G | C | G | D | G | C | D | G'
M2 = '''E5/3 G5/2 F#5/1 | E5/2 D5/1 C5/3 | D5/2 B4/1 D5/2 G5/1 | F#5/2 E5/1 D5/3
      | E5/3 G5/2 F#5/1 | E5/2 C5/1 E5/2 G5/1 | F#5/2 E5/1 D5/2 A4/1 | B4/2 A4/1 G4/3'''
M2c = 'Em | C | G | D | Em | C | D | G'
M3 = '''A4/2 C5/1 E5/3 | D5/2 B4/1 G4/3 | A4/2 C5/1 F5/2 E5/1 | E5/5 r/1
      | E5/2 A5/1 G5/2 E5/1 | D5/2 E5/1 B4/3 | A4/2 B4/1 C5/2 A4/1 | D5/5 r/1'''
M3c = 'Am | Em | F | C | Am | Em | D | D'

MARKET = [
    dict(bars='G | C | G | D', hands='jig', by='lute', pad=.0, drum='soft3', gain=.9),
    dict(bars=M1c, tune=M1, hands='jig', by='lute', lead='flute', pad=.03, drum='soft3'),
    dict(bars=M1c, tune=M1, hands='jig', by='lute', lead='flute', under='viol', pad=.04, drum='jig'),
    dict(bars=M2c, tune=M2, hands='waltz', by='lute', lead='viol', pad=.05, drum='jig'),
    dict(bars=M1c, tune=M1, hands='flow', lead='harp', pad=.04, gain=.92),
    dict(bars='G | C | G | G', hands='airy', pad=.045, gain=.85),
    dict(bars=M3c, tune=M3, hands='waltz', lead='viol', pad=.06, gain=.92),
    dict(bars=M3c, tune=M3, hands='flow', lead='flute', under='viol', pad=.055, drum='soft3'),
    dict(bars=M2c, tune=M2, hands='jig', by='lute', lead='flute', under='harp', pad=.05, drum='jig'),
    dict(bars=M1c, tune=M1, hands='jig', by='lute', lead='lute', pad=.03, drum='soft3', gain=.95),
    dict(bars=M1c, tune=M1, hands='jig', by='lute', lead='flute', under='viol', pad=.05, drum='jig'),
    dict(bars=M2c, tune=M2, hands='waltz', lead='flute', pad=.05, gain=.94),
    dict(bars='G | C | D | G', hands='airy', pad=.045, gain=.80)
]


# ------------------------------------------------------------
# EVENING: "Hearth"   G major, 3/4, 68 bars, 163 seconds
# ------------------------------------------------------------

H1 = '''D4/2 G4/2 B4/2 | B4/3 A4/1 G4/2 | E4/2 G4/2 C5/2 | A4/5 r/1
      | D5/3 B4/1 G4/2 | E5/2 C5/2 G4/2 | A4/2 B4/1 C5/1 E5/2 | D5/5 r/1'''
H1c = 'G | Em | C | D | G/B | C | Am | D'
H2 = '''D4/2 G4/2 B4/2 | E5/3 D5/1 B4/2 | C5/2 E5/2 G5/2 | D5/5 r/1
      | C5/2 B4/1 A4/1 E4/2 | F#4/2 A4/2 D5/2 | G4/5 r/1 | r/6'''
H2c = 'G | Em | C | G/B | Am | D | G | G'
H3 = '''E5/3 F#5/1 G5/2 | F#5/2 D5/2 B4/2 | C5/2 E5/2 D5/1 C5/1 | B4/5 r/1
      | C5/3 B4/1 A4/2 | B4/2 G4/2 E4/2 | A4/2 C5/2 E5/2 | D5/5 r/1'''
H3c = 'Em | Bm | C | G | Am | Em | Am | D'

HEARTH = [
    dict(bars='G | C | G | D', hands='airy', by='lute', pad=.04, gain=.85),
    dict(bars=H1c, tune=H1, hands='waltz', by='lute', lead='viol', pad=.045),
    dict(bars=H2c, tune=H2, hands='waltz', by='lute', lead='viol', under='harp', pad=.05),
    dict(bars=H3c, tune=H3, hands='flow', lead='flute', pad=.055),
    dict(bars=H3c, tune=H3, hands='waltz', by='lute', lead='flute', under='viol', pad=.055, drum='soft3'),
    dict(bars=H2c, tune=H2, hands='flow', lead='lute', pad=.05, gain=.92),
    dict(bars='C | G/B | Am | G', hands='airy', pad=.06, gain=.85),
    dict(bars=H1c, tune=H1, hands='waltz', by='lute', lead='flute', under='viol', pad=.055, drum='soft3'),
    dict(bars=H2c, tune=H2, hands='waltz', by='lute', lead='viol', under='flute', pad=.055, drum='soft3'),
    dict(bars='C | G/B | D | G', hands='airy', by='lute', pad=.05, gain=.80)
]


# ------------------------------------------------------------
# NIGHT: "Lamplight"   B minor, 4/4 and slow, 48 bars, 187 seconds. Many bars have only three notes in them.
# ------------------------------------------------------------

L1 = '''r/8 | r/8 | r/4 F#4/4 | E4/6 r/2 | r/8 | r/2 C#5/2 A4/4 | B4/4 D5/4 | A4/7 r/1'''
L1c = 'Bm | G | D | A | Bm | F#m | G | D'
L2 = '''r/2 G4/3 B4/3 | D5/7 r/1 | r/2 D5/2 E5/4 | C#5/7 r/1 | D5/3 C#5/1 B4/4 | G4/6 r/2 | r/2 F#4/2 A4/4 | E4/6 r/2'''
L2c = 'Em | G | Asus | A | Bm | G | D | A'
L3 = '''D4/3 r/1 G4/4 | E4/6 r/2 | D4/3 C#4/1 B3/4 | r/8'''
L3c = 'G | A | Bm | Bm'
L4 = '''r/2 B4/2 D5/4 | C#5/3 B4/1 A4/4 | G4/2 A4/2 B4/4 | F#4/6 r/2 | r/2 G4/2 B4/4 | A4/3 G4/1 F#4/4 | E4/2 F#4/2 G4/4 | F#4/6 r/2'''
L4c = 'G | A | Em | Bm | G | D/F# | Em | F#m'

LAMPLIGHT = [
    dict(bars=L1c, tune=L1, hands='still', lead='harp', pad=.05),
    dict(bars=L2c, tune=L2, hands='slow', lead='harp', pad=.055),
    dict(bars=L4c, tune=L4, hands='still', lead='viol', pad=.06, gain=.88),
    dict(bars=L3c, tune=L3, hands='slow', lead='harp', pad=.05),
    dict(bars=L1c, tune=L1, hands='slow', lead='lute', pad=.055, gain=.95),
    dict(bars=L4c, tune=L4, hands='slow', lead='flute', pad=.06, gain=.84),
    dict(bars=L3c, tune=L3, hands='still', lead='harp', pad=.05, gain=.9)
]


# ------------------------------------------------------------
# THE TITLE: "Guildmoor"   D major, 3/4, 46 bars, 138 seconds
# The same few notes come back when a raid is won.
# ------------------------------------------------------------

G1 = '''A4/2 D5/2 E5/2 | D5/4 B4/2 | C#5/2 A4/4 | F#5/4 E5/2 | D5/2 B4/4 | A4/2 D5/2 F#5/2 | E5/5 r/1
      | G5/3 F#5/1 D5/2 | F#5/2 A4/4 | G4/2 B4/2 D5/2 | C#5/5 r/1 | D5/2 C#5/2 B4/2 | B4/2 D5/4 | C#5/2 E5/4 | D5/6'''
G1c = 'D | G | A | Bm | G | D/F# | A | G | D | Em | A | Bm | G | A | D'
G2 = '''B4/2 D5/2 F#5/2 | E5/4 C#5/2 | D5/3 C#5/1 B4/2 | A4/5 r/1 | G4/2 B4/2 E5/2 | F#5/3 E5/1 D5/2 | E5/4 B4/2 | C#5/6'''
G2c = 'Bm | A | G | D/F# | Em | D | Em | A'

GUILDMOOR = [
    dict(bars='D | D | G | A', hands='airy', pad=.045, gain=.85),
    dict(bars=G1c, tune=G1, hands='waltz', lead='flute', pad=.05),
    dict(bars=G2c, tune=G2, hands='flow', lead='viol', pad=.06),
    dict(bars=G1c, tune=G1, hands='flow', lead='flute', under='horn', pad=.07, drum='soft3'),
    dict(bars='D | G | A | D', hands='airy', pad=.05, gain=.85)
]


# ------------------------------------------------------------
# A RAID
#
# Low strings and a drum climb through D minor in steps of 1.4 seconds, and more join every few steps.
# At 16.8 it turns to D major: horns, and the tune of the title. The game relies on that moment.
# ------------------------------------------------------------

STEPS = [('D3', 'Dm'), ('D3', 'Dm'), ('F3', 'F'), ('E3', 'A'), ('D3', 'Dm'), ('G3', 'Gm'),
         ('F3', 'F'), ('A3', 'Dm'), ('A#3', 'A#'), ('A3', 'F'), ('G3', 'Gm'), ('E3', 'A')]
CALLS = [(5.6, 'D4', 1.3), (7.0, 'D4', 1.3), (8.4, 'F4', 1.3), (9.8, 'A4', 1.3), (11.2, 'F4', 1.3), (12.6, 'A4', 1.3), (14.0, 'A#4', 1.3), (15.4, 'A4', 1.4)]

HOME = [
    (16.80, 'A4', 1.4), (18.20, 'D5', 1.4), (19.60, 'E5', 1.4), (21.00, 'D5', 2.8), (23.80, 'B4', 1.4),
    (25.20, 'A4', 1.4), (26.60, 'D5', 1.4), (28.00, 'F#5', 2.8), (30.80, 'E5', 1.4), (32.20, 'D5', 4.0)
]
ROAD_HOME = [(16.80, 'D', 4.2), (21.00, 'G', 4.2), (25.20, 'D/F#', 2.8), (28.00, 'Bm', 2.8), (30.80, 'A', 1.4), (32.20, 'D', 4.6)]


def raid():
    x = blank(38, 2)

    for i, (note, chord) in enumerate(STEPS):
        at = i*1.4
        grow = .50+.050*i

        # Eight short bows to a step: strong, weak, weak, strong, weak, weak, strong, weak.
        for j, a in enumerate([1, .45, .5, .85, .45, .5, .8, .5]):
            if i < 2 and j % 2:
                continue
            put(x, at+.175*j, play(viol, note, .3), .17*a*grow, -.24)
            put(x, at+.175*j, play(viol, note[:-1]+'2', .3), .20*a*grow, .12)

        # The chord above it, from the third step on, higher after the eighth.
        if i >= 2:
            for v in [n for n in CHORDS[chord] if n[-1] in ('34' if i < 8 else '4')][-3:]:
                put(x, at-.1, play(choir, v, 1.8), .055*grow, .35)
        if i >= 8:
            put(x, at-.1, play(choir, CHORDS[chord][-2][:-1]+'5', 1.8), .040*grow, -.4)

        put(x, at, drum(58, 1.0), .36*grow, .05)
        if i >= 3:
            put(x, at+.70, drum(72, .6), .20*grow, -.12)
        if i >= 6:
            for j in (3, 6):
                put(x, at+.175*j, drum(84, .5), .15*grow, .16)
        if i >= 8:
            for j in (2, 4, 7):
                put(x, at+.175*j, hand('t'), .12*grow, -.2)

    for i in range(14):        # a roll into the turn
        put(x, 15.4+.1*i, drum(66, .4), .05+.016*i, .1)

    for at, note, long_ in CALLS:
        put(x, at, horn(note, long_), .13+.006*at, .28)

    put(x, 16.8, drum(52, 1.3), .55)

    for at, chord, long_ in ROAD_HOME:
        strings = CHORDS[chord]
        for j, note in enumerate(strings):
            put(x, at+.045*j, pluck(note, 4.2, .4), .30-.02*j, .24)
        for j in range(1, round(long_/.35)):
            if at < 32:
                put(x, at+.35*j, play(pluck, strings[-1-(j % 3)], 1.8), .20, .24)
        for n in strings[-3:]:
            put(x, at-.1, choir(n, long_+1), .060, -.3)
        put(x, at-.1, viol(strings[0], long_+.3), .16, .05)
        put(x, at, horn(strings[-3], min(2.6, long_)), .11, .20)
        put(x, at, drum(58, 1.0), .30)
        for k in range(1, round(long_/1.4)):
            put(x, at+1.4*k, drum(62, .9), .20)

    tune = blank(38, 2)
    for at, note, long_ in HOME:
        put(tune, at+.012, flute(note, long_), .17, -.24)
        put(tune, at+.020, viol(note, long_), .15, -.10)
        put(tune, at+.010, horn(name(midi(note)-12), long_), .13, .26)

    return x+tune*above(x, tune, 1.5, 17, 35)


def victory():
    """Nine seconds: the horns call, the tune answers in four notes, one long chord."""
    x = blank(9.6, 2)
    q = .42
    for at, chord, long_ in [(0, 'D', 3*q), (3*q, 'G', 3*q), (6*q, 'A', 3*q), (9*q, 'D', 4.6)]:
        strings = CHORDS[chord]
        for j, n in enumerate(strings):
            put(x, at+.03*j, pluck(n, 3.6, .4), .32, .24)
        for n in strings[-3:]:
            put(x, max(0, at-.05), choir(n, long_+.6), .085, -.3)
            put(x, at, horn(n, long_*.95), .115, .24)
        put(x, at, viol(strings[0], long_), .20)
        put(x, at, drum(58, 1.1), .42)
        if at < 9*q:
            put(x, at+2*q, drum(74, .6), .22, -.1)
            put(x, at+2.5*q, drum(74, .6), .16, .1)
    tune = blank(9.6, 2)
    for at, note, long_ in [(0, 'A4', 1), (1, 'D5', 1), (2, 'E5', 1), (3, 'D5', 1.5), (4.5, 'E5', .5), (5, 'G5', 1), (6, 'F#5', 1), (7, 'E5', 1), (8, 'C#5', 1), (9, 'D5', 8)]:
        put(tune, at*q, flute(note, long_*q+.05), .20, -.24)
        put(tune, at*q, viol(note, long_*q+.05), .17, -.08)
        put(tune, at*q, horn(name(midi(note)-12), long_*q+.03), .15, .2)
    x += tune*above(x, tune, 1.5, 0, 6)
    for i, n in enumerate(['D5', 'F#5', 'A5', 'D6']):
        put(x, 9*q+.35+.16*i, pluck(n, 3), .20, .3*(-1)**i)
    return x


# ------------------------------------------------------------
# REBUILD
#
# A guild town left to others, and a new one begun.
#
# 0.04-2.30    Four timbers laid against one another.
# 2.33-3.45    A small breath and a pause.
# 3.62         A4
# 4.49         D5
#
# Leave the phrase unfinished. The next town supplies the rest.
# ------------------------------------------------------------

def rebuild():
    x = np.zeros((2, frames(6.4)))

    # Each plank slides, lands at one end, then settles
    # against the stack. The stack grows heavier.
    for at, f, a, pan, gap in [
        (.28,  174, .47, -.39, .083),
        (.81,  149, .55,  .28, .061),
        (1.24, 131, .49, -.14, .047),
        (1.86, 109, .62,  .09, .072)
    ]:

        put(
            x, at-.24,
            rub(.29, 170, 1210, .19, .085),
            .105*a, pan
        )

        put(x, at, timber(f), a, pan)

        put(
            x, at+gap,
            timber(.81*f),
            .56*a, -pan
        )

        put(
            x, at+gap+.095,
            timber(204),
            .13*a, .15
        )

    # Air between the old place and the new.
    put(x, 2.33, rub(
        1.12, 210, 1260, .44, .68
    ), .046, -.06)

    put(x, 2.52, rub(
        .76, 820, 2400, .25, .51
    ), .012, .17)

    # The first two notes of the title. They also fit the horns of a new rank, which may sound over them.
    put(x, 3.62, pluck('A4', 1.69), .64, -.18)
    put(x, 4.49, pluck('D5', 1.86), .55, -.11)

    return x


# ------------------------------------------------------------
# DARK
#
# A storm comes in.
#
# Three gusts, each lower and longer than the last, sand against a wall of boards,
# and a shutter that knocks twice. One low E is left at the end.
# ------------------------------------------------------------

def dark():
    x = np.zeros((2, frames(5)))

    for at, pan, long_, low, high, gain in [
        (0,    -.55, 2.3, 140, 900, .20),
        (.75,   .50, 2.7,  95, 620, .25),
        (1.55, -.20, 3.3,  60, 420, .27)
    ]:
        put(x, at, rub(long_, low, high, .42*long_, .56*long_), gain, pan)
        put(x, at+.12, rub(long_-.3, 900, 3600, .5*long_, .4*long_), .026, -pan)

    for at, gain in [(1.32, .26), (1.71, .15)]:
        put(x, at, timber(138), gain, .35)

    put(x, .34, sustain('E2', 4.6), .20, 0)

    return x


# ------------------------------------------------------------
# GOOD THINGS THAT HAPPEN
#
# All in D or G, like the music they are heard over. The rarer, the longer and the fuller.
# ------------------------------------------------------------

def bells(note, s_, a=1.):
    """A small bell, struck softly."""
    f = hz(note)
    return a*s.strike(s_, [(f, .5, .55), (f*1.003, .3, .5), (f*2.0, .16, .30), (f*2.76, .07, .15), (f*4.07, .015, .06)], .004)


def message():        # somebody wrote in the chat: two soft taps on a small wooden bar
    x = blank(.7)
    for at, f in [(0, 587.3), (.11, 784)]:
        put(x, at, s.strike(.5, [(f, 1, .10), (f*2.76, .10, .03), (f*.5, .25, .08)], .004), .6)
    return x


def bonus():          # a business reaches a level that multiplies it: coins, then three quick notes up
    x = blank(2.0)
    put(x, 0, timber(208), .40)
    for i, f in enumerate([1174.7, 1480, 1760]):
        put(x, .03+.06*i, s.strike(.5, [(f, .22, .13), (f*1.004, .14, .11), (f*2, .05, .06)], .003), .5)
    for i, n in enumerate(['D4', 'A4', 'D5', 'F#5']):
        put(x, .10+.085*i, pluck(n, 1.7, .4), .42+.05*i)
    put(x, .355, bells('D6', 1.5), .16)
    return x


def opened():         # a new business: three pegs are driven, the sign goes up, a warm chord
    x = blank(3.0)
    for at, f, a in [(0, 172, .70), (.24, 158, .66), (.48, 143, .85)]:
        put(x, at, timber(f), a)
        put(x, at+.004, s.strike(.2, [(910, .13, .05), (1540, .06, .03)], .002), a)
    put(x, .60, rub(.3, 120, 800, .06, .22), .06)
    for i, n in enumerate(['G2', 'D3', 'G3', 'B3', 'D4', 'G4']):
        put(x, .74+.035*i, lute(n, 2.1), .30)
    for n in ['G3', 'B3', 'D4']:
        put(x, .70, choir(n, 2.0), .11)
    put(x, 1.02, flute('D5', .22), .15)
    put(x, 1.22, flute('G5', .9), .17)
    return x


def pet():            # a pet joins: a short whistle that asks, and a warm answer
    x = blank(2.4)
    t = time(.30)
    for at, f, g in [(0, 1046, 1568), (.24, 1174, 1760)]:
        y = np.sin(s.TAU*(f*t+(g-f)*t*t/.6))*(.9+.1*np.sin(s.TAU*22*t))
        put(x, at, y*edge(t, .03, .16), .16)
    for i, n in enumerate(['G4', 'B4', 'D5']):
        put(x, .60+.12*i, pluck(n, 1.6), .46)
    put(x, .60, pluck('G3', 1.7), .40)
    put(x, .84, bells('G5', 1.4), .13)
    return x


def find():           # a rare find: a lid opens, the harp runs up, small bells stay in the air
    x = blank(4.2)
    put(x, 0, timber(150), .40)
    put(x, .03, rub(.34, 180, 900, .10, .20), .07)
    for i, n in enumerate(['D3', 'A3', 'D4', 'E4', 'F#4', 'A4', 'B4', 'D5', 'F#5', 'A5']):
        put(x, .28+.075*i, pluck(n, 2.8, .45), .26+.016*i)
    for n in ['D3', 'A3', 'D4', 'F#4']:
        put(x, .60, choir(n, 3.2), .13)
    for i, n in enumerate(['A5', 'D6', 'F#6', 'D6', 'A6']):
        put(x, 1.06+.19*i, bells(n, 1.7), .15-.012*i)
    return x


def fall():           # the boss goes down: knees, then the whole weight, then stones that settle
    x = blank(3.8)
    t = time(1.6)
    for at, f, a in [(0, 74, .50), (.30, 60, .62), (.74, 46, 1.25)]:
        put(x, at, (np.sin(s.TAU*(f*t+3.4*(1-np.exp(-t/.09))))+.35*np.sin(s.TAU*2*f*t))*np.exp(-t/(.16+.12*a))*edge(t, .014, .4), .62*a)
        put(x, at, rub(.8, 160, 900, .012, .7)*np.exp(-time(.8)/.16), .50*a)
        put(x, at+.01, timber(150+.6*f), .62*a)
    put(x, .80, rub(2.4, 60, 420, .2, 2.0), .22)
    for _ in range(16):
        at = 1.0+1.7*s.rng.uniform(0, 1)**1.4
        put(x, at, timber(s.rng.uniform(140, 420)), s.rng.uniform(.10, .30)*(3.1-at)/2)
    return x


def crown():          # a new rank after starting again: the largest sound there is, and still no shock
    x = blank(8.0, 2)
    for at, chord, long_, a in [(0, 'D', .72, .55), (.70, 'G', .72, .68), (1.40, 'A', 1.0, .80), (2.40, 'D', 4.6, 1)]:
        strings = CHORDS[chord]
        for n in strings[-3:]+[strings[0][:-1]+'3']:
            put(x, at, horn(n, long_), .13*a, .25)
            put(x, max(0, at-.05), choir(n, long_+.8), .10*a, -.3)
        for j, n in enumerate(strings):
            put(x, at+.03*j, pluck(n, 3.4, .4), .26*a, .2)
        put(x, at, drum(58, 1.1), .46*a)
    for i in range(6):
        put(x, 1.80+.1*i, drum(68, .4), .05+.03*i)
    tune = blank(8.0, 2)
    for at, n, long_ in [(0, 'A4', .7), (.70, 'D5', .7), (1.40, 'C#5', .5), (1.90, 'E5', .5), (2.40, 'F#5', 3.4)]:
        put(tune, at, flute(n, long_), .19, -.2)
        put(tune, at, viol(n, long_), .16, -.1)
        put(tune, at, horn(name(midi(n)-12), long_), .13, .2)
    x += tune*above(x, tune, 1.5, 0, 6)
    for i, n in enumerate(['D5', 'A5', 'D6', 'F#6', 'A6', 'D6', 'F#6']):
        put(x, 2.55+.24*i, bells(n, 2.0), .10, .5*(-1)**i)
    return x


EVENTS = {            # how loud in LUFS, how much room, how long it fades
    'message': (message, -26, .14, .10),
    'bonus':   (bonus, -22, .28, .35),
    'open':    (opened, -21, .28, .5),
    'pet':     (pet, -22, .30, .4),
    'find':    (find, -21, .36, .8),
    'fall':    (fall, -19.5, .28, .6),
    'crown':   (crown, -19.5, .40, 1.4)
}


# ------------------------------------------------------------
# Render the collection
# ------------------------------------------------------------

PIECES = {        # sections, eighths in a bar, seconds for one, how much room
    'music_yard':    (VALLEY,    8, .357, .34),
    'music_yard_3':  (MARKET,    6, .300, .28),
    'music_evening': (HEARTH,    6, .400, .36),
    'music_yard_2':  (LAMPLIGHT, 8, .487, .44),
    'music_title':   (GUILDMOOR, 6, .500, .42)
}


def make(what, seed):
    s.rng = np.random.default_rng(seed)        # so that a change to one leaves the others as they are
    KEPT.clear()
    s.SR = 24000

    if what in PIECES:
        sections, width, eighth, wet = PIECES[what]
        x = piece(sections, width, eighth)
        master(what, x, wet)
    elif what == 'music_sunday':
        master(what, raid(), .34, False, LOUD+1.5, 3.4)
    elif what == 'music_win':
        master(what, victory(), .36, False, LOUD+2, 1.6)
    else:
        s.SR = 44100
        if what in EVENTS:
            sound, loud, wet, fade = EVENTS[what]
            s.save(what, sound(), 0, -6, wet, fade=fade, loud=loud)
        if what == 'rebuild':
            s.save('rebuild', rebuild(), -24, -6, .28, fade=.32)
        elif what == 'dark':
            s.save('dark', dark(), -23, -5, .29, fade=.46)


ALL = list(PIECES)+['music_sunday', 'music_win', 'rebuild', 'dark']+list(EVENTS)


def main(out, names):
    s.out = out
    out.mkdir(parents=True, exist_ok=True)
    for what in names or ALL:
        make(what, 400+ALL.index(what))
    s.table()


if __name__ == '__main__':
    if len(sys.argv) < 2:
        raise SystemExit('Usage: python make_music.py OUTPUT_FOLDER [names]')

    main(Path(sys.argv[1]), sys.argv[2:])
