"""
Guildhold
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
from measure_sounds import lufs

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


def save(name, x, level, cap, wet=0., loop=False, fade=.035, loud=None):
    """
    Level is target RMS in dBFS. With loud it is loudness in LUFS instead, which is what ears compare.
    Cap takes precedence over both.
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

    if loud is not None:
        level = loud-lufs(x, SR)+db(rms(x))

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

    # A KNOCK ON THE TREASURE CHEST
    #
    # Heard thousands of times, so it is soft: a knuckle on an oak lid, the lid gives a little and drops back.
    # Eight takes, each with its own board, band and timing. The iron is only a hint, and nothing sits where ears tire.
    # Every third one has a coin that moves inside.

    for j, (s, wood, iron, slip) in enumerate([
        (.38, 204, 1046, .052),
        (.36, 226, 1174, .040),
        (.42, 181, 932,  .066),
        (.40, 214, 1108, .058),
        (.37, 193, 988,  .046),
        (.41, 236, 1244, .061),
        (.39, 187, 1046, .049),
        (.38, 220, 880,  .055)
    ], 1):

        x = blank(s)

        put(x, 0, strike(.28, [
            (wood, 1, .060), (1.61*wood, .42, .038), (2.76*wood, .17, .024), (4.1*wood, .05, .012)
        ], .0032), .92)
        put(x, 0, rub(.10, 260, 1500, .003, .04)*np.exp(-time(.10)/.014), .16)
        put(x, .003, strike(.30, [(wood*.52, 1, .070), (wood*.84, .3, .040)], .005), .50)

        put(x, .003, strike(s-.01, [
            (iron,      .085, .060),
            (iron*1.47, .040, .040)
        ], .003))

        put(x, slip, rub(.11, 300, 1300, .03, .08), .06)
        put(x, slip+.090, strike(.2, [(wood*1.5, 1, .040), (wood*2.5, .3, .020)], .003), .20)

        if j % 3 == 0:
            f = [1568, 1760][j//3-1]
            put(x, slip+.050, strike(.24, [(f, .05, .050), (f*1.506, .025, .030)], .002), .9)

        save(f'stone_{j}', x, 0, -9, .10, loud=-25)

    # UPGRADE PURCHASE
    #
    # Two coins set down on a counter. The five takes are notes of one scale, so many purchases in a row make a small tune.

    for j, (wood, ring) in enumerate([
        (231, 1174.7),
        (194, 987.8),
        (247, 1318.5),
        (208, 880.0),
        (262, 1480.0)
    ], 1):

        x = blank(.72)
        put(x, 0, timber(wood), .62)

        for at, f, a in [(.022+.004*j, ring, .80), (.088+.005*j, ring*[1.4983, 1.4983, 1.4983, 1.4983, 1.1892][j-1], .55)]:
            put(x, at, strike(.58, [
                (f,       .31,  .150),
                (f*1.003, .20,  .125),
                (f*2.005, .070, .070),
                (f*2.76,  .022, .035)
            ], .0025), a)

        put(x, .092, timber(wood*1.4), .14)

        save(f'coin_{j}', x, 0, -7, .20, fade=.10, loud=-23)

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
        .29, 260, 1500, .10, .18
    ), .6)

    put(x, .094, rub(
        .22, 620, 2300, .07, .14
    ), .24)

    put(x, .234, timber(185, .14), .55)

    save('page', x, 0, -13, loud=-27)

    # BUTTON
    #
    # A small wooden catch.

    x = blank(.12)

    put(x, 0, timber(398, .11))
    put(x, .012, timber(271, .10), .37)

    save('tick', x, 0, -13, fade=.022, loud=-27)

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
    # G major opens from the bottom and comes to rest on the G above. Two takes.

    for j, notes in enumerate([
        [(0, 'G3', .50), (.13, 'B3', .44), (.26, 'D4', .46), (.52, 'G4', .62), (.52, 'B4', .30)],
        [(0, 'G3', .50), (.13, 'D4', .44), (.26, 'B4', .46), (.39, 'A4', .40), (.65, 'G4', .62), (.65, 'D4', .30)]
    ], 1):
        x = blank(2.9)
        for at, note, a in notes:
            put(x, at, pluck(note, 2.1), a)
        save(f'goal_{j}', x, 0, -8, .34, fade=.35, loud=-21.5)

    # SOMETHING LARGE FALLS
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

    # THE BELL OF THE GUILD TOWN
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
    fights()


