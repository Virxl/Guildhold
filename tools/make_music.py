"""
Twelve Riders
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

All of it is one or two steel-strung guitars, picked slowly, over a low bowed string
that is only just there. No whistle, no drum.
"""

import sys
from pathlib import Path
import numpy as np
import make_sounds as s
from make_sounds import put, pluck, sustain, rub, timber, frames, blank, edge, time

rng = s.rng


# ------------------------------------------------------------
# CHORDS
#
# Six strings, lowest first, as they lie under the hand.
# A dot is a string that is not played.
# ------------------------------------------------------------

CHORDS = {k: v.split() for k, v in {
    'Em':    'E2 B2 E3 G3 B3 E4',
    'Em7':   'E2 B2 D3 G3 B3 E4',
    'G':     'G2 B2 D3 G3 B3 D4',
    'G/B':   '. B2 D3 G3 B3 D4',
    'Cadd9': '. C3 E3 G3 D4 E4',
    'C':     '. C3 E3 G3 C4 E4',
    'D':     '. . D3 A3 D4 F#4',
    'D/F#':  'F#2 A2 D3 A3 D4 F#4',
    'Dsus':  '. A2 D3 A3 D4 G4',
    'Am7':   '. A2 E3 G3 C4 E4',
    'Am':    '. A2 E3 A3 C4 E4',
    'Bm7':   '. B2 F#3 A3 D4 F#4',
    'Fmaj7': '. . F3 A3 C4 E4',
    'E5':    'E2 B2 E3 B3 . E4'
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


def picked(x, bars, tune, seconds, level=.40, drone=.055, tight=.94):
    """
    bars: (chord, picking) for each bar, going round for ever.
    tune: (bar, eighth, note, eighths it lasts), played by the second guitar.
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
            pluck(note, min(4.4, long_*step+.55), .38),
            level*rng.uniform(1.02, 1.16),
            -.26, True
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

    return x


# ------------------------------------------------------------
# THE HIDEOUT
# "Dry Creek"
#
# E minor and G. 80 seconds, 20 bars of 4/4 at 60 beats a minute.
# Four bars alone, then the second guitar says something short and leaves a gap.
# ------------------------------------------------------------

DRY_CREEK = (
    [('Em', OPEN), ('Em7', SLOW), ('Cadd9', OPEN), ('G', SLOW)]
    + [('Em', ROLL), ('G', OPEN), ('D/F#', OPEN), ('Em', SLOW)]
    + [('Cadd9', ROLL), ('G/B', OPEN), ('Am7', OPEN), ('D', SLOW)]
    + [('Em', ROLL), ('Cadd9', ROLL), ('G', OPEN), ('D/F#', SLOW)]
    + [('Cadd9', OPEN), ('G/B', SLOW), ('Am7', SLOW), ('Em', STILL)],
    [
        (4, 0, 'B4', 3), (4, 3, 'A4', 1), (4, 4, 'G4', 4),
        (5, 2, 'A4', 2), (5, 4, 'B4', 4),
        (6, 0, 'A4', 3), (6, 4, 'F#4', 4),
        (7, 0, 'E4', 7),

        (8, 2, 'G4', 2), (8, 4, 'E4', 4),
        (9, 0, 'D4', 3), (9, 4, 'G4', 4),
        (10, 0, 'A4', 3), (10, 3, 'G4', 1), (10, 4, 'E4', 4),
        (11, 0, 'D4', 7),

        (12, 0, 'E5', 3), (12, 3, 'D5', 1), (12, 4, 'B4', 4),
        (13, 2, 'D5', 2), (13, 4, 'B4', 2), (13, 6, 'G4', 2),
        (14, 0, 'A4', 2), (14, 2, 'B4', 6),
        (15, 2, 'A4', 6),

        (16, 0, 'G4', 3), (16, 4, 'E4', 4),
        (17, 0, 'D4', 6),
        (18, 2, 'E4', 2), (18, 4, 'G4', 4),
        (19, 0, 'E4', 8)
    ]
)


# ------------------------------------------------------------
# THE HIDEOUT, LATE
# "Embers"
#
# A minor. 96 seconds, 20 bars of 4/4 at 50 beats a minute.
# The quietest one, for after dark. Many bars have only three notes in them.
# ------------------------------------------------------------

EMBERS = (
    [('Am', SLOW), ('Am7', STILL), ('Fmaj7', SLOW), ('C', STILL)]
    + [('Am', OPEN), ('G/B', SLOW), ('C', OPEN), ('G', STILL)]
    + [('Fmaj7', OPEN), ('C', SLOW), ('Dsus', SLOW), ('Am7', STILL)]
    + [('Am', OPEN), ('Fmaj7', SLOW), ('C', OPEN), ('G', SLOW)]
    + [('Fmaj7', SLOW), ('G/B', STILL), ('Am', SLOW), ('Am7', STILL)],
    [
        (2, 4, 'A4', 4),
        (3, 0, 'G4', 6),
        (5, 2, 'D4', 2), (5, 4, 'E4', 2), (5, 6, 'G4', 2),
        (6, 0, 'E4', 7),
        (8, 2, 'A4', 3), (8, 5, 'C5', 3),
        (9, 0, 'G4', 7),
        (10, 3, 'A4', 2), (10, 5, 'G4', 3),
        (11, 0, 'E4', 8),
        (13, 0, 'C5', 3), (13, 3, 'A4', 5),
        (14, 2, 'G4', 2), (14, 4, 'E4', 4),
        (15, 2, 'D4', 6),
        (16, 4, 'E4', 4),
        (17, 0, 'D4', 6),
        (18, 0, 'C4', 3), (18, 4, 'A3', 4)
    ]
)


# ------------------------------------------------------------
# THE HIDEOUT, BUSY
# "Two Horses"
#
# G. 88 seconds, 24 bars of 4/4, about 65 beats a minute.
# The thumb goes back and forth between two low strings, like walking a horse.
# ------------------------------------------------------------

TWO_HORSES = (
    [('G', WALK), ('G', STEP), ('Cadd9', WALK), ('G', STEP)]
    + [('Em7', WALK), ('Cadd9', STEP), ('D/F#', WALK), ('G', SLOW)]
    + [('G', WALK), ('G/B', STEP), ('Cadd9', WALK), ('G', STEP)]
    + [('Am7', WALK), ('Cadd9', STEP), ('Dsus', WALK), ('D/F#', SLOW)]
    + [('Em', WALK), ('Bm7', STEP), ('Cadd9', WALK), ('G', STEP)]
    + [('Am7', WALK), ('D/F#', STEP), ('G', OPEN), ('G', SLOW)],
    [
        (2, 0, 'E4', 2), (2, 2, 'G4', 2), (2, 4, 'A4', 4),
        (3, 0, 'B4', 6),
        (4, 2, 'B4', 1), (4, 3, 'A4', 1), (4, 4, 'G4', 4),
        (5, 2, 'E4', 2), (5, 4, 'G4', 4),
        (6, 0, 'A4', 3), (6, 4, 'F#4', 4),
        (7, 0, 'G4', 7),

        (10, 0, 'G4', 2), (10, 2, 'A4', 2), (10, 4, 'D5', 4),
        (11, 0, 'B4', 6),
        (12, 2, 'C5', 2), (12, 4, 'A4', 4),
        (13, 0, 'G4', 3), (13, 4, 'E4', 4),
        (14, 0, 'D4', 3), (14, 4, 'G4', 4),
        (15, 0, 'A4', 7),

        (16, 0, 'B4', 3), (16, 3, 'A4', 1), (16, 4, 'G4', 4),
        (17, 0, 'F#4', 3), (17, 4, 'D4', 4),
        (18, 0, 'E4', 2), (18, 2, 'G4', 2), (18, 4, 'D5', 4),
        (19, 0, 'B4', 6),
        (20, 2, 'A4', 2), (20, 4, 'C5', 2), (20, 6, 'B4', 2),
        (21, 0, 'A4', 3), (21, 4, 'F#4', 4),
        (22, 0, 'G4', 8)
    ]
)


# ------------------------------------------------------------
# THE TITLE
# "Twelve Riders"
#
# E minor. 60 seconds, 16 bars of 3/4 at 48 beats a minute.
# The same few notes come back at the end of the first job, in G.
# ------------------------------------------------------------

RIDERS = (
    [('E5', AIRY), ('E5', WALTZ), ('Cadd9', AIRY), ('G', WALTZ)]
    + [('Em', WALTZ), ('D/F#', WALTZ), ('G', WALTZ), ('Cadd9', AIRY)]
    + [('Am7', WALTZ), ('Em', WALTZ), ('Cadd9', WALTZ), ('D/F#', WALTZ)]
    + [('Em', WALTZ), ('Cadd9', AIRY), ('D/F#', AIRY), ('E5', AIRY)],
    [
        (1, 0, 'E4', 2), (1, 2, 'G4', 2), (1, 4, 'A4', 2),
        (2, 0, 'B4', 5),
        (3, 0, 'A4', 2), (3, 2, 'G4', 4),
        (4, 0, 'E4', 5),
        (5, 2, 'D4', 2), (5, 4, 'F#4', 2),
        (6, 0, 'G4', 5),
        (7, 2, 'E4', 4),
        (8, 0, 'C5', 3), (8, 3, 'B4', 1), (8, 4, 'A4', 2),
        (9, 0, 'B4', 5),
        (10, 0, 'D5', 3), (10, 3, 'B4', 1), (10, 4, 'G4', 2),
        (11, 0, 'A4', 5),
        (12, 0, 'E4', 2), (12, 2, 'G4', 2), (12, 4, 'B4', 2),
        (13, 0, 'G4', 5),
        (14, 0, 'A4', 2), (14, 2, 'F#4', 4),
        (15, 0, 'E4', 6)
    ]
)


# ------------------------------------------------------------
# SUNDAY
# "The Job"
#
# The game lights twelve sparks, 1.4 seconds apart, and the safe blows at 16.8.
# Each rider brings one note. They climb through E minor and stop on D,
# and when the safe opens it is G major, with the tune of the title in it.
# ------------------------------------------------------------

SPARKS = ['E3', 'B3', 'E4', 'G4', 'D4', 'A4', 'E3', 'G4', 'B4', 'A4', 'D4', 'F#4']
UNDER = [(0, 'E2', 6.2), (5.6, 'C3', 4.6), (9.8, 'A2', 4.4), (13.6, 'D2', 3.6)]

HOME = [
    (16.80, 'G4', 1.5), (18.20, 'A4', 1.2), (18.90, 'B4', 3.6),
    (22.40, 'D5', 2.0), (23.80, 'B4', 1.4), (24.50, 'A4', 2.6),
    (26.60, 'G4', 1.5), (28.00, 'E4', 2.6),
    (30.10, 'D4', 1.4), (30.80, 'G4', 1.4), (31.50, 'A4', 1.8),
    (32.90, 'B4', 1.6), (34.30, 'G4', 3.7)
]

ROAD_HOME = [
    (16.80, 'G'), (19.60, 'Cadd9'), (22.40, 'G/B'), (25.20, 'D'),
    (28.00, 'Cadd9'), (30.80, 'D/F#'), (33.60, 'G')
]


def sunday():
    x = blank(38, 2)

    for i, note in enumerate(SPARKS):
        pan = (-1)**i * (.10+.03*i)
        put(x, i*1.4, pluck(note, 3.2, .6), .30+.018*i, pan)

        # From the fifth rider on, a low string answers half a step later.
        if i >= 4:
            put(x, i*1.4+.7, pluck('E2' if i < 8 else ('A2' if i < 10 else 'D3'), 2.4, .8), .17+.012*i, -pan)

    for at, note, long_ in UNDER:
        put(x, at, sustain(note, long_), .075, -.05)

    for at, name in ROAD_HOME:
        strings = [v for v in CHORDS[name] if v != '.']
        long_ = 4.2 if at > 33 else 2.9

        # A slow strum with the thumb, then two strings picked again.
        for j, note in enumerate(strings):
            put(x, at+.034*j, pluck(note, long_, .62), .36-.02*j, .24)

        if at < 33:
            put(x, at+1.4, pluck(strings[-2], 1.6), .24, .24)
            put(x, at+2.1, pluck(strings[-3], 1.3), .20, .24)

        root = strings[0][:-1]
        put(x, max(0, at-.2), sustain(root+'2', 3.6 if at < 33 else 4.3), .085, -.08)

    for at, note, long_ in HOME:
        put(x, at+.012, pluck(note, long_+.5, .36), .52, -.24)

    # Round off the tallest strums, so that the quiet beginning can be heard too.
    top = 4.2*s.rms(x)
    return top*np.tanh(x/top)


# ------------------------------------------------------------
# REBUILD
#
# A hideout packed up and set down somewhere else.
#
# 0.04-2.30    Four timbers laid against one another.
# 2.33-3.45    A small breath and a pause.
# 3.62         G4
# 4.49         A4
#
# Leave the phrase unfinished. The next hideout supplies the rest.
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
# The dust comes in.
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
        ('music_yard',   DRY_CREEK,  80, -25, .30, .050),
        ('music_yard_2', EMBERS,     96, -26, .36, .050),
        ('music_yard_3', TWO_HORSES, 88, -25, .26, .040),
        ('music_title',  RIDERS,     60, -24, .36, .055)
    ]:
        s.save(name, picked(blank(seconds, 2), bars, tune, seconds, drone=drone), level, -9.4, wet, True)

    s.save('music_sunday', sunday(), -23, -9.3, .36, fade=3.4)

    s.SR = 44100
    s.save('rebuild', rebuild(), -24, -6, .28, fade=.32)
    s.save('dark', dark(), -23, -5, .29, fade=.46)

    s.table()


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('Usage: python make_music.py OUTPUT_FOLDER')

    main(Path(sys.argv[1]))
