#!/usr/bin/python3 -I
"""case_tables.py - write the simple case mappings BESM2_Fmt.Utf8_Case
uses, as the Ada spec BESM2_Fmt.Utf8_Case.Tables, to standard output.

    case_tables.py [UCD-DIRECTORY]

The mappings are UnicodeData.txt's simple uppercase and lowercase
fields (12 and 13), from the UCD directory, /usr/share/unicode/ucd by
default.  pounicode builds its Unicode.ToLower and ToUpper from the
same fields, so the Oberon ports, which case-map through pounicode,
give the same bytes as long as both use the same UCD version.  GNAT's
Ada.Wide_Wide_Characters.Handling isn't used: its tables are
Unicode 4.0 and differ from 18.0.0 on 1,696 code points (ova_fmt's PLAN.md §9
item 11).  Regenerate with `make case-tables` when the UCD changes.
"""

import os
import re
import sys

ucd = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/unicode/ucd"
if len(sys.argv) > 2:
    sys.exit("usage: case_tables.py [UCD-DIRECTORY]")

with open(os.path.join(ucd, "ReadMe.txt"), encoding="utf-8") as f:
    m = re.search(r"version (\d+\.\d+\.\d+)", f.read())
    if not m:
        sys.exit("case_tables.py: no version in ReadMe.txt")
    version = m.group(1)

entries = []
with open(os.path.join(ucd, "UnicodeData.txt"), encoding="utf-8") as f:
    for line in f:
        field = line.rstrip("\n").split(";")
        code = int(field[0], 16)
        upper = int(field[12], 16) if field[12] else code
        lower = int(field[13], 16) if field[13] else code
        if upper != code or lower != code:
            entries.append((code, lower, upper))
entries.sort()


def hexa(n):
    return "16#%X#" % n


print("""--  BESM2_Fmt.Utf8_Case.Tables - the simple case mappings of Unicode
--  %s, from the UCD's UnicodeData.txt.  Written by case_tables.py;
--  don't edit.  BESM2_Fmt.Utf8_Case looks them up.

private package BESM2_Fmt.Utf8_Case.Tables is

   Unicode_Version : constant String := "%s";

   type Mapping is record
      Code, Lower, Upper : Natural;
   end record;

   --  Every code point with a simple lowercase or uppercase mapping
   --  other than itself, in order of Code.  Any other maps to itself.
   Mappings : constant array (Positive range <>) of Mapping :=
     (""" % (version, version), end="")
items = ["(%s, %s, %s)" % (hexa(c), hexa(l), hexa(u)) for c, l, u in entries]
lines = []
for i in range(0, len(items), 3):
    lines.append(", ".join(items[i:i + 3]))
print((",\n      ").join(lines) + ");")
print("""
end BESM2_Fmt.Utf8_Case.Tables;""")
