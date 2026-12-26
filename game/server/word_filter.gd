extends RefCounted
## Finds unwanted words in a line, also when they are written with spaces, dots, digits, accents or repeated letters: "b.a.d", "b4d", "baaad", "b a d".
## Ordinary words that only contain one are left alone. The lists are words.txt and filter.txt, see server/README.md. A line in them:
##   word      as a word of its own, and with an s at its end
##   word*     at the beginning of a word      *word*   anywhere in a word
##   two words also written as one             +word    an ordinary word that is always allowed (+word* and so on too)
## A number is never read as letters: not in "45s", "15hits" or "5 hits". Only a single digit at the beginning of a word, or one inside of it, can stand for a letter.
## Signs are compared as plain letters: a letter with an accent, one from another alphabet that looks the same, and digits inside a word all count as the letter they look like.

const SIGNS := {"0": "o", "1": "il", "3": "e", "4": "a", "5": "s", "6": "g", "7": "t", "8": "b", "9": "g", "@": "a", "$": "s", "!": "i", "|": "il", "€": "e"}
const ALIKE := {a = "àáâãäåāăąǎαаæ", b = "вβ", c = "çćĉċčс", d = "ďđð", e = "èéêëēĕėęěεеё", f = "ƒ", g = "ĝğġģ", h = "ĥħнһ", i = "ìíîïĩīĭįıιії", j = "ĵј", k = "ķĸκк", l = "ĺļľŀłӏ", m = "мμ", n = "ñńņňŋ", o = "òóôõöøōŏőοо", p = "ρр", r = "ŕŗř", s = "śŝşšѕșß", t = "ţťŧτтț", u = "ùúûüũūŭůűųυ", v = "ν", w = "ŵẁẃẅ", x = "χх", y = "ýÿŷу", z = "źżž"}
const VOWELS := "aeiouy"
static var _same := {}               # a sign: the plain letter

var bad := {}                        # first letter: the words that begin with it
var good := {}
var count := 0
var steps := 0                        # how much work it was, for the test


class Word:
	var runs := []; var from := false; var to := false; var size := 0        # runs: [letter, how many of them at least, a space may follow]. from, to: something may stand before it, after it


func read(lines: Array) -> void:
	bad.clear(); good.clear(); count = 0
	for l: String in lines:
		var s := l.strip_edges().to_lower(); if s == "" or s.begins_with("#"): continue
		var w := Word.new(); var list := good if s.begins_with("+") else bad; s = s.trim_prefix("+"); w.from = s.begins_with("*"); w.to = s.ends_with("*")
		for c in s.replace("*", ""):
			if c == " ":
				if not w.runs.is_empty(): w.runs[-1][2] = true
				continue
			var x := _plain(c); if x == "": x = str(SIGNS.get(c, "")).left(1)
			if x == "": continue
			w.size += 1
			if not w.runs.is_empty() and w.runs[-1][0] == x and not w.runs[-1][2]: w.runs[-1][1] += 1
			else: w.runs.append([x, 1, false])
		if w.size < 2: continue
		if not list.has(w.runs[0][0]): list[w.runs[0][0]] = []
		list[w.runs[0][0]].append(w); count += 1
## A letter as it would be without its accent, or "" if it is none.
static func _plain(c: String) -> String:
	if _same.is_empty(): for k: String in ALIKE: for x: String in ALIKE[k]: _same[x] = k
	c = c.to_lower(); var u := c.unicode_at(0); if u >= 0xff41 and u <= 0xff5a: c = String.chr(u - 0xff41 + 97); u = c.unicode_at(0)        # wide letters
	if u >= 97 and u <= 122: return c
	if _same.has(c): return _same[c]
	return c if u > 127 and (c != c.to_upper() or u >= 0x5d0 and not (u >= 0x2000 and u <= 0x303f) and not (u >= 0xfe00 and u <= 0xffff) and u < 0x1f000) else ""


