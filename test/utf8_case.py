#!/usr/bin/python3 -I
"""utf8_case.py - check BESM2_Fmt.Utf8_Case against the UCD and an oracle.

    test/utf8_case.py PROGRAM [UCD-DIRECTORY]

PROGRAM is test/utf8_case_check.adb built (`make test` builds and runs
it). The UCD directory is /usr/share/unicode/ucd by default, as for
case_tables.py; this script reads UnicodeData.txt itself and shares no
code with case_tables.py. Prints "ok - ..." or "not ok - ..." per
check, then "N/M checks passed.", and exits 1 if any failed.

The checks:
- every code point: Lower and Upper of it alone give UnicodeData.txt's
  simple mappings, and the tables are the UCD's version;
- strings of valid and invalid UTF-8: Lower and Upper map each valid
  sequence and pass each invalid byte through unchanged. The oracle is
  Python's UTF-8 decoder, which follows the Unicode Standard's
  Table 3-7, with "surrogateescape", which turns each invalid byte
  into one code point of its own and back.
"""

import os
import random
import re
import subprocess
import sys

if len(sys.argv) not in (2, 3):
    sys.exit("usage: utf8_case.py PROGRAM [UCD-DIRECTORY]")
program = sys.argv[1]
ucd = sys.argv[2] if len(sys.argv) == 3 else "/usr/share/unicode/ucd"

with open(os.path.join(ucd, "ReadMe.txt"), encoding="utf-8") as f:
    version = re.search(r"version (\d+\.\d+\.\d+)", f.read()).group(1)

# code -> (lower, upper), for those that map to another
mappings = {}
with open(os.path.join(ucd, "UnicodeData.txt"), encoding="utf-8") as f:
    for line in f:
        field = line.split(";")
        code = int(field[0], 16)
        upper = int(field[12], 16) if field[12] else code
        lower = int(field[13], 16) if field[13] else code
        if upper != code or lower != code:
            mappings[code] = (lower, upper)

passed = total = 0


def check(ok, name, detail=""):
    global passed, total
    total += 1
    if ok:
        passed += 1
        print("ok - " + name)
    else:
        print("not ok - " + name + (": " + detail if detail else ""))


# ---- Every code point ----
run = subprocess.run([program, "all"], capture_output=True, text=True)
check(run.returncode == 0, "the program runs", run.stderr)
check(run.stderr.strip() == version, "tables are Unicode " + version,
      "the program's are " + run.stderr.strip())
got = {}
for line in run.stdout.splitlines():
    c, low, up = map(int, line.split())
    got[c] = (low, up)
wrong = sorted(c for c in set(got) | set(mappings)
               if got.get(c, (c, c)) != mappings.get(c, (c, c)))
check(not wrong, "%d code points map as UnicodeData.txt says" % len(mappings),
      "%d differ, first U+%04X" % (len(wrong), wrong[0]) if wrong else "")


# ---- Strings ----
def expected(b, which):
    out = []
    for ch in b.decode("utf-8", "surrogateescape"):
        c = ord(ch)
        if 0xDC80 <= c <= 0xDCFF:  # an invalid byte
            out.append(ch)
        else:
            out.append(chr(mappings.get(c, (c, c))[which]))
    return "".join(out).encode("utf-8", "surrogateescape")


named = [
    ("empty", b""),
    ("ASCII", b"Hello, World 09"),
    ("e acute and em dash", "Élan — éclair".encode()),
    ("Greek", "Σκιά σάλος ς".encode()),
    ("sharp s stays", "Weiß".encode()),
    ("Kelvin sign lowers to one byte", "K".encode()),
    ("turned a uppers to three bytes", "ɐ".encode()),
    ("four-byte letters", "\U00010400\U00010428".encode()),
    ("lone continuation byte", b"a\x80b"),
    ("C0 and C1 overlong", b"\xc0\x81\xc1\xbf"),
    ("E0 overlong", b"\xe0\x81\x81"),
    ("surrogate", b"\xed\xa0\x80"),
    ("past U+10FFFF", b"\xf4\x90\x80\x80"),
    ("F5 and FF", b"\xf5\xff"),
    ("truncated at the end", "Σ".encode()[:1]),
    ("truncated before a letter", b"\xe2\x80A"),
    ("Latin-1, not UTF-8", "Élan".encode("latin-1")),
]
rnd = random.Random(1)
# Bytes at the edges of Table 3-7's ranges, and a few ASCII letters
edges = [0x00, 0x41, 0x61, 0x7F, 0x80, 0x8F, 0x90, 0x9F, 0xA0, 0xBF,
         0xC0, 0xC1, 0xC2, 0xC3, 0xCE, 0xDF, 0xE0, 0xE1, 0xE2, 0xEC, 0xED,
         0xEE, 0xEF, 0xF0, 0xF1, 0xF3, 0xF4, 0xF5, 0xFF]
cased = sorted(mappings)
random_cases = []
for _ in range(100000):
    n = rnd.randint(1, 8)
    random_cases.append(bytes(rnd.choice(edges) if rnd.random() < 0.7
                              else rnd.randrange(256) for _ in range(n)))
for _ in range(20000):
    s = "".join(chr(rnd.choice(cased)) if rnd.random() < 0.5
                else chr(rnd.choice([rnd.randrange(0x80),
                                     rnd.randrange(0x80, 0xD800),
                                     rnd.randrange(0xE000, 0x110000)]))
                for _ in range(rnd.randint(1, 6)))
    b = s.encode()
    if rnd.random() < 0.5:  # drop a byte, to cut a sequence
        cut = rnd.randrange(len(b))
        b = b[:cut] + b[cut + 1:]
    random_cases.append(b)

cases = [b for _, b in named] + random_cases
run = subprocess.run([program], input="".join(b.hex().upper() + "\n" for b in cases),
                     capture_output=True, text=True)
lines = run.stdout.splitlines()
check(run.returncode == 0 and len(lines) == len(cases),
      "the program maps %d strings" % len(cases), run.stderr)


def compare(b, line):
    low, up = (bytes.fromhex(x) for x in line.split(" "))
    return low == expected(b, 0) and up == expected(b, 1), low, up


for (name, b), line in zip(named, lines):
    ok, low, up = compare(b, line)
    check(ok, name, "%s gave %s %s" % (b.hex(), low.hex(), up.hex()))
bad = [b for b, line in zip(random_cases, lines[len(named):]) if not compare(b, line)[0]]
check(not bad, "%d random strings, valid and invalid" % len(random_cases),
      "%d wrong, first %s" % (len(bad), bad[0].hex()) if bad else "")

print("%d/%d checks passed." % (passed, total))
sys.exit(0 if passed == total else 1)
