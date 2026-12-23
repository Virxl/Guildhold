"""Runs every scenario and writes results.md. Usage: python run.py   (about a minute)"""
import math, sys, time
from concurrent.futures import ProcessPoolExecutor
from model import *
import crews

SEEDS = tuple(int(a) for a in sys.argv[1:]) or tuple(range(10))      # python run.py 10 11 12 tries other luck
TYPICAL = ['active'] + ['regular'] * 4 + ['casual'] * 4 + ['lapsed'] * 3
MIXES = {
    'solo casual': ['casual'], 'solo regular': ['regular'], 'solo active': ['active'],
    '3 regular friends': ['regular'] * 3, '5 mixed friends': ['active', 'regular', 'regular', 'casual', 'casual'],
    '12, three quarters gone': ['regular'] + ['casual'] * 2 + ['gone'] * 9,
    '12, typical mix': TYPICAL, '12 casual': ['casual'] * 12, '12 regular': ['regular'] * 12,
}
lg = lambda x: math.log10(x + 1)


def crossing(curve, level):
    """Day on which a daily curve first reaches a level, interpolated."""
    for d, v in enumerate(curve):
        if v >= level:
            return d if d == 0 else d - 1 + (level - curve[d - 1]) / max(1e-9, v - curve[d - 1])
    return None


def pacing(who, seed):
    kinds = [who] if who != 'crew' else TYPICAL
    c, ps, s = play(kinds, 120, seed=seed)
    return {k: milestones(ps[kinds.index(k)], s, kinds.index(k)) for k in dict.fromkeys(kinds)}


def behind(lead, trail):
    """Days the second curve trails the first at the end. Negative if it is ahead."""
    n = len(lead) - 1
    if trail[n] <= lead[n]: return n - crossing(lead, trail[n])
    return crossing(trail, lead[n]) - n


