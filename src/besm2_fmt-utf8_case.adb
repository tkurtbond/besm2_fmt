with BESM2_Fmt.Utf8_Case.Tables;

package body BESM2_Fmt.Utf8_Case is

   package T renames BESM2_Fmt.Utf8_Case.Tables;

   type Direction is (To_Lower, To_Upper);

   --  C mapped as D says, by binary search in T.Mappings.
   function Mapped (C : Natural; D : Direction) return Natural is
      Lo : Positive := T.Mappings'First;
      Hi : Natural := T.Mappings'Last;
   begin
      while Lo <= Hi loop
         declare
            Mid : constant Positive := (Lo + Hi) / 2;
            M : T.Mapping renames T.Mappings (Mid);
         begin
            if M.Code = C then
               return (case D is when To_Lower => M.Lower, when To_Upper => M.Upper);
            elsif M.Code < C then
               Lo := Mid + 1;
            else
               Hi := Mid - 1;
            end if;
         end;
      end loop;
      return C;
   end Mapped;

   --  The well-formed sequence starting at S (I), if there is one: its
   --  length N (1 .. 4) and code point C.  N = 0 if S (I) doesn't start
   --  one.  The second byte's range depends on the first (Table 3-7),
   --  which rules out overlong forms, surrogates and code points past
   --  U+10FFFF.
   procedure Decode
     (S : String; I : Positive; N : out Natural; C : out Natural)
   is
      B0 : constant Natural := Character'Pos (S (I));
      Lo, Hi : Natural := 16#80#;  --  the second byte's range
   begin
      N := 0;
      C := 0;
      case B0 is
         when 16#00# .. 16#7F# =>
            N := 1; C := B0; return;
         when 16#C2# .. 16#DF# =>
            N := 2; C := B0 - 16#C0#; Hi := 16#BF#;
         when 16#E0# =>
            N := 3; C := 0; Lo := 16#A0#; Hi := 16#BF#;
         when 16#E1# .. 16#EC# | 16#EE# .. 16#EF# =>
            N := 3; C := B0 - 16#E0#; Hi := 16#BF#;
         when 16#ED# =>
            N := 3; C := 16#D#; Hi := 16#9F#;
         when 16#F0# =>
            N := 4; C := 0; Lo := 16#90#; Hi := 16#BF#;
         when 16#F1# .. 16#F3# =>
            N := 4; C := B0 - 16#F0#; Hi := 16#BF#;
         when 16#F4# =>
            N := 4; C := 4; Hi := 16#8F#;
         when others =>
            return;  --  a continuation byte, C0, C1 or F5 .. FF
      end case;
      if I > S'Last - (N - 1) then
         N := 0;  --  cut off by the end of S
         return;
      end if;
      for K in 1 .. N - 1 loop
         declare
            B : constant Natural := Character'Pos (S (I + K));
         begin
            if (if K = 1 then B not in Lo .. Hi else B not in 16#80# .. 16#BF#) then
               N := 0;
               return;
            end if;
            C := C * 64 + (B - 16#80#);
         end;
      end loop;
   end Decode;

   --  C in UTF-8, written at Out_S (Last + 1 ..), with Last moved to
   --  its end.
   procedure Encode (C : Natural; Out_S : in out String; Last : in out Natural) is
      procedure Put (B : Natural) is
      begin
         Last := Last + 1;
         Out_S (Last) := Character'Val (B);
      end Put;
   begin
      if C < 16#80# then
         Put (C);
      elsif C < 16#800# then
         Put (16#C0# + C / 64);
         Put (16#80# + C mod 64);
      elsif C < 16#1_0000# then
         Put (16#E0# + C / 4096);
         Put (16#80# + C / 64 mod 64);
         Put (16#80# + C mod 64);
      else
         Put (16#F0# + C / 262144);
         Put (16#80# + C / 4096 mod 64);
         Put (16#80# + C / 64 mod 64);
         Put (16#80# + C mod 64);
      end if;
   end Encode;

   function Map (S : String; D : Direction) return String is
      --  A code point maps to one of at most 4 bytes, and takes at
      --  least 1, so 4 bytes for each of S's is always enough.
      Result : String (1 .. 4 * S'Length);
      Last : Natural := 0;
      I : Positive := S'First;
      N, C : Natural;
   begin
      while I <= S'Last loop
         Decode (S, I, N, C);
         if N = 0 then
            --  Invalid: this byte passes through.  Stepping one byte
            --  at a time gives the same output as skipping the whole
            --  maximal subpart, since its other bytes are continuation
            --  bytes, which never start a sequence.
            Last := Last + 1;
            Result (Last) := S (I);
            I := I + 1;
         else
            Encode (Mapped (C, D), Result, Last);
            I := I + N;
         end if;
      end loop;
      return Result (1 .. Last);
   end Map;

   function Lower (S : String) return String is (Map (S, To_Lower));
   function Upper (S : String) return String is (Map (S, To_Upper));

   function Version return String is (T.Unicode_Version);

end BESM2_Fmt.Utf8_Case;