# ------------------------------------------------------------
# Fights, and what comes after them
# ------------------------------------------------------------

def sweep(s, a, b, wide=.5):
    """Air moved by something quick: a band of noise that travels from a to b."""
    n = frames(s)
    y = np.zeros(n)
    t = time(s)
    steps = 7

    for i in range(steps):
        u = i/(steps-1)
        f = a*(b/a)**u
        y += air(s, f*(1-wide*.5), f*(1+wide*.5)) * np.exp(-((t/s-u)/.17)**2)

    return y*edge(t, .012, s*.4)


def fights():

    # SWORD
    #
    # The blade cuts the air, meets a shield or a hide, and rings briefly. Four takes.

    for j, (ring, thud, a) in enumerate([
        (1480, 148, .17), (1720, 131, .13), (1310, 162, .20), (1175, 140, .18)
    ], 1):
        x = blank(.62)
        put(x, 0, sweep(.17, 700, 2600), .30)
        put(x, .115, timber(thud, .3), .80)
        put(x, .117, strike(.48, [
            (ring, a, .12), (ring*1.007, a*.7, .10), (ring*2.31, a*.26, .055), (ring*3.7, a*.08, .025)
        ], .003), 1)
        save(f'strike_{j}', x, 0, -7, .16, fade=.10, loud=-22)

    # BOW
    #
    # The string snaps forward, the arrow leaves, and lands a moment later.

    for j, (f, at) in enumerate([(152, .25), (171, .22), (161, .24)], 1):
        x = blank(.56)
        t = time(.24)
        put(x, 0, np.sin(TAU*(f*t + 9*np.exp(-t/.02)*t)) * np.exp(-t/.055) * edge(t, .002, .08), .70)
        put(x, 0, np.sin(TAU*f*2.02*t) * np.exp(-t/.03) * edge(t, .002, .08), .30)
        put(x, .012, sweep(.20, 2000, 900), .13)
        put(x, at, timber(236, .2), .42)
        put(x, at, timber(118, .25), .40)
        save(f'arrow_{j}', x, 0, -8, .14, fade=.08, loud=-22.5)

    # SPELL
    #
    # Glass-like tones climb, then a soft burst of air.

    for j, notes in enumerate([['D5', 'F#5', 'A5', 'D6', 'F#6'], ['E5', 'G5', 'B5', 'E6', 'G6']], 1):
        x = blank(1.35)
        for i, note in enumerate(notes):
            f = hz(note)
            put(x, .055*i, strike(.95, [(f, .34, .26), (f*1.004, .22, .22), (f*2.0, .09, .12), (f*3.01, .03, .06)], .012), .75+.06*i)
        put(x, .02, sweep(.42, 500, 3200), .16)
        put(x, .30, rub(.75, 160, 900, .03, .68), .24)
        t = time(.6)
        put(x, .29, np.sin(TAU*(72*t + 6*(1-np.exp(-t/.08)))) * np.exp(-t/.16) * edge(t, .02, .25), .75)
        save(f'spell_{j}', x, 0, -9, .32, fade=.3, loud=-22)

    # ROAR
    #
    # A large throat: a low, rough voice with two moving resonances and a lot of breath. It swells in, so nobody jumps.

    for j, (f0, s) in enumerate([(66, 1.75), (54, 2.05)], 1):
        t = time(s)
        u = t/s
        pitch = f0*(1+.42*np.sin(np.pi*np.minimum(1, u*1.25))**2-.24*u)
        wob = np.cumsum(air(s, 9, 34))
        wob = 1+.045*(wob-wob.mean())/max(1e-9, np.abs(wob-wob.mean()).max())*4
        phase = TAU*np.cumsum(pitch*wob)/SR
        y = np.zeros_like(t)
        open_ = np.sin(np.pi*np.clip(u*1.12, 0, 1))
        f1 = 260+330*open_
        f2 = 780+520*open_
        for k in range(1, 26):
            g = pitch*k
            y += np.sin(k*phase+rng.uniform(0, 6))/k**.55 * (.35*np.exp(-g/160)+np.exp(-((g-f1)/150)**2)+.42*np.exp(-((g-f2)/230)**2))
        rough = .62+.38*np.sin(TAU*np.cumsum(27+9*open_)/SR)
        breath = air(s, 260, 1500)
        x = blank(s+.35)
        put(x, 0, (y*rough + .55*breath*open_) * edge(t, .20, .75), 1)
        save(f'roar_{j}', x, 0, -8, .34, fade=.4, loud=-20)

    # A WIN
    #
    # Two horns, four notes, with a drum under the last one.

    x = blank(2.7)
    for at, notes, s, a in [
        (0, ['D4', 'A3'], .24, .55), (.19, ['D4', 'A3'], .24, .55), (.38, ['F#4', 'D4'], .34, .70), (.68, ['A4', 'F#4', 'D4', 'D3'], 1.75, .85)
    ]:
        for note in notes:
            put(x, at+rng.uniform(0, .008), horn(note, s), a/len(notes)**.5)
    put(x, .68, drum(74, .9), .55)
    for i, note in enumerate(['D5', 'F#5', 'A5']):
        put(x, .74+.07*i, pluck(note, 1.8), .22)
    # and the others clap
    for _ in range(9):
        at, every, f = .55+rng.uniform(0, .25), rng.uniform(.17, .23), rng.uniform(700, 1100)
        while at < 2.35:
            put(x, at, rub(.06, f*.7, f*1.6, .002, .05)*np.exp(-time(.06)/.012), .085*rng.uniform(.6, 1)*(1-.3*at))
            at += every*rng.uniform(.93, 1.07)
    save('win', x, 0, -8, .40, fade=.5, loud=-21)

    # A LEVEL OF THE GUILD HALL
    #
    # Two blows of a mallet set the stone, then three notes up.

    x = blank(2.4)
    for at, f in [(0, 146), (.21, 128)]:
        put(x, at, timber(f), .62)
        put(x, at+.004, strike(.25, [(910, .16, .05), (1580, .08, .03)]), .8)
    for i, note in enumerate(['G4', 'B4', 'D5']):
        put(x, .44+.15*i, pluck(note, 1.7), .52)
    for note in ['G3', 'D4']:
        put(x, .74, horn(note, 1.35), .26)
    save('level', x, 0, -8, .32, fade=.45, loud=-20.5)

    # A NEW RANK
    #
    # The longest one: horns over a low drum, a bell on top.

    x = blank(5.0)
    for at, notes, s, a in [
        (0, ['A3', 'D3'], .40, .55), (.36, ['D4', 'A3'], .40, .62), (.72, ['F#4', 'D4', 'A3'], .75, .72),
        (1.44, ['G4', 'D4', 'B3', 'G2'], .75, .78), (2.16, ['A4', 'F#4', 'D4', 'D3'], 2.6, .90)
    ]:
        for note in notes:
            put(x, at+rng.uniform(0, .010), horn(note, s), a/len(notes)**.5)
    for at, a in [(0, .30), (.72, .36), (1.44, .42), (2.02, .24), (2.16, .60)]:
        put(x, at, drum(66, .9), a)
    for i, note in enumerate(['D5', 'A5', 'D6', 'F#6']):
        put(x, 2.20+.09*i, pluck(note, 2.3), .24)
    save('rank', x, 0, -7, .46, fade=1.1, loud=-20)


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

    # THE VALLEY
    #
    # A light wind in the trees and a few birds far apart from one another.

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
                air(24, 90, 480, True)
                + .20*air(24, 480, 1900, True)
            ),
            .42, pan
        )

    # at, where, and a phrase: how long each note is, where it starts and where it ends
    for at, pan, a, phrase in [
        (2.1,  -.62, .075, [(.11, 2650, 3050), (.09, 3300, 2900), (.16, 2700, 2450)]),
        (6.8,   .55, .050, [(.07, 3500, 3800)]*4),
        (10.9, -.30, .060, [(.20, 2150, 2380), (.24, 2380, 1950)]),
        (14.6,  .72, .065, [(.10, 2900, 3250), (.10, 2900, 3250), (.18, 3350, 2700)]),
        (18.9, -.70, .045, [(.06, 3700, 3500)]*5),
        (21.7,  .20, .055, [(.22, 2300, 2050), (.20, 2050, 2250)])
    ]:
        for s, f, g in phrase:
            t = time(s)
            y = np.sin(TAU*(f*t+(g-f)*t*t/(2*s))) * (.82+.18*np.sin(TAU*28*t))
            put(x, at, y*edge(t, .025, s*.55), a, pan, True)
            at += s+.055

    save('night_loop', x, -34, -16, loop=True)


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


