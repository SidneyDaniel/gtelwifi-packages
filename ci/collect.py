#!/usr/bin/env python3
import shutil
import sys
from pathlib import Path
from apkv2 import read

root, name, output = Path(sys.argv[1]), sys.argv[2], Path(sys.argv[3])
allowed = {name}
found = set()
for f in sorted(root.rglob('*.apk')):
    # Inspect only requested filenames, not host tools or incidental dependency builds.
    if not any(f.name.startswith(n + '-') for n in allowed):
        continue
    meta, _, _ = read(f)
    if meta['pkgname'] not in allowed:
        continue
    expected = f"{meta['pkgname']}-{meta['pkgver']}.apk"
    if f.name != expected or expected in found:
        raise ValueError('unexpected/duplicate package filename')
    shutil.copyfile(f, output / expected)
    found.add(expected)
if not any(f.startswith(name + '-') for f in found):
    raise SystemExit('requested package was not produced')
