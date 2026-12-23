"""Rules engine for the idle/crew baseline. Standard library only, fully deterministic.

Time is in hours. Every number a designer would tune lives in RULES.
"""
import copy, random

RULES = dict(
    # personal workshop
    stations=20, cost0=10.0, cost_step=16.0, cost_accel=1.25, cost_growth=1.13,
    out0=0.5,                  # goods per second from one level of station 1
    out_step=9.0, double_every=25,
    # renewal (prestige)
    insight_unit=3e7, insight_pow=0.45, insight_bonus=0.05,
    head_start=2.0,            # hours of your old output handed to you when you renew
    # away time
    full_hours=24.0, slow_rate=0.25, slow_until=168.0,
    first_session=30,          # minutes, everyone's first visit
    # rally
    rally_every=4.0, rally_hold=6, rally_minutes=30, helper_rally_share=0.5,
    rally_wait_cap=3.0,        # most hours of help that can be waiting for you
    # weekly project: effort is hours worked, never output
    seats=12, helper_effort=40.0,
    stages=[180 * i for i in range(1, 11)],
    shared_marks=[2, 2, 2, 2, 1, 1, 1, 1, 1, 1], shared_full_at=96.0,
    own_marks=18, own_step=8.0,        # personal reward: 1 mark per 8 effort, up to 18
    # tools (permanent, bought with marks)
    tool_cost0=6, tool_cost_step=2, tool_bonus=0.12,
    cheapest_first=False,      # test switch: ignore the suggested buy
)

# visits: (chance the player shows up that day, visit start hours, minutes per visit)
PLAYERS = dict(
    gone=dict(show=0.0, at=[20], mins=5, renew=2.5),        # joined, played once, never came back
    lapsed=dict(show=0.12, at=[20], mins=5, renew=2.5),
    casual=dict(show=0.65, at=[20], mins=8, renew=2.2),
    regular=dict(show=0.92, at=[8, 20], mins=12, renew=1.9),
    active=dict(show=0.99, at=[8, 13, 18, 22], mins=20, renew=1.6),
)


def rules(**kw):
    r = copy.deepcopy(RULES); r.update(kw); return r


