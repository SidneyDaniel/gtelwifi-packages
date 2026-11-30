#!/usr/bin/env python3
"""Append to the repository, rejecting version reuse before writing anything."""
import shutil
import sys
from pathlib import Path
from apkv2 import read

incoming, destination = map(Path, sys.argv[1:])
files = sorted(incoming.glob('*.apk'))
if not files:
    raise SystemExit('no packages to publish')
for f in files:
    if f.is_symlink():
        raise ValueError('symlinks are forbidden')
    meta, _, _ = read(f)
    if f.name != f"{meta['pkgname']}-{meta['pkgver']}.apk":
        raise ValueError('package identity differs from filename')
    old = destination / f.name
    if old.exists() and old.read_bytes() != f.read_bytes():
        raise ValueError('immutable filename collision: ' + f.name + '; bump pkgrel')
destination.mkdir(parents=True, exist_ok=True)
for f in files:
    if not (destination / f.name).exists():
        shutil.copyfile(f, destination / f.name)