## What is a letter in a line, where it stands, and what lies before it: 0 nothing, 1 a sign, 2 a space, 3 an apostrophe.
class Line:
	var at := PackedInt32Array(); var says: Array[String] = []; var gap := PackedInt32Array(); var sign := PackedByteArray(); var high := PackedByteArray(); var piece := PackedInt32Array()
	var ends := PackedInt32Array(); var first := PackedByteArray(); var one := {}        # where its sign ends, whether a word can begin here, and for each piece the letter it is made of, or -, and what lies before it
func _look(s: String) -> Line:
	var l := Line.new(); var before := 1; var n := s.length(); var i := 0; var p := 0
	while i < n:
		var c := s[i]; var u := c.unicode_at(0); if u >= 0x300 and u < 0x370: i += 1; continue        # an accent on its own
		if _plain(c) == "" and not SIGNS.has(c): before = 3 if c in ["'", "’", "`", "´"] and before == 0 else 2 if c == " " or before == 2 else 1; i += 1; continue
		var e := i; var letters := false; var last := i        # a run of letters and digits. Digits count as letters only beside one, and a ! only before one
		while e < n:
			var x := s[e]; var v := x.unicode_at(0); if v >= 0x300 and v < 0x370: e += 1; continue
			var is_ := _plain(x) != ""; if not is_ and not SIGNS.has(x): break
			letters = letters or is_; if x not in ["!", "|"]: last = e
			e += 1
		if letters:
			p += 1; var digits := i; while digits <= last and s[digits] >= "0" and s[digits] <= "9": digits += 1
			if digits > i and (digits - i > 1 or _unit(s.substr(digits, last + 1 - digits).to_lower())): i = digits; before = maxi(1, before) if before != 3 else 1        # a number, and what is counted
			for k in range(i, last + 1):
				var x := s[k]; var v := x.unicode_at(0); if v >= 0x300 and v < 0x370: continue
				var pl := _plain(x); var q := l.at.size() - 1
				if before == 0 and q >= 2 and l.gap[q] == 0 and l.gap[q - 1] == 0 and pl != "" and l.says[q] == pl and l.says[q - 1] == pl and l.says[q - 2] == pl and x == x.to_lower(): l.ends[q] = k + 1; continue        # from the fourth on, the same letter says nothing new
				l.ends.append(k + 1); l.at.append(k); l.says.append(pl if pl != "" else str(SIGNS[x])); l.sign.append(int(pl == "")); l.high.append(int(x != x.to_lower())); l.gap.append(before); l.piece.append(p); before = 0
		else: before = maxi(1, before) if before != 3 else 1
		i = e
	var clear := true        # nothing but digits and signs since the last space
	for q in l.at.size():
		clear = q == 0 or l.gap[q] in [1, 2] or (l.gap[q] == 0 and l.sign[q - 1] and clear); l.first.append(int(clear or (l.gap[q] == 0 and l.high[q] and not l.high[q - 1] and not l.sign[q - 1])))
		var x: String = l.says[q]; var r := l.piece[q]; if not l.one.has(r): l.one[r] = [x, l.gap[q]]
		elif l.one[r][0] != x: l.one[r][0] = "-"
	return l
## What comes after a single digit when that is a number: "5s", "5hits", "7its".
static func _unit(rest: String) -> bool: return rest.length() <= 1 or rest.begins_with("hit") or rest in ["its", "sec", "secs"]


## Where unwanted words stand: [[from, to], ...], as places in the line.
func find(s: String) -> Array:
	var out := []; if bad.is_empty() or s == "": return out
	var l := _look(s); var fine := _all(l, good)
	for m: Array in _all(l, bad): if not fine.any(func(q: Array) -> bool: return q[0] <= m[0] and q[1] >= m[1]): out.append([l.at[m[0]], l.ends[m[1] - 1]])
	return out
func has(s: String) -> bool: return not find(s).is_empty()
## The line with stars in their place.
func clean(s: String) -> String:
	for m: Array in find(s): s = s.left(m[0]) + "*".repeat(m[1] - m[0]) + s.substr(m[1])
	return s
