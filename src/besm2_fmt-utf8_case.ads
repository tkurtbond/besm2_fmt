--  BESM2_Fmt.Utf8_Case - lower and upper case for UTF-8 text.
--
--  A copy of ova_fmt's Ova_Fmt.Utf8_Case, renamed (decided by the
--  user, 2026-12-10; PLAN.md, "UTF-8 case mapping"), with its table
--  generator case_tables.py and its check, test/utf8_case.py.  Change
--  it there first, then copy it again.
--
--  Ada.Characters.Handling's To_Lower and To_Upper treat each byte as
--  a Latin-1 character, so on UTF-8 they change bytes inside
--  multi-byte characters: To_Lower turns the C3 that starts "é"
--  (C3 A9) into E3, and To_Upper turns the E2 that starts an em dash
--  (E2 80 94) into C2.  These decode the UTF-8, map each code point,
--  and encode the result.
--
--  The mappings are UnicodeData.txt's, generated into the private
--  child BESM2_Fmt.Utf8_Case.Tables by case_tables.py.  Not GNAT's
--  Ada.Wide_Wide_Characters.Handling: its tables are Unicode 4.0, and
--  differ from 18.0.0 on 1,696 code points, some of them errors (it
--  lowers U+018E to U+0258, not U+01DD).  pounicode, which the ports
--  use, builds its tables from the same file, so both sides give the
--  same bytes from the same UCD version.
--
--  Decided by the user (2026-12-10):
--  - Simple case mapping, one code point to one: "ß" stays "ß" in
--    upper case.  The ports match it with pounicode's Unicode.ToLower
--    and ToUpper.  The result's length in bytes can still differ from
--    S's (U+212A KELVIN SIGN, three bytes, lowers to "k", one).
--  - Invalid UTF-8 passes through unchanged, byte for byte, and only
--    valid sequences are mapped.  Valid means well-formed as the
--    Unicode Standard's Table 3-7 says: shortest form, no surrogates,
--    nothing past U+10FFFF.
--
--  Used by BESM2_Fmt.Entities' case-insensitive sort (Lower only;
--  Upper is kept so that the copy stays whole and its check is
--  ova_fmt's).

package BESM2_Fmt.Utf8_Case is

   function Lower (S : String) return String;
   function Upper (S : String) return String;

   --  The Unicode version of the tables Lower and Upper use, such as
   --  "18.0.0".
   function Version return String;

end BESM2_Fmt.Utf8_Case;
