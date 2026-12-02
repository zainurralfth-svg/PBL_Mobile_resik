#!/usr/bin/env python3
"""Tahap 2: rapikan sisa warna (B3 + warna teks/krem yang tertinggal).
Jalankan SETELAH apply_theme.py, dari root project:
   python apply_theme_b3.py          (dry-run)
   python apply_theme_b3.py --write  (ubah file)"""
import re, sys, pathlib

WRITE = "--write" in sys.argv
PKG = "resik"
IMPORT = f"import 'package:{PKG}/theme/app_colors.dart';"

# berlaku di SELURUH app
GLOBAL = {
    "textPrimary": ["1A1A1A", "111827", "2B2B2B", "333333"],
    "textSecondary": ["6B6B6B", "616161"],
    "primaryDark": ["1F4F14", "1F4F14"],
    "pageBg": ["F1F8F4"],
}
# berlaku HANYA di lib/features/b3 (di sana krem/zaitun = warna tema lama)
B3_ONLY = {
    "pageBg": ["FFF8E1", "FFFFF0", "FFFCF0"],
    "cardBg": ["E3EDCF", "EDE5B8", "EAE4BE", "E8E2B5", "FAF4DC", "E8F1E0", "E9E3C8"],
    "warningBg": ["E2DDB9", "F6E7B8"],
    "warningText": ["7A6420", "9A9777"],
    "tealLight": ["DCE8F5", "D3E3FD"],
    "b3": ["E65100"],
    "b3Bg": ["FFF3E0"],
}
def inv(d): return {h: n for n, hs in d.items() for h in hs}
G, B = inv(GLOBAL), inv(B3_ONLY)

pat = re.compile(r"(?:const\s+)?Color\(0x[Ff][Ff]([0-9A-Fa-f]{6})\)")
tot = files = 0
for p in pathlib.Path("lib").rglob("*.dart"):
    if p.name == "app_colors.dart": continue
    in_b3 = "b3" in p.parts
    s = p.read_text(encoding="utf-8"); n = 0
    def sub(m):
        global n
        h = m.group(1).upper()
        name = (B.get(h) if in_b3 else None) or G.get(h)
        if not name: return m.group(0)
        n += 1
        return f"AppColors.{name}"
    new = pat.sub(sub, s)
    # Color.fromARGB(255, 12, 12, 12) di B3 -> textPrimary
    new2 = re.sub(r"(?:const\s+)?Color\.fromARGB\(\s*255,\s*12,\s*12,\s*12\s*\)", "AppColors.textPrimary", new)
    if new2 != new: n += 1
    new = new2
    if n:
        tot += n; files += 1
        if IMPORT not in new:
            imps = list(re.finditer(r"^import .*;\r?$", new, re.M))
            pos = imps[-1].end() if imps else 0
            nl = "\r\n" if "\r\n" in new else "\n"
            new = new[:pos] + nl + IMPORT + new[pos:]
        if WRITE: p.write_text(new, encoding="utf-8", newline="")
print(f"{'DITULIS' if WRITE else 'DRY-RUN'}: {tot} warna diganti di {files} file")
