"""Second, independent engine. Astra-1 wrote it from the written rules without seeing model.py;
Claude then updated the rules to the final version. Used only to cross-check run.py."""
import math
import random
from collections import defaultdict, namedtuple
from functools import lru_cache
from heapq import heapify, heappush, heapreplace
from statistics import mean

SEEDS = 10
DAYS = 98
WEEKS = DAYS // 7
HOUR = 3600
DAY = 24 * HOUR
WEEK = 7 * DAY
JOIN = 19 * HOUR
CHARGE = 4 * HOUR
RALLY = HOUR / 2
STATIONS = 20
CHECKPOINTS = (1, 7, 30, 90)

# Calendar days run from day 0 through day 97.
# Day 1's observation is the first midnight after joining.
# First renewal times are measured in elapsed days from joining.

Kind = namedtuple("Kind", "chance hours minutes match ratio10")
KINDS = {
    "lapsed":  Kind(0.12, (20,), 5, 0.0, 25),
    "casual":  Kind(0.65, (20,), 8, 0.0, 22),
    "regular": Kind(0.92, (8, 20), 12, 0.0, 19),
    "active":  Kind(0.99, (8, 13, 18, 22), 20, 0.0, 16),
    "visitor": Kind(1 / 7, (20,), 3, 0.0, 25),
}

