"""
Guildhold
The music and two longer sounds. The instruments are in make_sounds.py.

Usage:
    python make_music.py ./sounds

Dependencies:
    Python 3
    NumPy >= 1.20

Output:
    32000 Hz stereo music
    44100 Hz stereo effects
    Signed 16-bit PCM WAV

A small harp, a wooden flute and low bowed strings. Horns and a drum only in a raid.
"""

import sys
from pathlib import Path
import numpy as np
import make_sounds as s
from make_sounds import put, pluck, sustain, flute, horn, drum, rub, timber, frames, blank, edge, time

rng = s.rng


# ------------------------------------------------------------
# CHORDS
#
# Six strings, lowest first, as they lie under the hand.
# A dot is a string that is not played.
# ------------------------------------------------------------

CHORDS = {k: v.split() for k, v in {
    'D':    'D2 A2 D3 F#3 A3 D4',
    'D/F#': 'F#2 D3 A3 D4 F#4',
    'G':    'G2 D3 G3 B3 D4',
    'A':    'A2 E3 A3 C#4 E4',
    'A/C#': 'C#3 E3 A3 C#4 E4',
    'Asus': 'A2 E3 A3 D4 E4',
    'Bm':   'B2 F#3 B3 D4 F#4',
    'F#m':  'F#2 C#3 F#3 A3 C#4',
    'Em':   'E2 B2 E3 G3 B3 E4',
    'C':    'C3 G3 C4 E4 G4',
    'Am':   'A2 E3 A3 C4 E4'
}.items()}


# ------------------------------------------------------------
# PICKING
#
# One character for every eighth note of a bar.
# b is the lowest string of the chord, a the next one up.
# 1 to 4 count the strings from the top. A dot is a rest.
# Strings ring until the chord changes, as they would under a hand.
# ------------------------------------------------------------

STILL = 'b...3...'
SLOW  = 'b..32...'
OPEN  = 'b.3.2.3.'
ROLL  = 'b.32a.23'
WALK  = 'b.3a.2a.'
STEP  = 'b.2a3.a.'
WALTZ = 'b.32..'
AIRY  = 'b..2..'
JIG   = 'b.32a3'
LILT  = 'b.3a.2'


def picked(x, bars, tune, seconds, level=.40, drone=.055, tight=.94, lead='flute'):
    """
    bars: (chord, picking) for each bar, going round for ever.
    tune: (bar, eighth, note, eighths it lasts), played by the flute, or by a second harp.
    """
    width = len(bars[0][1])
    n = len(bars)*width
    step = seconds/n

    for i, (name, way) in enumerate(bars):
        strings = [v for v in CHORDS[name] if v != '.']
        # How far the hand holds this chord: to the next one that differs.
        hold = 1
        while bars[(i+hold) % len(bars)][0] == name and hold < 2:
            hold += 1

        for j, key in enumerate(way):
            if key == '.':
                continue

            note = strings[0] if key == 'b' else (
                strings[1] if key == 'a' else strings[-int(key)]
            )

            left = (hold*width-j)*step
            deep = key in 'ba'

            # A slow breath over four bars, a little lean on the first beat.
            gain = level * (
                1.02 if key == 'b' else (.70 if key == 'a' else .60)
            ) * (
                1-.09*np.cos(s.TAU*(i*width+j)/(4*width))
            ) * rng.uniform(.88, 1.08)

            put(
                x,
                (i*width+j)*step + rng.uniform(.004, .022) + .010*np.sin(s.TAU*i/4),
                pluck(note, min(4.6, left*tight+.30), .72 if deep else .55),
                gain,
                .20 if deep else .30, True
            )

    for bar, at, note, long_ in tune:
        put(
            x,
            (bar*width+at)*step + rng.uniform(.010, .034),
            pluck(note, min(4.4, long_*step+.55), .38) if lead == 'harp' else flute(note, long_*step*.97+.10),
            level*rng.uniform(1.02, 1.16)*(1.0 if lead == 'harp' else .40),
            -.22, True
        )

    # The low string: one long bow for every two bars, each reaching into the next.
    if drone:
        for i in range(0, len(bars), 2):
            root = [v for v in CHORDS[bars[i][0]] if v != '.'][0]
            low = root[:-1] + '2'
            put(
                x, i*width*step - .5 + (seconds if i == 0 else 0),
                sustain(low, min(2*width*step+1.6, .5*seconds)),
                drone, -.06, True
            )

            # and above it, further away, the third or fifth of the chord
            high = [v for v in CHORDS[bars[i][0]] if v != '.'][-2]
            put(
                x, i*width*step - .3 + (seconds if i == 0 else 0),
                sustain(high, min(2*width*step+1.2, .5*seconds)),
                drone*.55, .34, True
            )

    return x