class Player:
    def __init__(s, kind, R, seed, joined=0.0):
        s.kind, s.R, s.P = kind, R, PLAYERS[kind]
        s.rng = random.Random(f"{kind}-{seed}")
        s.joined = s.last = joined
        s.bank = 0.0; s.life = 0.0
        s.lv = [0] * R['stations']; s.lv[0] = 1
        s.insight = 0; s.renewals = 0; s.first_renewal = None
        s.marks = 0.0; s.tools = 0; s.total_marks = 0.0
        s.charges = 0.0; s.gifts = 0.0        # gifts = hours of own output waiting
        s.effort_week = 0.0; s.log = []       # (time, event)
        s.best = 0; s.seen_double = set(); s.visits = 0
        s.before = None; s.rebuild = []       # hours to regain pre-renewal output
        s.base = [R['cost0'] * R['cost_step'] ** k * R['cost_accel'] ** (k * (k - 1) / 2) for k in range(R['stations'])]
        s.unit = [R['out0'] * R['out_step'] ** k for k in range(R['stations'])]
        s.price = [0.0] * R['stations']; s.per = [0.0] * R['stations']
        s._mult(); s._requote()

    # ---- workshop
    def _mult(s):
        s.mult = (1 + s.R['insight_bonus'] * s.insight) * (1 + s.R['tool_bonus']) ** s.tools
        s._rate()

    def _requote(s):
        for k in range(s.R['stations']): s._quote(k)

    def station_out(s, k, n):
        return s.unit[k] * n * 2.0 ** (n // s.R['double_every'])

    def _rate(s):
        s.rate = 3600 * s.mult * sum(s.station_out(k, n) for k, n in enumerate(s.lv) if n)

    def cost(s, k):
        return s.base[k] * s.R['cost_growth'] ** s.lv[k]

    def earn(s, hours):
        g = s.rate * hours; s.bank += g; s.life += g

    def _quote(s, k):
        """Price of the next level of station k, and price per unit of extra output before multipliers."""
        n, D, g = s.lv[k], s.R['double_every'], s.R['cost_growth']
        c = s.base[k] * g ** n; now = s.station_out(k, n); per = c / (s.station_out(k, n + 1) - now)
        nxt = D - n % D
        if n and nxt <= 8:                    # look ahead to a nearby doubling
            per = min(per, c * (g ** nxt - 1) / (g - 1) / (s.station_out(k, n + nxt) - now))
        s.price[k], s.per[k] = c, per

    def best_buy(s):
        """Shortest payback, counting the wait. The game shows this as the suggested buy.
        Returns (score, station, price, payback hours)."""
        n = min(s.R['stations'], s.best + 2); m = 3600 * s.mult; bank, rate = s.bank, s.rate; top = None
        if s.R['cheapest_first']:
            k = min(range(n), key=s.price.__getitem__); return s.price[k], k, s.price[k], s.per[k] / m
        for k in range(n):
            c = s.price[k]; pay = s.per[k] / m; score = pay + (c - bank) / rate if c > bank else pay
            if top is None or score < top[0]: top = (score, k, c, pay)
        return top

    def shop(s, t, patience):
        D, g = s.R['double_every'], s.R['cost_growth']
        for _ in range(2000):
            _, k, c, pay = s.best_buy()
            if c > s.bank:
                if (c - s.bank) / s.rate <= patience: return
                opts = [(s.price[j], j) for j in range(min(s.R['stations'], s.best + 2))
                        if s.price[j] <= s.bank and s.per[j] / (3600 * s.mult) < 24]
                if not opts: return
                c, k = max(opts)
            n = D - s.lv[k] % D; bulk = c * (g ** n - 1) / (g - 1)
            if bulk > 0.05 * s.bank: n, bulk = 1, c     # cheap ones are bought "to the next doubling"
            before = s.station_out(k, s.lv[k])
            s.bank -= bulk; s.lv[k] += n
            if k > s.best: s.best = k; s.log.append((t, f'station {k + 1}'))
            if s.lv[k] % D == 0 and (k, s.lv[k]) not in s.seen_double:
                s.seen_double.add((k, s.lv[k])); s.log.append((t, f'doubling {k + 1}@{s.lv[k]}'))
            s.rate += 3600 * s.mult * (s.station_out(k, s.lv[k]) - before); s._quote(k)
            if s.before and s.rate >= s.before[1]: s.rebuild.append(t - s.before[0]); s.before = None

    def insight_at(s, life): return int((life / s.R['insight_unit']) ** s.R['insight_pow'])

    def maybe_renew(s, t):
        b = s.R['insight_bonus']; new = s.insight_at(s.life)
        need = 1.5 if s.renewals == 0 else s.P['renew']
        if (1 + b * new) / (1 + b * s.insight) >= need:
            s.insight = new; s.renewals += 1; s.log.append((t, 'renewal'))
            if s.first_renewal is None: s.first_renewal = t - s.joined
            s.before = (t, s.rate)
            s.lv = [0] * s.R['stations']; s.lv[0] = 1; s.bank = s.rate * s.R['head_start']; s._mult(); s._requote(); return True

    def add_marks(s, t, m):
        s.marks += m; s.total_marks += m
        while s.marks >= (c := s.R['tool_cost0'] + s.R['tool_cost_step'] * s.tools):
            s.marks -= c; s.tools += 1; s.log.append((t, 'tool'))
        s._mult()

    # ---- visits
    def visit(s, t, crew):
        R = s.R; away = t - s.last; s.visits += 1
        def counted(h): return min(h, R['full_hours']) + R['slow_rate'] * max(0, min(h, R['slow_until']) - R['full_hours'])
        h = counted(away); s.earn(h + s.gifts); s.gifts = 0.0
        s.charges = min(R['rally_hold'], s.charges + away / R['rally_every'])
        s.effort_week += min(away, R['full_hours'])
        n = int(s.charges); s.charges -= n
        s.earn(n * R['rally_minutes'] / 60)
        if crew: crew.gift(s, n, t)
        mins = s.P['mins'] if s.visits > 1 else s.R['first_session']; step = 1 / 60
        for i in range(mins):
            s.shop(t + i * step, patience=2 * step)
            if s.maybe_renew(t + i * step): s.shop(t + i * step, 2 * step)
            s.earn(step)
        s.shop(t + mins * step, patience=0)
        s.effort_week += mins * step; s.last = t + mins * step


class Crew:
    """12 seats. A seat that is empty, resting or weak counts as its helper."""
    def __init__(s, R): s.R = R; s.members = []; s.stages_total = 0; s.history = []

    def awake(s, t): return [m for m in s.members if t - m.last < 168]

    def gift(s, giver, n, t):
        R = s.R; mates = [m for m in s.awake(t) if m is not giver]
        for _ in range(n):
            if mates:                          # spread evenly, never aimed
                m = min(mates, key=lambda m: m.gifts); m.gifts = min(R['rally_wait_cap'], m.gifts + R['rally_minutes'] / 60)
        # rallies from helpers, so a solo player still comes home to something
        f = max(0, 1 - len(mates) / 4)
        giver.gifts += f * R['helper_rally_share'] * n * R['rally_minutes'] / 60

    def settle(s, t):
        R = s.R
        seats = [max(R['helper_effort'], m.effort_week) for m in s.members]
        total = sum(seats) + R['helper_effort'] * (R['seats'] - len(seats))
        stage = sum(total >= x for x in R['stages']); shared = sum(R['shared_marks'][:stage])
        for m in s.members:
            own = min(R['own_marks'], int(m.effort_week // R['own_step']))
            m.add_marks(t, own + round(shared * min(1.0, m.effort_week / R['shared_full_at'])))
            m.effort_week = 0.0
        s.stages_total += stage; s.history.append((total, stage)); return stage


def play(kinds, days, R=None, seed=0, join=None, away=None):
    """join: {index: day joined}. away: {index: (first day, last day)}. Returns (crew, players, daily lifetime goods)."""
    R = R or rules(); join = join or {}; away = away or {}; crew = Crew(R); snaps = []
    ps = [Player(k, R, f"{seed}-{i}", 24.0 * join.get(i, 0)) for i, k in enumerate(kinds)]
    for d in range(days):
        ev = []
        for i, p in enumerate(ps):
            if d < join.get(i, 0): continue
            if d == join.get(i, 0):                 # everyone plays a first session in the evening they join
                crew.members.append(p); p.joined = p.last = d * 24 + 20 + p.rng.random()
                ev.append((p.joined, i)); continue
            here = p.rng.random() < p.P['show']; gone = away.get(i, (days, days))
            todays = [(d * 24 + h + p.rng.random(), i) for h in p.P['at']] if here else []
            if not gone[0] <= d <= gone[1]: ev += todays      # drawn either way, so a break does not change later luck
        for t, i in sorted(ev):
            p = ps[i]
            if t >= p.last: p.visit(t, crew)
        if d % 7 == 6: crew.settle((d + 1) * 24.0)
        snaps.append([p.life for p in ps])
    return crew, ps, snaps
