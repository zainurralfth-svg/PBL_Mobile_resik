#!/usr/bin/env python3
"""Tahap 3: aktifkan gradasi hijau di semua header/tombol.
Jalankan dari root project SETELAH tahap 1 dan 2:
   python apply_theme_gradient.py          (dry-run)
   python apply_theme_gradient.py --write  (ubah file)"""
import re, sys, pathlib
WRITE = "--write" in sys.argv

P, PL = r"AppColors\.primary", r"AppColors\.primaryLight"
RULES = [
    # [primary, primary, primaryLight] -> 3 warna, panjang tetap
    (re.compile(rf"colors:\s*\[\s*{P}\s*,\s*{P}\s*,\s*{PL}\s*\]"),
     "colors: [AppColors.gradientStart, AppColors.primary, AppColors.gradientEnd]"),
    (re.compile(rf"colors:\s*\[\s*{P}\s*,\s*{P}\s*\]"),
     "colors: [AppColors.gradientStart, AppColors.gradientEnd]"),
    (re.compile(rf"colors:\s*\[\s*{P}\s*,\s*{PL}\s*\]"),
     "colors: [AppColors.gradientStart, AppColors.gradientEnd]"),
    (re.compile(rf"colors:\s*\[\s*{P}\s*,\s*Color\(0xFF16A34A\)\s*\]"),
     "colors: [AppColors.gradientStart, AppColors.gradientEnd]"),
]
tot = files = 0
for p in pathlib.Path("lib").rglob("*.dart"):
    if p.name == "app_colors.dart": continue
    s = p.read_text(encoding="utf-8"); new = s; n = 0
    for rx, rep in RULES:
        new, k = rx.subn(rep, new); n += k
    if n:
        tot += n; files += 1
        if WRITE: p.write_text(new, encoding="utf-8", newline="")
print(f"{'DITULIS' if WRITE else 'DRY-RUN'}: {tot} gradasi diubah di {files} file")
