"""
Twelve Riders
Original procedural sound effects and ambience, and the instruments that make_music.py plays.

Usage:
    python make_sounds.py ./sounds

Dependencies:
    Python 3
    NumPy >= 1.20

Output:
    44100 Hz, signed 16-bit PCM WAV
    Mono effects, stereo ambience
"""

import sys
import wave
from pathlib import Path
import numpy as np

SR = 44100
TAU = 2 * np.pi
rng = np.random.default_rng(1207)

out = Path(".")
report = []


# ------------------------------------------------------------
# Basic signal operations
# ------------------------------------------------------------

def frames(s):
    return round(SR * s)


def time(s):
    return np.arange(frames(s)) / SR


def blank(s, channels=1):
    return np.zeros((channels, frames(s)))


def rise(u):
    """Smoothstep with flat derivatives at both ends."""
    u = np.clip(u, 0, 1)
    return u * u * (3 - 2 * u)


def edge(t, attack, release):
    return rise(t / attack) * rise((t[-1] - t) / release)


def rms(x):
    return np.sqrt(np.mean(x * x))


def db(a):
    return 20 * np.log10(max(a, 1e-12))


def put(x, at, y, gain=1., pan=0., loop=False):
    """Place a mono event in a mono or equal-power stereo mix."""
    i = frames(at)
    n = x.shape[1]

    if loop:
        i %= n

    if i >= n:
        return

    k = min(n - i, len(y))
    g = gain

    if len(x) == 2:
        g = gain * np.sqrt([
            [.5 - .5 * pan],
            [.5 + .5 * pan]
        ])

    x[:, i:i+k] += g * y[:k]

    if loop and k < len(y):
        x[:, :len(y)-k] += g * y[k:]


# ------------------------------------------------------------
# Air, friction and resonating materials
# ------------------------------------------------------------

def air(s, lo, hi, periodic=False):
    """
    A random Fourier series with smooth spectral rolloffs.

    Use the exact period for a continuous ambience bed.
    Short events use a convenient power-of-two transform.
    """
    n = frames(s)
    m = n if periodic else 1 << (n - 1).bit_length()

    f = np.fft.rfftfreq(m, 1 / SR)

    color = (
        (1 - np.exp(-(f / lo)**2))
        / (1 + (f / hi)**4)
    )

    z = (
        rng.normal(size=len(f))
        + 1j * rng.normal(size=len(f))
    )

    a = np.fft.irfft(z * color, n=m)[:n]
    return a / rms(a)


def rub(s, lo, hi, attack, release):
    t = time(s)
    return air(s, lo, hi) * edge(t, attack, release)


def strike(s, modes, attack=.001):
    """
    Modal synthesis for impacts.

    Each mode contains frequency, amplitude and
    exponential 1/e decay time in seconds.
    """
    t = time(s)
    y = np.zeros_like(t)

    for f, a, d in modes:
        y += (
            a
            * np.sin(TAU * f * t + rng.uniform(-.5, .5))
            * np.exp(-t / d)
        )

    return y * edge(t, attack, min(.06, s * .3))


def timber(f, s=.29):
    """Short, hollow hardwood impact with a fibrous attack."""
    y = strike(s, [
        (f,       1,   .052),
        (1.62*f, .54, .035),
        (2.84*f, .36, .026),
        (4.3*f,  .14, .013)
    ])

    return (
        y
        + .24 * rub(s, 380, 2700, .001, .025)
        * np.exp(-time(s)/.011)
    )


# ------------------------------------------------------------
# Acoustic space
# ------------------------------------------------------------

