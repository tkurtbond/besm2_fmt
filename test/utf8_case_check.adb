--  Utf8_Case_Check - BESM2_Fmt.Utf8_Case's side of test/utf8_case.py.
--
--    utf8_case_check all   for every code point but the surrogates
--                          whose Lower or Upper is another, a line
--                          "CODE LOWER UPPER" in decimal; first, on
--                          standard error, the Unicode version
--    utf8_case_check       for each line of standard input, a string
--                          in hexadecimal, a line "LOWER UPPER" of
--                          Lower and Upper of it in hexadecimal
--
--  The code points are encoded here and decoded from Lower and Upper's
--  results with nothing of BESM2_Fmt.Utf8_Case's, so a fault in its
--  decoder or encoder shows as well as one in its tables.

with Ada.Command_Line;
with Ada.Text_IO; use Ada.Text_IO;
with BESM2_Fmt.Utf8_Case; use BESM2_Fmt.Utf8_Case;

procedure Utf8_Case_Check is

   Hex : constant String := "0123456789ABCDEF";

   function B (N : Natural) return Character is (Character'Val (N));

   function Encode (C : Natural) return String is
     (if C < 16#80# then (1 => B (C))
      elsif C < 16#800# then (B (16#C0# + C / 64), B (16#80# + C mod 64))
      elsif C < 16#1_0000# then
        (B (16#E0# + C / 4096), B (16#80# + C / 64 mod 64), B (16#80# + C mod 64))
      else
        (B (16#F0# + C / 262144), B (16#80# + C / 4096 mod 64),
         B (16#80# + C / 64 mod 64), B (16#80# + C mod 64)));

   --  The code point S encodes, S being one well-formed sequence;
   --  Natural'Last if it isn't one sequence's length.
   function Decode (S : String) return Natural is
      C : Natural;
   begin
      case S'Length is
         when 1 => return Character'Pos (S (S'First));
         when 2 => C := Character'Pos (S (S'First)) - 16#C0#;
         when 3 => C := Character'Pos (S (S'First)) - 16#E0#;
         when 4 => C := Character'Pos (S (S'First)) - 16#F0#;
         when others => return Natural'Last;
      end case;
      for I in S'First + 1 .. S'Last loop
         C := C * 64 + Character'Pos (S (I)) - 16#80#;
      end loop;
      return C;
   end Decode;

   function To_Hex (S : String) return String is
      R : String (1 .. 2 * S'Length);
   begin
      for I in S'Range loop
         R (2 * (I - S'First) + 1) := Hex (Character'Pos (S (I)) / 16 + 1);
         R (2 * (I - S'First) + 2) := Hex (Character'Pos (S (I)) mod 16 + 1);
      end loop;
      return R;
   end To_Hex;

   function From_Hex (S : String) return String is
      function V (Ch : Character) return Natural is
        (if Ch in '0' .. '9' then Character'Pos (Ch) - Character'Pos ('0')
         else Character'Pos (Ch) - Character'Pos ('A') + 10);
      R : String (1 .. S'Length / 2);
   begin
      for I in R'Range loop
         R (I) := B (16 * V (S (S'First + 2 * I - 2)) + V (S (S'First + 2 * I - 1)));
      end loop;
      return R;
   end From_Hex;

   function Image (N : Natural) return String is
      S : constant String := Natural'Image (N);
   begin
      return S (S'First + 1 .. S'Last);
   end Image;

begin
   if Ada.Command_Line.Argument_Count = 1
     and then Ada.Command_Line.Argument (1) = "all"
   then
      Put_Line (Standard_Error, Version);
      for C in 0 .. 16#10_FFFF# loop
         if C not in 16#D800# .. 16#DFFF# then
            declare
               L : constant Natural := Decode (Lower (Encode (C)));
               U : constant Natural := Decode (Upper (Encode (C)));
            begin
               if L /= C or else U /= C then
                  Put_Line (Image (C) & " " & Image (L) & " " & Image (U));
               end if;
            end;
         end if;
      end loop;
   else
      while not End_Of_File loop
         declare
            S : constant String := From_Hex (Get_Line);
         begin
            Put_Line (To_Hex (Lower (S)) & " " & To_Hex (Upper (S)));
         end;
      end loop;
   end if;
end Utf8_Case_Check;
