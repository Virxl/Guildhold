"""How much each weekly bonus is worth if a crew picks it EVERY week. Usage: python twists.py   (about 30 seconds)

This is a worst case for balance: in the game the bonus follows the crew's choice, so it can change weekly.
"""
from concurrent.futures import ProcessPoolExecutor
from model import *
from run import TYPICAL, behind, lg

SEEDS = range(10)
BONUS = {
    'none': {},
    'Walls: station levels cost 15% less': dict(cost0=8.5),
    'Gate: rallies give 40 minutes, not 30': dict(rally_minutes=40),
    'Beacon: rebuilding hands you 4 hours, not 2': dict(head_start=4.0),
}


def one(a):
    name, who, seed = a; kinds = TYPICAL if who == 'crew' else [who]
    _, _, s = play(kinds, 98, rules(**BONUS[name]), seed)
    return [[lg(d[i]) for d in s] for i in ((1, 5) if who == 'crew' else (0,))]


if __name__ == '__main__':
    J = [(n, w, s) for n in BONUS for w in ('crew', 'regular') for s in SEEDS]
    with ProcessPoolExecutor(5) as ex: r = dict(zip(J, ex.map(one, J, chunksize=4)))
    print('Days ahead at day 98, against no bonus | regular in crew | casual in crew | solo regular')
    for n in list(BONUS)[1:]:
        g = lambda w, i: sum(behind(r[n, w, s][i], r['none', w, s][i]) for s in SEEDS) / len(SEEDS)
        print(f"{n:45} | {g('crew', 0):5.1f} | {g('crew', 1):5.1f} | {g('regular', 0):5.1f}")