func _all(l: Line, list: Dictionary) -> Array:
	var out := []; if list.is_empty(): return out
	var led := false        # the same letter stood before, and a word could begin there: whatever begins here has been found from there. So a long row of one letter is looked at once
	for p in l.at.size():
		var most := 0; var row := p > 0 and l.says[p] == l.says[p - 1] and (l.gap[p] == 0 or _row(l, p)); var skip: bool = row and (led or not l.first[p]); led = bool(l.first[p]) or (row and led); if skip: continue
		var q := p + 1
		while q < l.at.size() and l.says[q] == l.says[p]: q += 1; steps += 1
		var next: String = (l.says[q] if q < l.at.size() else "") + l.says[p]        # the letter that comes after this one, or after a row of it
		for k in l.says[p]: for w: Word in list.get(k, []): if (w.from or l.first[p]) and (w.runs.size() < 2 or w.runs[1][0] in next): most = maxi(most, _fits(l, p, w))
		if most > p: out.append([p, most])
	return out
## Whether p goes on with a row like "s s s", in which nothing is missed if the search begins further left.
func _row(l: Line, p: int) -> bool:
	var r := l.piece[p]; if l.one[r][0] != l.says[p] or l.one[l.piece[p - 1]][0] != l.says[p]: return false
	return l.gap[p] != 2 or (l.one.has(r + 1) and l.one[r + 1][0] == l.says[p] and l.one[r + 1][1] == 2)
## Where the word ends if it begins at p, or 0.
func _fits(l: Line, p: int, w: Word) -> int:
	var n := l.at.size(); var i := p; var wide := false; var r := 0
	for run: Array in w.runs:
		var many := 0; var tries := 0
		while i < n and run[0] in l.says[i]:
			if i > p and l.gap[i] > 0:
				if many >= run[1] and r == w.runs.size() - 1 and tries < 6: tries += 1; var e := _whole(l, p, i, w, wide); if e > 0: return e        # "bad day": the next word is not a part of it
				if many == 0 and w.runs[r - 1][2]: pass        # between the two words of a line
				elif l.gap[i] == 2: wide = true
			i += 1; many += 1; steps += 1
			if many >= run[1] and r < w.runs.size() - 1 and i < n and w.runs[r + 1][0] in l.says[i] and l.sign[i]: break        # a 1 is an i or an l
		if many < run[1]: return 0
		r += 1
	return _whole(l, p, i, w, wide)
## The same, once all its letters are there: whether it stands for itself.
func _whole(l: Line, p: int, i: int, w: Word, wide: bool) -> int:
	var n := l.at.size()
	if l.piece[p] == l.piece[i - 1]:
		return i if w.to or _ends(l, i) else i + 1 if l.gap[i] == 0 and l.says[i] == "s" and _ends(l, i + 1) else 0
	# in pieces: it has to begin and end where a piece does, so that "push it" is nothing
	if (p > 0 and l.gap[p] in [0, 3] and not (w.from and not wide)) or (i < n and l.gap[i] == 0 and not (w.to and not wide)): return 0
	return i if not wide or w.from or _spelled(l, p, i, w) else 0
## Pieces with spaces between them: single letters, or at least one that cannot be a word. "fresh items" and "as so" are ordinary.
func _spelled(l: Line, p: int, e: int, w: Word) -> bool:
	var single := true; var odd := false; var i := p
	while i < e:
		var j := i; var vowel := false; var one := true; var digits := false
		while j < e and l.piece[j] == l.piece[i]: vowel = vowel or l.says[j].left(1) in VOWELS; one = one and l.says[j] == l.says[i]; digits = digits or l.sign[j] == 1; j += 1
		single = single and one; odd = odd or (j - i > 1 and not one and not vowel and not digits); i = j
	return single or (odd and w.size >= 4)
func _ends(l: Line, i: int) -> bool:
	var n := l.at.size(); if i < n and l.gap[i] == 0 and l.high[i] and not l.high[i - 1] and not l.sign[i - 1]: return true
	while i < n and l.gap[i] == 0 and l.sign[i]: i += 1
	return i >= n or l.gap[i] > 0