def milestones(p, s, i):
    t0 = p.joined / 24
    ev = sorted({0.0, 120.0} | {t / 24 - t0 for t, e in p.log if e != 'tool'})
    return dict(first=p.first_renewal / 24, rebuild=sorted(p.rebuild)[len(p.rebuild) // 2], ren=p.renewals, gap=max(b - a for a, b in zip(ev, ev[1:]) if b <= 90 or a < 90),
                st=[1 + sum(e.startswith('station') and t / 24 - t0 <= d for t, e in p.log) for d in (1, 7, 30, 90, 119)],
                L=[lg(s[d][i]) for d in (0, 6, 29, 89)])


def mix(name, seed, **kw):
    c, ps, s = play(MIXES[name], 98, rules(**kw), seed); by = {}
    for i, p in enumerate(ps):
        by.setdefault(p.kind, []).append(([lg(r[i]) for r in s], p.tools, p.total_marks / 14))
    return dict(stage=sum(h[1] for h in c.history) / len(c.history), effort=sum(h[0] for h in c.history) / len(c.history), by=by)


def newcomer(seed):
    """A regular takes the last seat of a 60-day-old typical crew, against one who starts with a brand-new crew."""
    c, ps, s = play(TYPICAL[:-1] + ['regular'], 104, seed=seed, join={11: 60}); a = [lg(r[11]) for r in s[60:]]
    c2, p2, s2 = play(TYPICAL, 104, seed=seed); b = [lg(r[2]) for r in s2]
    return dict(days_behind=behind(b[:44], a[:44]), worth=ps[11].total_marks / 6, vet=ps[2].total_marks / 14)


def holiday(seed, days):
    """What a break costs a regular in a typical crew, 30 days after returning, in days of progress."""
    _, _, s = play(TYPICAL, 98, seed=seed); _, _, h = play(TYPICAL, 98, seed=seed, away={2: (40, 39 + days)})
    a = [lg(r[2]) for r in s]; b = [lg(r[2]) for r in h]; end = 40 + days + 30
    return behind(a[:end + 1], b[:end + 1])


def rule(m, s):
    a, b = m['by']['regular'][0][0], s['by']['regular'][0][0]
    return dict(crew=m['stage'], solo=s['stage'], lag=behind(a, b), a=a, b=b)


def leech(seed):
    """One visit a week in a strong crew, against doing the same alone."""
    PLAYERS['leech'] = dict(show=1 / 7, at=[20], mins=3, renew=2.5)
    c, ps, s = play(['regular'] * 11 + ['leech'], 98, seed=seed)
    return dict(leech=ps[11].total_marks / 14, honest=ps[0].total_marks / 14)


def alts(seed):
    """One regular player running 9 extra accounts, each opened once a day."""
    PLAYERS['alt'] = dict(show=.92, at=[20], mins=1, renew=9)
    c, ps, s = play(['regular'] + ['alt'] * 9, 98, seed=seed); c1, p1, s1 = play(['regular'], 98, seed=seed)
    c2, p2, s2 = play(['regular'] * 12, 98, seed=seed)
    L = lambda s: [lg(x[0]) for x in s]
    return dict(alone=p1[0].total_marks / 14, with_alts=ps[0].total_marks / 14, honest=p2[0].total_marks / 14, ahead=behind(L(s2), L(s)))


def year(seed):
    """Does the gap between solo and crew keep growing? Regulars, one year."""
    _, _, a = play(TYPICAL, 365, seed=seed); _, _, b = play(['regular'], 365, seed=seed)
    a = [lg(x[1]) for x in a]; b = [lg(x[0]) for x in b]
    return {d: behind(a[:d], b[:d]) for d in (98, 182, 365)}


def first_hour():
    """Second by second, one player following the suggested buy. Clicks add 1 good each."""
    p = Player('regular', rules(), 'first'); t = 0; buys = []; marks = {}; wait = 0
    while t < 3600:
        t += 1; p.earn(1 / 3600)
        if t <= 120: p.bank += 2; p.life += 2
        if t % 2: continue
        _, k, c, _ = p.best_buy()
        if c <= p.bank:
            p.bank -= c; p.lv[k] += 1; buys.append(t)
            if p.lv[k] == 1: p.best = max(p.best, k); marks[f'station {k + 1}'] = t
            if p.lv[k] == 25: marks.setdefault(f'first doubling of station {k + 1}', t)
            p._rate(); p._quote(k)
    gaps = [b - a for a, b in zip([0] + buys, buys)]
    return dict(first=buys[0], ten=buys[9], marks=marks, gap10=max(g for g, b in zip(gaps, buys) if b - g < 600),
                gap60=max(gaps), buys10=sum(b <= 600 for b in buys), buys60=len(buys))


def joining_never_hurts():
    """Try every member strength on many random crews: adding a person must never lower the stage."""
    R = rules(); rng = random.Random(7); bad = 0
    def stage(e): return sum(sum(max(R['helper_effort'], x) for x in e) + R['helper_effort'] * (R['seats'] - len(e)) >= x for x in R['stages'])
    for _ in range(20000):
        e = [rng.uniform(0, 215) for _ in range(rng.randint(1, 11))]
        bad += stage(e + [rng.uniform(0, 215)]) < stage(e)
    return bad


def job(j): return globals()[j[0]](*j[1], **j[2]) if j[0] != 'crews' else crews.run(*j[1], **j[2])
def avg(L): return sum(L) / len(L)


VARIANTS = {'baseline': {}, 'helpers at 20': dict(helper_effort=20.0), 'helpers at 60': dict(helper_effort=60.0),
            'all reward shared': dict(own_marks=0, shared_marks=[5, 4, 4, 3, 3, 3, 3, 3, 2, 2]), 'tools +16%': dict(tool_bonus=.16),
            'no rallies': dict(rally_minutes=0), 'rallies 60 min': dict(rally_minutes=60),
            '12h away time, then nothing': dict(full_hours=12.0, slow_rate=0.0), 'ignores suggested buys': dict(cheapest_first=True)}

CREWS = [(z, True, 'lively', .07, 1) for z in (6, 8, 9, 10, 11, 12, 20, 50)] + [(12, False, 'lively', .07, 1), (12, True, 'random', .07, 1), (12, False, 'random', .07, 1)] + [(z, True, 'lively', .015, 1) for z in (8, 12)] + [(z, True, 'lively', .07, 1.25) for z in (9, 12)]
CREW_SEEDS = range(SEEDS[0], SEEDS[0] + 40)

if __name__ == '__main__':
    t0 = time.time(); J = {}
    for k in ('casual', 'regular', 'active', 'crew'):
        for s in SEEDS: J['pace', k, s] = ('pacing', (k, s), {})
    for n in MIXES:
        for s in SEEDS: J['mix', n, s] = ('mix', (n, s), {})
    for n, kw in list(VARIANTS.items())[1:]:
        for s in SEEDS:
            for mx in ('12, typical mix', 'solo regular'): J['var', n, mx, s] = ('mix', (mx, s), kw)
    for s in SEEDS:
        J['new', s] = ('newcomer', (s,), {})
        for d in (3, 7, 14): J['hol', d, s] = ('holiday', (s, d), {})
        J['leech', s] = ('leech', (s,), {}); J['alts', s] = ('alts', (s,), {})
    for z, mg, fl, tl, hq in CREWS:
        for s in CREW_SEEDS: J['crews', z, mg, fl, tl, hq, s] = ('crews', (z, 200), dict(merge=mg, fill=fl, tail=tl, harsher=hq, spike=8, after=10, seed=s))
    for s in SEEDS: J['year', s] = ('year', (s,), {})
    J['hour'] = ('first_hour', (), {}); J['harm'] = ('joining_never_hurts', (), {})
    with ProcessPoolExecutor(5) as ex: r = dict(zip(J, ex.map(job, J.values(), chunksize=2)))
    o = []; w = o.append; checks = []
    def check(name, ok, got): checks.append((name, ok, got))

    w(f'# Simulation results\n\nGenerated by `python run.py`. Averages of {len(SEEDS)} random seeds. "Days behind" means how much later one player reaches the same point as another.\n')
    w('## Pacing\n\n| Player | Setting | First renewal (day) | Renewals by day 120 | Stations open on day 1 / 7 / 30 / 90 / 119 | Longest gap between personal milestones, first 90 days |\n|---|---|---|---|---|---|')
    for k in ('casual', 'regular', 'active'):
        for m in ('solo', 'crew'):
            x = [r['pace', k if m == 'solo' else 'crew', s][k] for s in SEEDS]
            w(f"| {k} | {'solo' if m == 'solo' else 'typical crew'} | {avg([a['first'] for a in x]):.1f} | {avg([a['ren'] for a in x]):.0f} | {' / '.join(f'{avg(c):.0f}' for c in zip(*[a['st'] for a in x]))} | {avg([a['gap'] for a in x]):.1f} days |")
            check(f'{k}, {m}: milestone gap under 8 days', max(a['gap'] for a in x) < 8, f"worst {max(a['gap'] for a in x):.1f}")
    w('\n**Rebuilding after a renewal** (middle case, until output beats what it was before): ' + ', '.join(f"{k} {avg([r['pace', k, s][k]['rebuild'] for s in SEEDS]):.1f} h" for k in ('casual', 'regular', 'active')) + '.')
    fr = avg([r['pace', 'regular', s]['regular']['first'] for s in SEEDS]); check('regular first renews within 2 days', fr <= 2, f'{fr:.1f}')
    f = r['hour']
    w(f"\n**First hour, following the suggested buy:** first purchase at {f['first']}s, tenth at {f['ten']}s, {f['buys10']} purchases in 10 minutes and {f['buys60']} in an hour. Longest wait: {f['gap10']}s in the first 10 minutes, {f['gap60']}s in the hour. " + ', '.join(f'{a} at {b // 60}m{b % 60:02d}s' for a, b in f['marks'].items()) + '.')
    check('no wait over 60s in first 10 minutes', f['gap10'] <= 60, f"{f['gap10']}s")

    w('\n## Crews\n\n| Crew | Weekly effort | Average stage (of 10) | Marks a week for a regular (or best member) |\n|---|---|---|---|')
    for n in MIXES:
        x = [r['mix', n, s] for s in SEEDS]; k = 'regular' if 'regular' in x[0]['by'] else MIXES[n][0]
        w(f"| {n} | {avg([a['effort'] for a in x]):.0f} | {avg([a['stage'] for a in x]):.1f} | {avg([avg([q[2] for q in a['by'][k]]) for a in x]):.0f} |")
    def lag(a, b, k): return avg([behind(r['mix', a, s]['by'][k][0][0], r['mix', b, s]['by'][k][0][0]) for s in SEEDS])
    w('\n**Cost of not being in a full crew, at day 98:**')
    for b in ('solo regular', '3 regular friends', '12, three quarters gone'):
        d = lag('12, typical mix', b, 'regular'); w(f'- {b}: {d:.0f} days behind a regular in a typical crew of 12.')
        if b == 'solo regular': check('solo regular no more than 30 days behind at day 98', d <= 30, f'{d:.0f}')
    y = {d: avg([r['year', s][d] for s in SEEDS]) for d in (98, 182, 365)}
    w('- Over a longer time, solo regular: ' + ', '.join(f'{v:.0f} days behind at day {d}' for d, v in y.items()) + '.')
    d = lag('12, typical mix', 'solo casual', 'casual'); w(f'- solo casual: {d:.0f} days behind a casual in a typical crew.')
    a = [avg([crossing(r['mix', '12, typical mix', s]['by']['casual'][0][0], r['mix', '12, typical mix', s]['by'][k][0][0][29]) or 98 for s in SEEDS]) for k in ('regular', 'active')]
    w(f'\n**Activity gap in the same crew:** a casual reaches a regular\'s day-30 point on day {a[0] + 1:.0f}, and a very active player\'s on day {a[1] + 1:.0f}.')
    check('casual reaches regular day-30 point by day 75', a[0] + 1 <= 75, f'{a[0] + 1:.0f}')

    w('\n## People problems\n')
    n1 = [r['new', s] for s in SEEDS]
    w(f"- **Late joiner** (regular, joins a crew on its day 60, measured 43 days later): {avg([a['days_behind'] for a in n1]):.1f} days behind someone who started in a new crew. Earns {avg([a['worth'] for a in n1]):.0f} marks a week from the start, against the veteran's {avg([a['vet'] for a in n1]):.0f}.")
    check('late joiner not slower than a fresh starter by over 3 days', avg([a['days_behind'] for a in n1]) <= 3, f"{avg([a['days_behind'] for a in n1]):.1f}")
    h = {d: avg([r['hol', d, s] for s in SEEDS]) for d in (3, 7, 14)}
    w('- **Going away:** ' + ', '.join(f'{d} days off costs {v:.1f} days of progress' for d, v in h.items()) + ' (measured 30 days after returning).')
    check('a 7-day holiday costs no more than 7 days', h[7] <= 7, f'{h[7]:.1f}')
    l = [r['leech', s] for s in SEEDS]; w(f"- **Freeloader** (one visit a week in a strong crew): {avg([a['leech'] for a in l]):.0f} marks a week against {avg([a['honest'] for a in l]):.0f} for a regular member.")
    check('freeloader gets under half', avg([a['leech'] for a in l]) < .5 * avg([a['honest'] for a in l]), f"{avg([a['leech'] for a in l]):.0f} vs {avg([a['honest'] for a in l]):.0f}")
    l = [r['alts', s] for s in SEEDS]; w(f"- **Extra accounts** (one regular opening 9 alts every day): {avg([a['with_alts'] for a in l]):.0f} marks a week, against {avg([a['alone'] for a in l]):.0f} alone and {avg([a['honest'] for a in l]):.0f} in an honest full crew. At day 98 they are {avg([a['ahead'] for a in l]):.0f} days behind the honest crew member.")
    w(f"- **Does adding someone ever lower the crew's result?** {r['harm']} times in 20,000 random crews."); check('adding a member never hurts', r['harm'] == 0, r['harm'])

    w('\n## Crew survival after a launch spike\n\n200 crew-joiners a week for 8 weeks, then 10 a week, measured at week 26. "Settled" means 2+ weeks in. Quit rates are an assumption.\n\n| Crew size | Rules | Median active crewmates | Worst tenth | Settled players with under 4 active crewmates | Worst single run |\n|---|---|---|---|---|---|')
    for z, mg, fl, tl, hq in CREWS:
            x = [r['crews', z, mg, fl, tl, hq, s] for s in CREW_SEEDS]
            w(f"| {z} | {'merging' if mg else 'no merging'}, {'lively-first' if fl == 'lively' else 'random'} joining{', gentler quitting' if tl < .07 else ', quitting 25% faster (free to play)' if hq > 1 else ''} | {avg([a['median'] for a in x]):.0f} | {avg([a['low'] for a in x]):.0f} | {100 * avg([a['lonely'] for a in x]):.0f}% | {100 * max(a['lonely'] for a in x):.0f}% |")

    w('\n## Which rules matter\n\n| Change | Typical crew stage | Solo stage | Solo regular days behind at day 98 | Crew regular slower than baseline | Solo regular slower than baseline |\n|---|---|---|---|---|---|')
    base = None
    for n in VARIANTS:
        x = [rule(*[r['mix', q, s] if n == 'baseline' else r['var', n, q, s] for q in ('12, typical mix', 'solo regular')]) for s in SEEDS]; base = base or x
        w(f"| {n} | {avg([a['crew'] for a in x]):.1f} | {avg([a['solo'] for a in x]):.1f} | {avg([a['lag'] for a in x]):.0f} | " + ' | '.join('-' if n == 'baseline' else f"{avg([behind(p[q], a[q]) for p, a in zip(base, x)]):.0f} days" for q in 'ab') + ' |')
    w('\n## Targets\n\n| Target | Result | Measured |\n|---|---|---|')
    for n, ok, g in checks: w(f"| {n} | {'pass' if ok else '**FAIL**'} | {g} |")
    open('results.md', 'w', encoding='utf8').write('\n'.join(o) + '\n')
    sys.stdout.reconfigure(encoding='utf-8'); print('\n'.join(o)); print(f'\n{time.time() - t0:.0f}s, {sum(not c[1] for c in checks)} failed')