BASE_PRICE = tuple(
    10.0 * 16**k * 1.25**(k * (k - 1) // 2)
    for k in range(STATIONS)
)
BASE_RATE = tuple(0.5 * 9**k for k in range(STATIONS))
BUNDLE_COST = tuple((1.13**n - 1) / 0.13 for n in range(9))
STAGE_MARKS = (0, 2, 4, 6, 8, 9, 10, 11, 12, 13, 14)


def units(n):
    return n * (1 << (n // 25))


@lru_cache(maxsize=None)
def offers(k, n):
    # Each offer contains unmultiplied payback, station, cost,
    # additional unmultiplied output, and resulting level.
    price = BASE_PRICE[k] * 1.13**n
    rate = BASE_RATE[k]
    old = units(n)
    gain = rate * (units(n + 1) - old)
    single = (price / gain, k, price, gain, n + 1)
    distance = 25 - n % 25

    if 2 <= distance <= 8:
        cost = price * BUNDLE_COST[distance]
        gain = rate * (units(n + distance) - old)
        bundle = (cost / gain, k, cost, gain, n + distance)
        return tuple(sorted((single, bundle)))

    return (single,)


def alternative(menu, cash, rate, limit, leaving):
    # Multiplying all scores by M preserves their ordering.
    # An unaffordable winner means waiting until the next decision.
    best_score = math.inf
    winner = None
    index = -1

    for i, options in enumerate(menu):
        for offer in options:
            payback, _, cost, _, _ = offer
            if payback > limit or payback >= best_score:
                break

            if cost <= cash:
                best_score = payback
                winner = offer
                index = i
                break

            if not leaving:
                score = payback + (cost - cash) / rate
                if score < best_score:
                    best_score = score
                    winner = None
                    index = -1

    return index, winner


class Workshop:
    __slots__ = (
        "cash", "lifetime", "rate", "insight", "best", "menu",
        "renewals", "first", "ratio10", "history", "idle_paid",
        "tool_factor", "multiplier", "joined",
    )

    def __init__(self, ratio10):
        self.lifetime = 0.0
        self.insight = 0
        self.best = 0
        self.renewals = 0
        self.first = None
        self.ratio10 = ratio10
        self.history = []
        self.idle_paid = 0.0
        self.tool_factor = 1.0
        self.multiplier = 1.0
        self.reset()

    def reset(self):
        self.cash = 0.0
        self.rate = BASE_RATE[0]
        self.menu = [offers(0, 1)]
        for k in range(1, min(STATIONS, self.best + 2)):
            self.menu.append(offers(k, 0))
        heapify(self.menu)

    def set_tools(self, tools):
        self.tool_factor = 1.12**tools
        self.multiplier = (1 + 0.05 * self.insight) * self.tool_factor

    def earn(self, seconds):
        goods = seconds * self.rate * self.multiplier
        self.cash += goods
        self.lifetime += goods

    def accrue_away(self, elapsed):
        # Midnight observations and weekly tool changes must preserve
        # the original away-time cap across consecutive days.
        effective = min(elapsed, DAY)
        effective += 0.25 * min(max(0.0, elapsed - DAY), WEEK - DAY)
        self.earn(effective - self.idle_paid)
        self.idle_paid = effective

    def renew_if_ready(self, now):
        entitled = int((self.lifetime / 3e7)**0.45)
        ratio10 = self.ratio10 if self.renewals else 15

        if 10 * (20 + entitled) < ratio10 * (20 + self.insight):
            return

        if not self.renewals:
            self.first = (now - self.joined) / DAY

        head = 2 * HOUR * self.rate * self.multiplier
        self.renewals += 1
        self.insight = entitled
        self.multiplier = (1 + 0.05 * entitled) * self.tool_factor
        self.reset()
        self.cash = head

    def buy(self, leaving=False):
        cash = self.cash
        rate = self.rate
        menu = self.menu
        best = self.best
        limit = DAY * self.multiplier if leaving else math.inf

        while True:
            # The cheapest payback in the heap is optimal whenever
            # affordable, since every waiting penalty is nonnegative.
            choice = menu[0][0]
            if choice[0] > limit:
                break

            index = 0
            if choice[2] > cash:
                index, choice = alternative(
                    menu, cash, rate, limit, leaving
                )
                if choice is None:
                    break

            _, k, cost, gain, level = choice
            cash -= cost
            rate += gain
            replacement = offers(k, level)

            if index == 0:
                heapreplace(menu, replacement)
            else:
                menu[index] = replacement
                heapify(menu)

            if k > best:
                best = k
                if best + 1 < STATIONS:
                    heappush(menu, offers(best + 1, 0))

        self.cash = cash
        self.rate = rate
        self.best = best

    def visit(self, now, elapsed, bonus, minutes):
        self.accrue_away(elapsed)
        self.idle_paid = 0.0
        self.earn(bonus)

        # Evaluate renewal and purchases on arrival and at minute
        # boundaries. Doubling bundles are purchased atomically.
        self.renew_if_ready(now)
        self.buy()

        for minute in range(1, minutes + 1):
            self.earn(60)
            self.renew_if_ready(now + 60 * minute)
            self.buy(leaving=(minute == minutes))

    def midnight(self, elapsed):
        self.accrue_away(elapsed)
        self.history.append(math.log10(self.lifetime))


class Member:
    __slots__ = (
        "kind", "spec", "rng", "last_start", "last_end", "charge_time",
        "pending", "effort", "marks", "earned", "tools", "shop", "fresh",
    )

    def __init__(self, kind, seed, serial, tracked):
        self.kind = kind
        self.spec = KINDS[kind]
        self.rng = random.Random(f"attendance/{seed}/{kind}/{serial}")
        self.last_start = JOIN
        self.last_end = JOIN
        self.charge_time = 0.0
        self.pending = 0.0
        self.effort = 0.0
        self.marks = 0.0
        self.earned = 0.0
        self.tools = 0
        self.shop = Workshop(self.spec.ratio10) if tracked else None

    def schedule(self, day, index, events):
        rng = self.rng
        spec = self.spec

        if day == 0:
            start = (20 + rng.random()) * HOUR
            self.last_start = self.last_end = start
            if self.shop is not None: self.shop.joined = start
            events.append((start, index, False)); self.fresh = True
            return
        if rng.random() >= spec.chance:
            return

        for hour in spec.hours:
            if day == 0 and hour < 20:
                continue
            start = day * DAY + (hour + rng.random()) * HOUR
            matched = rng.random() < spec.match
            events.append((start, index, matched))

    def visit(self, now, matched, crew, tie_rng):
        elapsed = now - self.last_end
        spec = self.spec
        minutes = 30 if self.fresh else spec.minutes; self.fresh = False

        # Effort counts the gap since departure and the new visit.
        self.effort += (
            min(elapsed / HOUR, 24) * (1.25 if matched else 1.0)
            + minutes / 60
        )

        # Charges accumulate continuously between visit starts.
        held = min(
            6 * CHARGE, self.charge_time + now - self.last_start
        )
        charges = int(held // CHARGE)
        self.charge_time = held - charges * CHARGE
        self.last_start = now

        bonus = self.pending + charges * RALLY
        self.pending = 0.0

        if charges:
            awake = sum(
                now - member.last_start <= WEEK for member in crew
            )

            # All occupied seats are eligible for gifts. Ties in
            # queued reward time are resolved with a separate RNG.
            others = [member for member in crew if member is not self]
            if others:
                for _ in range(charges):
                    least = min(member.pending for member in others)
                    tied = [
                        member for member in others
                        if member.pending == least
                    ]
                    m = tie_rng.choice(tied); m.pending = min(3 * HOUR, m.pending + RALLY)

            helper_fraction = 0.5 * max(0.0, 1 - (awake - 1) / 4)
            self.pending += charges * RALLY * helper_fraction

        if self.shop is not None:
            self.shop.visit(now, elapsed, bonus, minutes)

        self.last_end = now + minutes * 60

    def settle_week(self, stage):
        effort = self.effort
        reward = min(18, math.floor(effort / 8))
        reward += round(STAGE_MARKS[stage] * min(1.0, effort / 96))
        self.earned += reward
        self.marks += reward
        self.effort = 0.0

        while self.marks >= 6 + 2 * self.tools:
            self.marks -= 6 + 2 * self.tools
            self.tools += 1

        if self.shop is not None:
            self.shop.set_tools(self.tools)


Result = namedtuple("Result", "effort stage marks shops")


def simulate(seed, roster, focus, track=False, offset=0):
    counts = defaultdict(int)
    crew = []

    for kind in roster:
        serial = counts[kind] + offset
        counts[kind] += 1
        crew.append(Member(kind, seed, serial, track and kind == focus))

    observed = [member for member in crew if member.kind == focus]
    tracked = [member for member in observed if member.shop is not None]
    tie_rng = random.Random(f"rally/{seed}/{'/'.join(roster)}/{offset}")
    total_effort = 0.0
    total_stage = 0

    for day in range(DAYS):
        events = []
        for index, member in enumerate(crew):
            member.schedule(day, index, events)

        events.sort()
        for now, index, matched in events:
            crew[index].visit(now, matched, crew, tie_rng)

        boundary = (day + 1) * DAY
        for member in tracked:
            member.shop.midnight(boundary - member.last_end)

        if (day + 1) % 7 == 0:
            effort = 40.0 * (12 - len(crew))
            effort += sum(max(40.0, member.effort) for member in crew)
            stage = min(10, int(effort // 180))
            total_effort += effort
            total_stage += stage

            for member in crew:
                member.settle_week(stage)

    return Result(
        total_effort / WEEKS,
        total_stage / WEEKS,
        mean(member.earned for member in observed) / WEEKS,
        [member.shop for member in tracked],
    )


def lag_days(solo_history, crew_history):
    target = solo_history[-1]

    for index, value in enumerate(crew_history):
        if value >= target:
            if index == 0:
                return DAYS - 1.0

            previous = crew_history[index - 1]
            fraction = (target - previous) / (value - previous)
            crossing_day = index + fraction
            return DAYS - crossing_day

    return None


def average_history(shops):
    return [mean(values) for values in zip(*(s.history for s in shops))]


def main():
    typical = (
        ("active",)
        + ("regular",) * 4
        + ("casual",) * 4
        + ("lapsed",) * 3
    )

    scenarios = [
        ("Solo casual", ("casual",), "casual"),
        ("Solo regular", ("regular",), "regular"),
        ("Solo active", ("active",), "active"),
        ("Solo lapsed", ("lapsed",), "lapsed"),
        ("3 regulars", ("regular",) * 3, "regular"),
        ("Typical 12", typical, "regular"),
        ("12 casuals", ("casual",) * 12, "casual"),
        ("12 regulars", ("regular",) * 12, "regular"),
        ("11 reg + visitor", ("regular",) * 11 + ("visitor",), "visitor"),
    ]

    results = defaultdict(list)
    shops = defaultdict(list)

    # Each typical regular has a solo counterpart with identical
    # attendance, visit delays, and trade matches.
    for seed in range(SEEDS):
        for label, roster, focus in scenarios:
            track = len(roster) == 1 or label == "Typical 12"
            repeats = 4 if label == "Solo regular" else 1

            for serial in range(repeats):
                result = simulate(seed, roster, focus, track, serial)
                results[label].append(result)
                shops[label].extend(result.shops)

    print(f"{SEEDS} seeds | {DAYS} days | {WEEKS} weeks")
    print(
        f"{'Crew':<18} {'Eff/wk':>8} {'Stage':>6} {'Marks/wk':>9}"
        + "".join(f"{'logD' + str(d):>8}" for d in CHECKPOINTS)
        + f" {'First(d)':>9} {'Renew98':>8}"
    )
    print("-" * 95)

    incomplete = []

    for label, roster, focus in scenarios:
        rows = results[label]
        players = shops[label]
        line = (
            f"{label:<18}"
            f" {mean(r.effort for r in rows):8.2f}"
            f" {mean(r.stage for r in rows):6.2f}"
            f" {mean(r.marks for r in rows):9.3f}"
        )

        if players:
            history = average_history(players)
            line += "".join(f"{history[d - 1]:8.3f}" for d in CHECKPOINTS)
        else:
            line += f"{'-':>8}" * len(CHECKPOINTS)

        if len(roster) == 1:
            firsts = [s.first for s in players if s.first is not None]
            first_text = f"{mean(firsts):.2f}" if firsts else "N/A"
            line += f" {first_text:>9} {mean(s.renewals for s in players):8.2f}"

            if len(firsts) != len(players):
                incomplete.append(
                    f"{label} first renewal reached by "
                    f"{len(firsts)}/{len(players)} players"
                )
        else:
            line += f" {'-':>9} {'-':>8}"

        print(line)

    solo = shops["Solo regular"]
    typical_regulars = shops["Typical 12"]
    paired = [
        lag_days(a.history, b.history)
        for a, b in zip(solo, typical_regulars)
    ]
    crossings = [value for value in paired if value is not None]
    curve_lag = lag_days(
        average_history(solo), average_history(typical_regulars)
    )

    print()
    paired_text = f"{mean(crossings):.3f}" if crossings else "N/A"
    curve_text = f"{curve_lag:.3f}" if curve_lag is not None else "N/A"
    print(
        f"Solo regular lag at D98 = {paired_text} days "
        f"({len(crossings)}/{len(paired)} paired crossings)"
    )
    print(f"Lag from mean daily log10 curves = {curve_text} days")
    print("Marks refer to the regular, sole type, or designated visitor.")
    print("First(d) uses elapsed days from joining. logD uses mean log10 goods.")

    for note in incomplete:
        print(note)


if __name__ == "__main__":
    main()