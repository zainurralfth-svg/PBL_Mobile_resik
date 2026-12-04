#!/usr/bin/env python3
"""Migrasi warna hardcode -> AppColors. Jalankan dari root project Flutter:
   python3 apply_theme.py          (dry-run, hanya laporan)
   python3 apply_theme.py --write  (ubah file)
Commit dulu ke git sebelum --write!"""
import re, sys, pathlib

WRITE = "--write" in sys.argv
PKG = "resik"  # nama package di pubspec.yaml
IMPORT = f"import 'package:{PKG}/theme/app_colors.dart';"

MAP = {
    "primary": ["4CAF50", "2E7D32", "22C55E", "2D6A1E", "43A047", "388E3C"],
    "primaryDark": ["1B5E20"],
    "primaryLight": ["81C784", "66BB6A"],
    "pageBg": ["F5F7FA", "F1F8E9", "F9FAFB", "F9FBF9", "FAF7EE", "FFFCF0", "FFFDF5", "FFFBF0"],
    "cardBg": ["E8F5E9", "E8E5CE", "E9E3C8"],
    "inactive": ["C8E6C9"],
    "textSecondary": ["6B7280"],
    "teal": ["2196F3", "1976D2"],
    "tealLight": ["E3F2FD"],
}
HEX2NAME = {h: n for n, hs in MAP.items() for h in hs}
pat = re.compile(r"(?:const\s+)?Color\(0x[Ff][Ff]([0-9A-Fa-f]{6})\)")

total, files = 0, 0
for p in pathlib.Path("lib").rglob("*.dart"):
    if p.name == "app_colors.dart":
        continue
    s = p.read_text(encoding="utf-8")
    n = 0
    def sub(m):
        global n
        name = HEX2NAME.get(m.group(1).upper())
        if not name:
            return m.group(0)
        n += 1
        return f"AppColors.{name}"
    new = pat.sub(sub, s)
    if n:
        total += n; files += 1
        if IMPORT not in new:
            # sisipkan setelah import terakhir
            imps = list(re.finditer(r"^import .*;\r?$", new, re.M))
            pos = imps[-1].end() if imps else 0
            nl = "\r\n" if "\r\n" in new else "\n"
            new = new[:pos] + nl + IMPORT + new[pos:]
        if WRITE:
            p.write_text(new, encoding="utf-8", newline="")
print(f"{'DITULIS' if WRITE else 'DRY-RUN'}: {total} warna diganti di {files} file")