def room(x, wet, loop):
    """
    Overlap-add convolution with a small, damped room.

    The early reflections suggest nearby walls and timber.
    Independent diffuse tails provide stereo width.
    Looping material receives its own returning reverb tail.
    """
    b = 65536
    n = x.shape[1]
    t = np.arange(b) / SR
    send = x.mean(axis=0)

    for channel in x:
        h = (
            rng.normal(size=b)
            * np.exp(-t/.24)
            * rise((t-.021)/.035)
        )

        h = np.convolve(h, np.hanning(13) / 6, 'same')
        h *= .48 / np.sqrt(np.sum(h*h))

        for delay, a in [
            (.019,  .42),
            (.034,  .31),
            (.061, -.23),
            (.091,  .16)
        ]:
            h[frames(delay + rng.uniform(0, .009))] += a

        H = np.fft.rfft(h * wet, 2*b)

        for i in range(0, n, b):
            v = np.fft.irfft(
                np.fft.rfft(send[i:i+b], 2*b) * H
            )

            k = min(n-i, len(v))
            channel[i:i+k] += v[:k]

            if loop and k < len(v):
                channel[:len(v)-k] += v[k:]


# ------------------------------------------------------------
# Measurement, mastering and WAV output
# ------------------------------------------------------------

def centroid(y):
    """Magnitude-weighted centroid using overlapping Hann frames."""
    size = 4096
    w = np.hanning(size)
    total = np.zeros(size//2+1)

    for row in y:
        z = np.pad(row, (size//2, size//2))

        blocks = np.lib.stride_tricks.sliding_window_view(
            z, size
        )[::size//2]

        for i in range(0, len(blocks), 64):
            total += np.abs(
                np.fft.rfft(blocks[i:i+64] * w)
            ).sum(axis=0)

    return np.average(
        np.fft.rfftfreq(size, 1/SR),
        weights=total
    )


def save(name, x, level, cap, wet=0., loop=False, fade=.035):
    """
    Level is target RMS in dBFS.
    Cap takes precedence over target RMS.
    """
    if wet:
        room(x, wet, loop)

    n = x.shape[1]

    if loop:
        x -= x.mean(axis=1, keepdims=True)
    else:
        mask = edge(np.arange(n)/SR, .0015, fade)
        x *= mask

        # Remove DC while preserving zero-valued endpoints.
        x -= x.sum(axis=1, keepdims=True) / mask.sum() * mask

    limit = -9 if loop or name.startswith("music") else -3
    assert cap <= limit

    scale = min(
        10**(level/20) / rms(x),
        10**(cap/20) / np.abs(x).max()
    )

    q = np.rint(x * (scale*32768)).astype('<i2')

    # Distribute the sub-LSB rounding residue through the signal.
    # Leave the first and last samples untouched.
    for row in q:
        error = int(row.sum(dtype=np.int64))

        if error:
            idx = rng.choice(
                n-2, abs(error), replace=False
            ) + 1

            row[idx] -= int(np.sign(error))

    assert not q.sum(axis=1, dtype=np.int64).any()

    seam = '-'

    if loop:
        # The signal is already periodic.
        # Choose a nearby low-slope cut shared by both channels.
        steps = np.abs(np.diff(q.astype(np.int32), axis=1))
        med = np.maximum(1, np.median(steps, axis=1))

        cost = (
            steps[:, :320] / med[:, None]
        ).max(axis=0)

        cut = 1 + np.argmin(cost)
        q = np.roll(q, -cut, axis=1)

        jump = np.abs(
            q[:, 0].astype(int) - q[:, -1]
        )

        # Replace the old cut with the now-internal boundary.
        steps[:, cut-1] = np.abs(
            q[:, -cut].astype(np.int32) - q[:, -cut-1]
        )

        med = np.median(steps, axis=1)

        assert np.all((med > 0) & (jump <= med))

        seam = '/'.join(
            f'{a/b:.2f}x' for a, b in zip(jump, med)
        )

    y = q.astype(float) / 32768
    peak = db(np.abs(y).max())

    assert peak <= limit

    with wave.open(str(out / (name + '.wav')), 'wb') as w:
        w.setparams((
            len(x), 2, SR, n, 'NONE', 'not compressed'
        ))
        w.writeframes(q.T.tobytes())

    report.append(
        f'{name+".wav":20} {n/SR:6.2f} '
        f'{peak:7.2f} {db(rms(y)):7.2f} '
        f'{centroid(y):7.0f}  {seam}'
    )


# ------------------------------------------------------------
# Everyday sounds
# ------------------------------------------------------------

def effects():

    # CROWBAR ON A STRONGBOX
    #
    # The bar bites into an oak lid, the iron band answers, the wood gives a little.
    # Each take changes the board, the band and the timing.

    for j, (s, wood, iron, slip) in enumerate([
        (.40, 204, 1310, .052),
        (.36, 231, 1540, .038),
        (.46, 178, 1120, .071),
        (.42, 216, 1230, .060),
        (.38, 192, 1430, .045)
    ], 1):

        x = blank(s)

        # The knock: more board than bar.
        put(x, 0, timber(wood), .92)
        put(x, .003, timber(wood*.52, .3), .55)

        # The iron band and the bar itself, both damped by the wood.
        put(x, .002, strike(s-.01, [
            (iron,      .20,  .070),
            (iron*1.47, .13,  .052),
            (iron*2.31, .07,  .031),
            (iron*3.12, .032, .018)
        ]))

        # The bar slips along the grain, then the lid drops back.
        put(x, slip, rub(
            .11, 420, 2100, .02, .085
        ), .10)

        put(x, slip+.095, timber(wood*1.62), .24)

        save(f'stone_{j}', x, -24, -8, .10)

    # UPGRADE PURCHASE
    #
    # A small metal piece coming to rest on a wooden surface.

    for j, (wood, ring) in enumerate([
        (231, 1175),
        (194, 988),
        (262, 1320)
    ], 1):

        x = blank(.64)
        put(x, 0, timber(wood))

        put(x, .024+.006*j, strike(.55, [
            (ring,       .31,  .115),
            (ring*1.008, .16,  .092),
            (ring*1.71,  .13,  .063),
            (ring*2.46,  .061, .041)
        ]), .91)

        put(x, .084, timber(wood*1.4), .16)

        save(f'coin_{j}', x, -23, -7, .17)

    # BUILD
    #
    # Set down a beam, strain the rope, drive three pegs,
    # then let the weight of the structure settle.

    x = blank(1.6)

    put(x, 0, timber(112), .75)
    put(x, .088, timber(158), .39)

    t = time(.59)

    rope = (
        rub(.59, 280, 1550, .12, .17)
        * (.8 + .2*np.sin(TAU*(11*t + 8*t*t)))
    )

    strain = (
        TAU*(186*t + 43*t*t)
        + .58*np.sin(TAU*12*t)
    )

    rope += (
        .42*np.sin(strain)
        + .17*np.sin(3*strain)
    ) * edge(t, .16, .23)

    put(x, .06, rope, .16)

    for at, f, a in [
        (.45,  179, .91),
        (.77,  162, .82),
        (1.055, 148, 1.1)
    ]:
        put(x, at, timber(f), a)

        put(x, at+.004, strike(.23, [
            (938, .21, .055),
            (1630, .11, .03)
        ]), a)

    put(x, 1.23, timber(83), .56)

    put(x, 1.21, rub(
        .36, 80, 740, .06, .28
    ), .105)

    put(x, 1.31, timber(119), .24)

    save('build', x, -21, -5, .26, fade=.09)

    # PAGE
    #
    # Stiff parchment brushed past a wooden binding.

    x = blank(.38)

    put(x, 0, rub(
        .29, 320, 2300, .09, .19
    ), .6)

    put(x, .094, rub(
        .22, 890, 3950, .06, .15
    ), .32)

    put(x, .234, timber(185, .14), .55)

    save('page', x, -29, -14)

    # BUTTON
    #
    # A small wooden catch.

    x = blank(.12)

    put(x, 0, timber(398, .11))
    put(x, .012, timber(271, .10), .37)

    save('tick', x, -30, -15, fade=.022)

    # ARRIVAL
    #
    # Three approaching steps on gravel.
    # Two open-string notes welcome somebody new.

    x = blank(2.55)

    for at, pitch, a in [
        (.01, 108, .19),
        (.36, 124, .28),
        (.70, 116, .21)
    ]:
        put(x, at, timber(pitch), a)

        put(x, at, rub(
            .21, 160, 1460, .018, .18
        ), .32*a)

        for _ in range(12):
            put(
                x, at+rng.uniform(0, .14),
                rub(.024, 660, 3410, .002, .022),
                .15*a
            )

    put(x, .46, pluck('D4', 1.9), .56)
    put(x, .94, pluck('G4', 1.58), .68)

    save('arrive', x, -25, -8, .29, fade=.22)

    # GOAL
    #
    # A small musical resolution, B-D-G.

    x = blank(2.95)

    for at, note, a in [
        (0,   'B3', .60),
        (.38, 'D4', .46),
        (.89, 'G4', .56)
    ]:
        put(x, at, pluck(note, 1.99), a)

    save('goal', x, -24, -8, .32, fade=.31)

    # ONE SPARK ON THE FUSE

    x = blank(.75)

    put(x, 0, rub(
        .72, 1500, 5200, .035, .52
    ) * (.82+.18*np.sin(TAU*23*time(.72))), .62)

    put(x, .01, rub(
        .60, 420, 1500, .05, .46
    ), .30)

    for _ in range(13):
        put(
            x, rng.uniform(.02, .52),
            rub(.012, 1400, 6200, .001, .011),
            rng.uniform(.25, .8)
        )

    save('flame', x, -31, -12, .10, fade=.12)

    # THE SAFE
    #
    # A deep thump that swells in over a few hundredths of a second, so that nobody jumps,
    # then boards and grit coming down, then coins.

    x = blank(3.6)
    t = time(1.5)

    # The pitch of the thump falls from 86 to 39 Hz.
    sweep = TAU*(39*t + 47*.11*(1-np.exp(-t/.11)))

    put(x, 0, (
        np.sin(sweep) + .30*np.sin(2*sweep+.4)
    ) * np.exp(-t/.34) * edge(t, .022, .4), 1.75)

    put(x, 0, rub(
        1.6, 45, 260, .024, 1.5
    ) * np.exp(-time(1.6)/.42), 1.05)

    put(x, .004, rub(
        .7, 240, 1500, .018, .66
    ) * np.exp(-time(.7)/.12), .42)

    # Smoke and dust rolling out.
    put(x, .10, rub(
        2.4, 90, 620, .30, 2.0
    ), .20)

    for _ in range(17):
        at = .34 + 1.25*rng.uniform(0, 1)**1.5
        put(
            x, at, timber(rng.uniform(120, 420)),
            rng.uniform(.18, .52)*(1.75-at)
        )

    for _ in range(26):
        put(
            x, .28+rng.uniform(0, 1.5),
            rub(.03, 500, 3200, .002, .028),
            rng.uniform(.03, .12)
        )

    # Coins land on boards: thick at first, then the last few by themselves.
    for i in range(30):
        at = .92 + 1.9*(i/30)**1.35 + rng.uniform(0, .05)
        f = rng.uniform(1900, 3300)
        put(x, at, strike(.34, [
            (f,       .30, rng.uniform(.05, .13)),
            (f*1.506, .19, .062),
            (f*2.27,  .08, .034)
        ]), rng.uniform(.45, 1.25)*(1.15-.6*i/30))

    save('great_fire', x, -22, -5, .30, fade=.40)

    # CHURCH BELL
    #
    # A small bell at the far end of town, swung three times.
    # Hum, prime, tierce, quint, nominal and upper rim modes, tuned to G.
    # Each principal mode has a slightly displaced partner, so it beats slowly.

    def ring():
        modes = []

        for ratio, a, decay, split in [
            (.499, .55,  1.90, .39),
            (1,    1,    1.52, .63),
            (1.193,.30,  1.12, .93),
            (1.504,.24,   .92, .79),
            (2.006,.42,   .80, 1.25),
            (2.681,.11,   .46, 1.71),
            (3.018,.07,   .38, 1.84)
        ]:
            f = 391.995*ratio

            modes.extend([
                (f,       a,     decay),
                (f+split, a*.54, decay*.93)
            ])

        return strike(4.4, modes, .011)

    x = blank(8)

    for at, a in [(0, .86), (1.62, 1), (3.27, .72)]:
        put(x, at, ring(), a)

    save('bell', x, -23, -8, .62, fade=1.4)


# ------------------------------------------------------------
# Continuous ambience
# ------------------------------------------------------------

def sparks(x, count, start, end, gain, loop=False):
    """Small irregular fractures and rising embers."""
    for _ in range(count):
        s = rng.uniform(.012, .067)

        y = rub(
            s, 610,
            rng.uniform(1800, 4700),
            .0016, s-.0016
        )

        put(
            x,
            rng.uniform(start, end),
            y,
            gain*rng.uniform(.18, 1)**2,
            rng.uniform(-.81, .81),
            loop
        )


def beds():

    # CAMPFIRE
    #
    # Two spatially separated beds of low combustion noise.
    # Periodic modulation, irregular snaps and smaller embers.

    x = blank(8, 2)
    t = time(8)

    for pan in [-.67, .67]:
        a, b = rng.uniform(0, TAU, 2)

        breath = (
            .76
            + .14*np.sin(TAU*3*t/8+a)
            + .09*np.sin(TAU*7*t/8+b)
        )

        y = (
            air(8, 65, 310, True)
            + .31*air(8, 320, 1270, True)
        )

        y += .074*air(8, 1200, 4200, True)

        put(x, 0, breath*y, .45, pan)

    sparks(x, 107, 0, 8, .54, True)

    for _ in range(13):
        at = rng.uniform(0, 8)
        pan = rng.uniform(-.8, .8)
        f = rng.uniform(440, 980)

        put(x, at, strike(.057, [
            (f,     .48, .007),
            (f*2.7, .19, .004)
        ]), .84, pan, True)

        sparks(x, 3, at, at+.12, .41, True)

    save('fire_loop', x, -28, -12, loop=True)

    # NIGHT
    #
    # A slow wind across the hideout, very occasional insects,
    # and one distant two-part owl call.

    x = blank(24, 2)
    t = time(24)

    for pan in [-.78, .78]:
        a, b = rng.uniform(0, TAU, 2)

        wind = (
            .69
            + .19*np.sin(TAU*2*t/24+a)
            + .12*np.cos(TAU*5*t/24+b)
        )

        put(
            x, 0,
            wind * (
                air(24, 70, 410, True)
                + .18*air(24, 420, 1660, True)
            ),
            .45, pan
        )

    for at, f, pan, count in [
        (3.16, 3480, -.61, 3),
        (4.03, 3450, -.61, 2),
        (17.3, 3090,  .72, 4),
        (22.1, 3470, -.61, 2)
    ]:
        t = time(.137)

        for i in range(count):
            y = (
                np.sin(TAU*(f*t+170*t*t))
                * (.57+.43*np.sin(TAU*39*t))
            )

            put(
                x, at+.201*i,
                y*edge(t, .026, .055),
                .043, pan
            )

    for at, s, f in [
        (10.2,  .37, 405),
        (10.82, 1.13, 371)
    ]:
        t = time(s)

        phase = TAU*(
            f*t + 2*np.sin(np.pi*t/s) - 8*t*t
        )

        put(
            x, at,
            (
                np.sin(phase)
                + .12*np.sin(2*phase)
            ) * edge(t, .12, s*.67),
            .18, -.38
        )

    save('night_loop', x, -33, -16, loop=True)


# ------------------------------------------------------------
# Instruments
# ------------------------------------------------------------

def hz(note):
    """Scientific pitch notation, including sharps."""
    key = 'C C# D D# E F F# G G# A A# B'.split().index(
        note[:-1]
    )

    return 440 * 2**(
        (12*(int(note[-1])+1)+key-69)/12
    )


def body(f):
    """How strongly a guitar's wooden box answers a frequency."""
    return (
        .72
        + .85*np.exp(-((f-104)/26)**2)
        + .62*np.exp(-((f-212)/48)**2)
        + .30*np.exp(-((f-410)/120)**2)
    ) / (1+(f/3600)**2)


def pluck(note, s, soft=.5):
    """
    A steel-strung guitar, played with the flesh of the thumb or a finger.

    Where the string is plucked decides which harmonics are missing.
    Each harmonic fades twice: quickly while the string moves up and down
    against the bridge, slowly while it moves from side to side.
    High harmonics fade first, and a stiff string stretches them a little.
    """
    f = hz(note) * rng.uniform(.9994, 1.0006)
    t = time(s)
    y = np.zeros_like(t)

    point = rng.uniform(.145, .205)
    side = rng.uniform(.0002, .0005)

    for k in range(1, 23):
        g = f*k*np.sqrt(1+.00009*k*k)

        if g > min(6800, .42*SR):
            break

        a = (
            np.sin(np.pi*point*k)
            / k**(1.12+.55*soft)
            * body(g)
        )

        decay = (
            1.55*(196/f)**.42
            / (1+.13*(k-1)+.0045*(k-1)**2)
        )

        a0 = rng.uniform(-.3, .3)

        y += a*(
            .62*np.sin(TAU*g*t+a0)*np.exp(-t/(.42*decay))
            + .50*np.sin(TAU*g*(1+side)*t+a0)*np.exp(-t/(1.7*decay))
        )

    # The finger leaving the string, and the top of the guitar moving with it.
    y[:frames(.04)] += .030*rub(
        .04, 700, 3400, .002, .036
    )

    y[:frames(.14)] += .055*timber(118, .14)

    return y*edge(t, .0035, min(.45, .4*s))


def sustain(note, s, pipe=False):
    """
    Quiet bowed strings and a breathier distant pipe.

    Independent pitch drift, vibrato and changing air pressure
    keep simultaneous players slightly apart.
    """
    f = hz(note) * rng.uniform(.999, 1.001)
    t = time(s)
    drift = rng.uniform(0, TAU)

    phase = (
        TAU*f*t
        + .27*np.sin(TAU*.46*t+drift)
    )

    phase += (
        .15 if pipe else .059
    ) * np.sin(TAU*4.6*t+drift)

    y = (
        np.sin(phase)
        + (.13 if pipe else .39)
        * np.sin(2*phase+.32)
    )

    y += (
        .052 if pipe else .19
    ) * np.sin(3*phase+.56)

    if pipe:
        y += .083*air(s, 740, 2700)
    else:
        y += (
            .087*np.sin(4*phase+.8)
            + .047*np.sin(5*phase)
        )

        y += .029*air(s, 310, 1650)

    y *= .88+.12*np.sin(TAU*.33*t+drift)

    return y*edge(
        t,
        min(s*.31, .24 if pipe else .82),
        min(.39*s, 1.23)
    )


# ------------------------------------------------------------
# Render the complete collection
# ------------------------------------------------------------

def table():
    print()
    print(
        "file                    sec    peak     RMS      Hz  seam/median L/R\n"
        "                             (dBFS)  (dBFS)  centroid"
    )
    print("-" * 74)
    print('\n'.join(report))


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit("Usage: python make_sounds.py OUTPUT_FOLDER")

    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)

    effects()
    beds()
    table()