# ------------------------------------------------------------
# THE GUILD TOWN
# "The Valley"
#
# D major. 72 seconds, 20 bars of 4/4. Four bars of harp, then the flute.
# ------------------------------------------------------------

VALLEY = (
    [('D', OPEN), ('G', SLOW), ('D', OPEN), ('A', SLOW)]
    + [('D', ROLL), ('A/C#', OPEN), ('Bm', ROLL), ('G', SLOW)]
    + [('D', ROLL), ('G', OPEN), ('Em', OPEN), ('A', SLOW)]
    + [('Bm', ROLL), ('G', ROLL), ('D/F#', OPEN), ('A', SLOW)]
    + [('G', ROLL), ('A', OPEN), ('D', SLOW), ('D', STILL)],
    [
        (4, 0, 'F#4', 3), (4, 3, 'G4', 1), (4, 4, 'A4', 4),
        (5, 0, 'E4', 3), (5, 4, 'A4', 4),
        (6, 0, 'D5', 3), (6, 3, 'C#5', 1), (6, 4, 'B4', 4),
        (7, 0, 'B4', 2), (7, 2, 'A4', 2), (7, 4, 'G4', 4),

        (8, 0, 'F#4', 3), (8, 3, 'G4', 1), (8, 4, 'A4', 4),
        (9, 0, 'B4', 4), (9, 4, 'D5', 4),
        (10, 0, 'E5', 3), (10, 3, 'D5', 1), (10, 4, 'B4', 4),
        (11, 0, 'A4', 7),

        (12, 0, 'D5', 3), (12, 3, 'E5', 1), (12, 4, 'F#5', 4),
        (13, 0, 'D5', 3), (13, 4, 'B4', 4),
        (14, 0, 'A4', 3), (14, 3, 'B4', 1), (14, 4, 'A4', 2), (14, 6, 'F#4', 2),
        (15, 0, 'E4', 7),

        (16, 0, 'G4', 2), (16, 2, 'A4', 2), (16, 4, 'B4', 4),
        (17, 0, 'A4', 2), (17, 2, 'G4', 2), (17, 4, 'E4', 4),
        (18, 0, 'D4', 8)
    ]
)


# ------------------------------------------------------------
# THE GUILD TOWN, LATE
# "Lamplight"
#
# B minor. 96 seconds, 20 bars of 4/4 at 50 beats a minute.
# Two harps and nothing else, for after dark. Many bars have only three notes in them.
# ------------------------------------------------------------

LAMPLIGHT = (
    [('Bm', SLOW), ('G', STILL), ('D', SLOW), ('A', STILL)]
    + [('Bm', OPEN), ('F#m', SLOW), ('G', OPEN), ('D', STILL)]
    + [('Em', OPEN), ('G', SLOW), ('Asus', SLOW), ('A', STILL)]
    + [('Bm', OPEN), ('G', SLOW), ('D', OPEN), ('A', SLOW)]
    + [('G', SLOW), ('A', STILL), ('Bm', SLOW), ('Bm', STILL)],
    [
        (2, 4, 'F#4', 4),
        (3, 0, 'E4', 6),
        (5, 2, 'C#5', 2), (5, 4, 'A4', 4),
        (6, 0, 'B4', 3), (6, 4, 'D5', 4),
        (7, 0, 'A4', 7),
        (8, 2, 'G4', 3), (8, 5, 'B4', 3),
        (9, 0, 'D5', 7),
        (10, 2, 'D5', 2), (10, 4, 'E5', 4),
        (11, 0, 'C#5', 7),
        (12, 0, 'D5', 3), (12, 3, 'C#5', 1), (12, 4, 'B4', 4),
        (13, 0, 'G4', 6),
        (14, 2, 'F#4', 2), (14, 4, 'A4', 4),
        (15, 0, 'E4', 6),
        (16, 0, 'D4', 3), (16, 4, 'G4', 4),
        (17, 0, 'E4', 6),
        (18, 0, 'D4', 3), (18, 3, 'C#4', 1), (18, 4, 'B3', 4)
    ]
)