def pluck(note, s, soft=.5):
    """
    A small harp: gut strings, played with the flesh of the finger.

    Where the string is plucked decides which harmonics are missing.
    Each harmonic fades twice, first quickly and then slowly, the high ones first.
    """
    f = hz(note) * rng.uniform(.9995, 1.0005)
    t = time(s)
    y = np.zeros_like(t)

    point = rng.uniform(.30, .42)
    side = rng.uniform(.0002, .0005)

    for k in range(1, 15):
        g = f*k

        if g > min(6200, .42*SR):
            break

        a = np.sin(np.pi*point*k) / k**(1.55+.75*soft) / (1+(g/3000)**2)

        # A little more wood in the low strings.
        a *= 1+.35*np.exp(-((g-190)/90)**2)

        decay = 1.75*(196/f)**.38 / (1+.22*(k-1)+.012*(k-1)**2)
        a0 = rng.uniform(-.3, .3)

        y += a*(
            .50*np.sin(TAU*g*t+a0)*np.exp(-t/(.40*decay))
            + .58*np.sin(TAU*g*(1+side)*t+a0)*np.exp(-t/(1.5*decay))
        )

    # The finger leaving the string.
    y[:frames(.03)] += .012*rub(.03, 600, 2600, .002, .026)

    return y*edge(t, .005, min(.45, .4*s))


