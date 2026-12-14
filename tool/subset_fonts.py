"""Deixa nas fontes só as letras latinas e símbolos que o app usa (bem menores).

Uso: python3 tool/subset_fonts.py   (precisa de fonttools)
Rodar de novo é seguro: um subconjunto do subconjunto é igual.
"""
import glob, os
from fontTools import subset

ROOT = os.path.join(os.path.dirname(__file__), '..')
UNICODES = 'U+0020-007E,U+00A0-017F,U+2010-2027,U+2030-203A,U+20AC,U+2190-21FF,U+2212,U+2248,U+2713,U+FFFD'

for path in sorted(glob.glob(os.path.join(ROOT, 'assets/fonts/*.ttf'))):
    before = os.path.getsize(path)
    subset.main([path, f'--unicodes={UNICODES}', '--layout-features=kern,liga,calt,tnum,ccmp,locl,mark,mkmk', '--no-hinting', '--output-file=' + path + '.tmp'])
    os.replace(path + '.tmp', path)
    print(os.path.basename(path), before // 1024, '->', os.path.getsize(path) // 1024, 'KB')
