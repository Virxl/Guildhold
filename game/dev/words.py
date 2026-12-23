"""Checks every text of the game: python game/dev/words.py [commit]
1. No word that no longer fits the game (weeks, Sundays, favors) or that suggests leaving it.
2. The same % placeholders as in the commit to compare with (HEAD if you give none).
3. No text much longer than it was there, because it sits in a small box.
4. Every name in what people say belongs to somebody or some place that exists.
"""
import glob, json, os, re, subprocess, sys

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SINCE = sys.argv[1] if len(sys.argv) > 1 else "HEAD"

FORBIDDEN = {
    "the old calendar": r"\bweek(s|ly|end|ends)?\b|\b(sun|mon|tues|wednes|thurs|fri|satur)days?\b|\bdeadlines?\b",
    "the old west": r"\bgangs?\b|\bhideouts?\b|\bstrongbox|\bcrowbars?\b|\bguns?\b|\bcash\b|\$|\bsheriff|\brailroad|\btrains?\b|\bsaloon|\brob(s|bed|ber|bers|bery)?\b|\bpayroll|\boutlaw|\bposters? of\b|\bsmall jobs?\b|\btargets?\b|\bdollars?\b|\btelegra|\bcowboy|\bpistol|\brifle|\bmoonshine|\bgunsling|\bsafecrack|\bmov(e|es|ed|ing) the (hideout|town)\b",
    "old words": r"\bshifts?\b|\bgold bars?\b|\bfavou?rs?\b|\bheists?\b|\bjob plans?\b|\bscouting\b|\bgetaway\b|\beffort\b|\bmarks?\b|\bhalf an hour of\b",
    "a raid called a job": r"\b(this|the|our|your|last|next|big|a|week's) job\b",
    "a small job called a raid": r"\b(every|each) raid (earns|gives|pays)\b",
    "leaving the game": r"\bcome back\b|\bcoming back\b|\b(close|leave|quit) the game\b|\bwhile (you're|you are|you were) (away|gone|out)\b|\b(once|when|after) you('ve| have) been away\b|\byou've been gone\b|\bwhile you sleep\b|\btomorrow\b|\bsee you\b|\banother day\b",
    "resting": r"\bget some (sleep|rest)\b|\b(go|going) to bed\b|\b(take|have) a (break|rest)\b|\bbreaks\b|\bgood night\b",
}
# file and path: why it may stay
ALLOWED = {
    "talk.json player.1.remark.2.says": "a job as in work: Ada's aunt would have hired you",
}
# People, places and things in the stories that are not in the gang and have no town of their own.
OTHERS = "Harrow Gus Margaret M I God".split()
SPOKEN = ("talk.json", "story.json", "first.json arrivals", "first.json opening", "content.json weeks")

checks = 0
failed = []


def ok(good, what):
    global checks
    checks += 1
    if not good:
        failed.append(what)


def texts(node, path=()):
    """Every text with its path. Single words in small letters are codes for the program, not texts."""
    if isinstance(node, dict):
        for k, v in node.items():
            if k != "about":
                yield from texts(v, path + (k,))
    elif isinstance(node, list):
        for i, v in enumerate(node):
            yield from texts(v, path + (str(i),))
    elif isinstance(node, str) and not re.fullmatch(r"[a-z_0-9]+", node):
        yield ".".join(path), node


def before(name):
    """The file as it was, or nothing if it is new."""
    p = subprocess.run(["git", "show", "%s:./%s" % (SINCE, name)], cwd=GAME, capture_output=True)
    return dict(texts(json.loads(p.stdout.decode("utf8")))) if p.returncode == 0 else {}


def places(s):
    return re.findall(r"%[-+0-9.]*[a-z%]|\{[a-z]+\}", s)


names = sorted(os.path.relpath(p, GAME).replace("\\", "/") for p in glob.glob(GAME + "/**/*.json", recursive=True))
data = {n: json.load(open(os.path.join(GAME, n), encoding="utf8")) for n in names}
gang = [p["name"] for p in data["content.json"]["company"]]
known = set(OTHERS)
for whole in gang + [w[k] for w in data["content.json"]["weeks"] for k in ("town", "tower")]:
    known.update(re.findall(r"[A-Z]\w*", whole))

for name in names:
    old = before(name)
    now = dict(texts(data[name]))
    for path, s in now.items():
        at = "%s %s" % (name, path)
        for why, rule in FORBIDDEN.items():
            hit = re.search(rule, s, re.I)
            ok(not hit or at in ALLOWED, "%s: %s, \"%s\" in: %s" % (at, why, hit and hit.group(), s))
        if path in old and s != old[path]:
            # the opening may use {name} in whichever line reads best
            ok(places(s) == places(old[path]) or at.startswith("first.json opening"), "%s: placeholders %s were %s: %s" % (at, places(s), places(old[path]), s))
            ok(len(s) <= max(len(old[path]) * 1.2, len(old[path]) + 14), "%s: %d letters, was %d: %s" % (at, len(s), len(old[path]), s))
        if at.startswith(SPOKEN):
            for m in re.finditer(r"(?<=[a-z,;:'’] )[A-Z][a-z]*", s):
                ok(m.group() in known, "%s: who or what is %s? %s" % (at, m.group(), s))

for who in [t["maker"] for t in data["story.json"]["towns"]] + [r["who"] for p in data["talk.json"]["player"] for r in p["remark"]] + [f["who"] for f in data["talk.json"]["firsts"].values()] + list(data["talk.json"]["talk"]):
    ok(who in gang, "nobody in the gang is called " + who)
ok("".join(data["first.json"]["opening"]).count("{name}") == 1, "the opening says your name once")
for at in ALLOWED:
    name, path = at.split(" ", 1)
    s = dict(texts(data[name])).get(path, "")
    ok(any(re.search(r, s, re.I) for r in FORBIDDEN.values()), "%s is allowed something it no longer says" % at)

for f in failed:
    print("FAIL", f)
print("RESULT %d checks, %d failed" % (checks, len(failed)))
sys.exit(1 if failed else 0)
