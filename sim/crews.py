"""How crews of different sizes survive ordinary player loss. Weekly steps, deterministic.

The quit rates are an ASSUMPTION (40% of crew-joiners left after 1 week, 12% after 8 weeks, about 3% after 6 months;
with the gentler tail, about 9% after 6 months).
Crews are assumed to have no effect on quitting, which is the cautious choice.
"""
import random
QUIT = [0.60, 0.30, 0.22, 0.16, 0.12, 0.10, 0.08, 0.07]      # chance to quit in week 1, 2, ... then the last value


def run(size, arrivals, weeks=26, fill='lively', merge=True, seed=1, spike=0, after=0, tail=0.07, harsher=1.0):
    """spike: arrivals only last this many weeks, then drop to `after` a week (a normal Steam launch)."""
    rng = random.Random(f"{size}-{arrivals}-{fill}-{merge}-{seed}")
    crews = []                                     # each crew is a list of ages in weeks
    for w in range(weeks):
        crews = [[a + 1 for a in c if rng.random() > min(0.95, harsher * (QUIT[a] if a < len(QUIT) else tail))] for c in crews]
        crews = [c for c in crews if c]
        if merge:                                  # crews under half full are offered each other; half accept each week
            small = sorted((c for c in crews if 2 * len(c) < size), key=len); crews = [c for c in crews if 2 * len(c) >= size]
            while small:
                c = small.pop(0)
                home = next((d for d in small if len(d) + len(c) <= size), None)
                if home is not None and rng.random() < 0.5: home += c
                else: crews.append(c)
        for _ in range(arrivals if not spike or w < spike else after):
            room = [c for c in crews if len(c) < size]
            if not room: c = []; crews.append(c)
            elif fill == 'lively': c = max(room, key=lambda c: (sum(a >= 2 for a in c), -len(c)))
            else: c = rng.choice(room)
            c.append(0)
    mates = sorted(len(c) - 1 for c in crews for a in c if a >= 2)      # what a settled player sees
    vets = sorted(sum(a >= 4 for a in c) for c in crews for a in c if a >= 2)
    n = len(mates)
    return dict(size=size, arrivals=arrivals, fill=fill, merge=merge, settled=n, crews=len(crews),
                median=mates[n // 2], low=mates[n // 10], vets=vets[n // 2],
                lonely=sum(m < 4 for m in mates) / n)
