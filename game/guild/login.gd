class_name Login extends RefCounted
## What the game and the server both have to know about accounts: how a name and a password look, and how a password is turned into something else before it leaves the game.
## The server never hears the password itself. It gets the result of ROUNDS rounds, puts it through more of them with a salt of its own, and keeps only that.

const ROUNDS := 200000
const LEAST := 8                           # letters in a password
const NAME_LEAST := 3
const NAME_MOST := 20


## "" or what is wrong with it, a key of account.why in guild.json.
static func name_wrong(n: String) -> String:
	if n.length() < NAME_LEAST or n.length() > NAME_MOST: return "name_length"
	for c in n: if not (c >= "a" and c <= "z" or c >= "A" and c <= "Z" or c >= "0" and c <= "9" or c == "_" or c == "-"): return "name_signs"
	return ""
static func pass_wrong(n: String, p: String) -> String: return "pass_short" if p.length() < LEAST else "pass_long" if p.length() > 200 else "pass_name" if p.to_lower() == n.to_lower() else ""
## What goes to the server instead of the password. Takes about half a second on purpose: do it in a thread.
## The old name of the game stays in here: with another word no password would fit any more.
static func sealed(n: String, p: String) -> String: return stretch(p.to_utf8_buffer(), ("guildhold:" + n.to_lower()).to_utf8_buffer(), ROUNDS)


## PBKDF2 with SHA-256, one block of 32 bytes, in hex.
static func stretch(pass_: PackedByteArray, salt: PackedByteArray, rounds: int) -> String:
	var c := Crypto.new(); var u := salt.duplicate(); u.append_array(PackedByteArray([0, 0, 0, 1])); u = c.hmac_digest(HashingContext.HASH_SHA256, pass_, u)
	var x := u.decode_s64(0); var y := u.decode_s64(8); var z := u.decode_s64(16); var w := u.decode_s64(24)
	for i in rounds - 1: u = c.hmac_digest(HashingContext.HASH_SHA256, pass_, u); x ^= u.decode_s64(0); y ^= u.decode_s64(8); z ^= u.decode_s64(16); w ^= u.decode_s64(24)
	u.encode_s64(0, x); u.encode_s64(8, y); u.encode_s64(16, z); u.encode_s64(24, w); return u.hex_encode()


## Letters and digits that nobody mixes up when they write them down: no 0 and O, no 1, I and L.
const SIGNS := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
static func code() -> String:
	var out := ""; var c := Crypto.new()
	while out.length() < 16: for b in c.generate_random_bytes(16): if b < 248 and out.length() < 16: out += SIGNS[b % 31]        # 248 is 8 times 31: every sign is as likely
	return "-".join([out.substr(0, 4), out.substr(4, 4), out.substr(8, 4), out.substr(12, 4)])
static func plain(code_: String) -> String:
	var out := ""; for c in code_.to_upper(): if SIGNS.contains(c): out += c
	return out
