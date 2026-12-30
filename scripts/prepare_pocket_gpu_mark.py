# SPDX-License-Identifier: GPL-2.0-only
"""Retain the original fast-forward artwork while sharing repeated lookup words."""

import re


def compact_mark(source):
    if source.count('   type ff_mark_img_t') != 1:
        raise ValueError('Expected original mark table')
    a = source.index('   type ff_mark_img_t')
    b = source.index('   signal ff_mark :', a)
    c = source.index('         ff_mark <= "00";')
    d = source.index('      end if;\n   end process;', c)
    raw = re.findall(r'"([01]{106})"', source[a:b])
    if len(raw) != 60:
        raise ValueError('Expected three 53x20 two-bit bitmaps')
    pixels = [[int(v, 2) for v in re.findall('..', line)[::-1]] for line in raw]
    # Each 2x2 block is transparent if empty. Otherwise it contains only
    # white foreground and black outline. The aligned foreground pixels
    # are doubled along each axis, with one extra blank row at each end.
    # Store the odd source rows for two adjacent columns. The digit uses
    # six columns per level. The two arrows and the x share six codes each.
    index = [(30, 0)] * 64
    table = [0] * 32
    for kind, origin, levels in (
        ('arrow', 5, [0]),
        ('arrow', 17, [0]),
        ('digit', 33, [0, 1, 2]),
        ('x', 46, [0]),
    ):
        for j in range(6):
            for level in levels:
                k = (
                    24 + j
                    if kind == 'arrow'
                    else 8 * (j // 2) + 6 + j % 2
                    if kind == 'x'
                    else 8 * level + j
                )
                x = origin + 2 * j
                mask = sum(
                    (pixels[20 * level + 2 * y + 1][x - 5 + t] == 2) << (2 * y + t)
                    for y in range(9)
                    for t in range(2)
                )
                if table[k] and table[k] != mask:
                    raise ValueError('Unexpected glyph collision')
                table[k] = mask
                if not level:
                    index[x], index[x + 1] = (k, 0), (k, 1)
    for lev in range(3):
        for y in range(20):
            for x in range(64):
                k, side = index[x]
                if 33 <= x < 45:
                    k |= lev << 3
                quad = ((table[k] << 2) >> (2 * (y // 2))) & 15
                result = 2 if quad & (1 << (2 * (y % 2) + side)) else int(quad != 0)
                want = pixels[20 * lev + y][x - 5] if 5 <= x < 58 else 0
                if want != result:
                    raise ValueError(('unrepresentable mark', lev, y, x, want, result))

    def image(bitwidth, entries):
        return ',\n'.join(
            '      ' + ', '.join('"' + format(v, '0%db' % bitwidth) + '"' for v in entries[i : i + 4])
            for i in range(0, len(entries), 4)
        )

    tables = (
        '''   -- compact-ff-mark: address by the low six physical X bits. Each cell
   -- holds the white strokes for nine row pairs. Empty 2x2 cells are
   -- transparent. A nonwhite corner of an occupied cell is black.
   type column_map_t is array (0 to 63) of std_logic_vector(5 downto 0);
   type stroke_map_t is array (0 to 31) of std_logic_vector(17 downto 0);
   constant MARK_COLUMNS : column_map_t := (
'''
        + image(6, [2 * k + side for k, side in index])
        + ''');
   constant MARK_STROKES : stroke_map_t := (
'''
        + image(18, table)
        + ''');
   function mark_pixel(x,y : natural; level : natural) return std_logic_vector is
      variable col : std_logic_vector(5 downto 0);
      variable id : unsigned(4 downto 0);
      variable strokes : std_logic_vector(21 downto 0);
      variable cell : std_logic_vector(3 downto 0);
      variable n, pick : integer;
   begin
      col := MARK_COLUMNS(x mod 64);
      id := unsigned(col(5 downto 1));
      if (x mod 64 >= 33 and x mod 64 < 45) then
         id(4 downto 3) := to_unsigned(level, 2);
      end if;
      strokes := "00" & MARK_STROKES(to_integer(id)) & "00";
      n := ((y + 27) mod 32) / 2;
      if (x < 64 and y >= 5 and y < 25) then
         cell := strokes(2*n+3 downto 2*n);
         pick := 2*((y+1) mod 2) + to_integer(unsigned'("" & col(0)));
         if cell(pick) = '1' then return "10";
         elsif cell /= "0000" then return "01"; end if;
      end if;
      return "00";
   end function;
'''
    )
    draw = '''         ff_mark <= "00";
         if (ff_active = '1' or ff_wt_s(1) = '1') then
            ff_mark <= mark_pixel(mx, my, ff_mark_lv);
         end if;
'''
    return source[:a] + tables + source[b:c] + draw + source[d:]