def flute(note, s):
    """A wooden flute: nearly a pure tone, a soft start, breath, and a slow vibrato that comes in late."""
    f = hz(note) * rng.uniform(.9985, 1.0015)
    t = time(s)
    drift = rng.uniform(0, TAU)
    late = rise((t-.22)/.5)
    phase = TAU*f*t + late*.105*np.sin(TAU*4.9*t+drift) - .35*np.exp(-t/.045)

    y = np.sin(phase) + .20*np.sin(2*phase+.4) + .075*np.sin(3*phase+.9)
    y += .055*air(s, .8*f, 3.2*f) + .05*rub(s, 1200, 3600, .008, .9*s)*np.exp(-t/.05)
    y *= 1+late*.07*np.sin(TAU*4.9*t+drift+1.1)

    return y*edge(t, min(.075, .3*s), min(.30, .45*s))


def horn(note, s):
    """A soft brass horn, played some way off: brighter while it is louder."""
    f = hz(note) * rng.uniform(.998, 1.002)
    t = time(s)
    loud = rise(t/.075) * (.72+.28*np.exp(-t/.30)) * rise((s-t)/min(.40, .55*s))
    phase = TAU*f*t + .05*np.sin(TAU*5.1*t+rng.uniform(0, 6))*rise((t-.3)/.4) - .5*np.exp(-t/.03)
    y = np.zeros_like(t)

    for k in range(1, 13):
        if f*k > .4*SR:
            break

        y += np.sin(k*phase+.2*k) / k**.55 * np.exp(-(k-1)*(.92-.50*loud)) / (1+(f*k/2600)**2)

    return .8*y*loud*edge(t, .02, .03)


def drum(f, s=.8):
    """A wide drum with a felt mallet."""
    t = time(s)
    y = np.sin(TAU*(f*t + .55*f*.035*(1-np.exp(-t/.035)))) * np.exp(-t/(.21*s/.8))
    y += .30*np.sin(TAU*1.59*f*t) * np.exp(-t/.09)
    y += .13*rub(s, 120, 900, .002, .1)*np.exp(-t/.03)

    return y*edge(t, .006, .2)


def sustain(note, s, pipe=False):
    """
    Quiet bowed strings and a breathier pipe.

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
    if len(sys.argv) < 2:
        raise SystemExit("Usage: python make_sounds.py OUTPUT_FOLDER")

    out = Path(sys.argv[1])
    out.mkdir(parents=True, exist_ok=True)

    effects()
    if '--short' not in sys.argv:
        beds()
    table()