# ------------------------------------------------------------
# THE GUILD TOWN, BUSY
# "Market Day"
#
# G major. 77 seconds, 32 bars of 6/8. An easy dance, never fast.
# ------------------------------------------------------------

def dance(start):
    return [(start+b, at, note, long_) for b, at, note, long_ in [
        (0, 0, 'G4', 2), (0, 2, 'B4', 1), (0, 3, 'D5', 3),
        (1, 0, 'E5', 2), (1, 2, 'D5', 1), (1, 3, 'C5', 3),
        (2, 0, 'B4', 2), (2, 2, 'A4', 1), (2, 3, 'G4', 3),
        (3, 0, 'A4', 5),
        (4, 0, 'G4', 2), (4, 2, 'B4', 1), (4, 3, 'D5', 3),
        (5, 0, 'E5', 2), (5, 2, 'G5', 1), (5, 3, 'E5', 3),
        (6, 0, 'D5', 2), (6, 2, 'C5', 1), (6, 3, 'A4', 3),
        (7, 0, 'G4', 5)
    ]]


FIRST = [('G', JIG), ('C', LILT), ('G', JIG), ('Asus', WALTZ), ('G', JIG), ('C', LILT), ('Am', JIG), ('G', WALTZ)]

MARKET = (
    [('G', JIG), ('C', LILT), ('G', JIG), ('G', WALTZ)]
    + FIRST
    + [('Em', JIG), ('C', LILT), ('G', JIG), ('Am', WALTZ), ('Em', JIG), ('C', LILT), ('Am', JIG), ('G', WALTZ)]
    + [('Em', LILT), ('C', JIG), ('G', LILT), ('G', WALTZ)]
    + FIRST,
    dance(4) + [
        (12, 0, 'E5', 3), (12, 3, 'B4', 3),
        (13, 0, 'C5', 2), (13, 2, 'D5', 1), (13, 3, 'E5', 3),
        (14, 0, 'D5', 3), (14, 3, 'B4', 3),
        (15, 0, 'A4', 5),
        (16, 0, 'E5', 2), (16, 2, 'F#5', 1), (16, 3, 'G5', 3),
        (17, 0, 'E5', 3), (17, 3, 'C5', 3),
        (18, 0, 'D5', 2), (18, 2, 'C5', 1), (18, 3, 'A4', 3),
        (19, 0, 'G4', 5)
    ] + dance(24)
)


# ------------------------------------------------------------
# THE TITLE
# "Guildhold"
#
# D major. 60 seconds, 16 bars of 3/4 at 48 beats a minute.
# The same few notes come back at the end of a raid.
# ------------------------------------------------------------

GUILDHOLD = (
    [('D', AIRY), ('D', WALTZ), ('G', WALTZ), ('A', WALTZ)]
    + [('Bm', WALTZ), ('G', WALTZ), ('D/F#', WALTZ), ('A', WALTZ)]
    + [('G', WALTZ), ('D', WALTZ), ('Em', WALTZ), ('A', WALTZ)]
    + [('Bm', WALTZ), ('G', WALTZ), ('A', WALTZ), ('D', AIRY)],
    [
        (1, 0, 'A4', 2), (1, 2, 'D5', 2), (1, 4, 'E5', 2),
        (2, 0, 'D5', 4), (2, 4, 'B4', 2),
        (3, 0, 'C#5', 2), (3, 2, 'A4', 4),
        (4, 0, 'F#5', 4), (4, 4, 'E5', 2),
        (5, 0, 'D5', 2), (5, 2, 'B4', 4),
        (6, 0, 'A4', 2), (6, 2, 'D5', 2), (6, 4, 'F#5', 2),
        (7, 0, 'E5', 5),
        (8, 0, 'G5', 3), (8, 3, 'F#5', 1), (8, 4, 'D5', 2),
        (9, 0, 'F#5', 2), (9, 2, 'A4', 4),
        (10, 0, 'G4', 2), (10, 2, 'B4', 2), (10, 4, 'D5', 2),
        (11, 0, 'C#5', 5),
        (12, 0, 'D5', 2), (12, 2, 'C#5', 2), (12, 4, 'B4', 2),
        (13, 0, 'B4', 2), (13, 2, 'D5', 4),
        (14, 0, 'C#5', 2), (14, 2, 'E5', 4),
        (15, 0, 'D5', 6)
    ]
)


# ------------------------------------------------------------
# A RAID
#
# Low strings and a drum climb through D minor in steps of 1.4 seconds.
# At 16.8 it turns to D major: horns, and the tune of the title.
# ------------------------------------------------------------

STEPS = ['D3', 'D3', 'F3', 'E3', 'D3', 'G3', 'F3', 'A3', 'A#3', 'A3', 'G3', 'E3']
CALLS = [(5.6, 'D4', 1.3), (7.0, 'F4', 1.3), (8.4, 'E4', 1.3), (11.2, 'F4', 1.3), (12.6, 'G4', 1.3), (14.0, 'A4', 2.5)]

HOME = [
    (16.80, 'A4', 1.4), (18.20, 'D5', 1.4), (19.60, 'E5', 1.4), (21.00, 'D5', 2.8), (23.80, 'B4', 1.4),
    (25.20, 'A4', 1.4), (26.60, 'D5', 1.4), (28.00, 'F#5', 2.8), (30.80, 'E5', 1.4), (32.20, 'D5', 4.0)
]

ROAD_HOME = [(16.80, 'D'), (21.00, 'G'), (25.20, 'D/F#'), (28.00, 'Bm'), (30.80, 'A'), (32.20, 'D')]


def raid():
    x = blank(38, 2)

    for i, note in enumerate(STEPS):
        at = i*1.4
        grow = .55+.045*i

        # Four short bows to a step, the first one leaning in.
        for j in range(4):
            put(x, at+.35*j, sustain(note, .42), (.16 if j == 0 else .09)*grow, -.24)
            put(x, at+.35*j, sustain(note[:-1]+'2', .46), (.17 if j == 0 else .10)*grow, .10)

        put(x, at, drum(58, 1.0), .34*grow, .05)
        if i >= 4:
            put(x, at+.70, drum(72, .6), .17*grow, -.12)
        if i >= 8:
            put(x, at+1.05, drum(72, .5), .15*grow, .16)

    for at, note, long_ in CALLS:
        put(x, at, horn(note, long_), .19, .28)

    put(x, 16.8, drum(52, 1.3), .52)

    for at, name in ROAD_HOME:
        strings = CHORDS[name]
        long_ = 4.6

        for j, note in enumerate(strings):
            put(x, at+.045*j, pluck(note, long_, .5), .34-.02*j, .24)
        for j, note in enumerate(strings[-3:]):
            put(x, at+1.4+.35*j, pluck(note, 2.2), .20, .24)

        put(x, at-.1, sustain(strings[0][:-1]+'2', 4.6), .080, -.08)
        put(x, at, sustain(strings[-2], 4.4), .040, .34)
        if at < 30:
            put(x, at, horn(strings[-3], 2.6), .10, .20)

    for at, note, long_ in HOME:
        put(x, at+.012, flute(note, long_), .20, -.24)

    top = 4.2*s.rms(x)
    return top*np.tanh(x/top)


# ------------------------------------------------------------
# REBUILD
#
# A guild town left to others, and a new one begun.
#
# 0.04-2.30    Four timbers laid against one another.
# 2.33-3.45    A small breath and a pause.
# 3.62         G4
# 4.49         A4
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

    # The first two notes of the original phrase.
    put(x, 3.62, pluck('G4', 1.69), .64, -.18)
    put(x, 4.49, pluck('A4', 1.86), .55, -.11)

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
# Render the collection
# ------------------------------------------------------------

def main(out):
    s.out = out
    out.mkdir(parents=True, exist_ok=True)

    s.SR = 32000
    for name, (bars, tune), seconds, level, wet, drone in [
        ('music_yard',   VALLEY,    72, -25, .34, .050),
        ('music_yard_2', LAMPLIGHT, 96, -26, .38, .050),
        ('music_yard_3', MARKET,    77, -25, .30, .036),
        ('music_title',  GUILDHOLD, 60, -24, .40, .065)
    ]:
        s.save(name, picked(blank(seconds, 2), bars, tune, seconds, drone=drone, lead='harp' if name == 'music_yard_2' else 'flute'), level, -9.4, wet, True)

    s.save('music_sunday', raid(), -23, -9.3, .36, fade=3.4)

    s.SR = 44100
    s.save('rebuild', rebuild(), -24, -6, .28, fade=.32)
    s.save('dark', dark(), -23, -5, .29, fade=.46)

    s.table()


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('Usage: python make_music.py OUTPUT_FOLDER')

    main(Path(sys.argv[1]))
