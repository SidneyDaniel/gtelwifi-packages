#!/usr/bin/env python3
"""Verify the APK v2 repository signature without opening a privileged client DB."""
import io
import subprocess
import sys
import tarfile
import tempfile
from pathlib import Path
from apkv2 import members, read

index, public = map(Path, sys.argv[1:])
streams = members(index.read_bytes())
assert len(streams) == 2, 'expected signature and index streams'
with tarfile.open(fileobj=io.BytesIO(streams[0][1]), mode='r:') as t:
    expected = '.SIGN.RSA.' + public.name
    assert t.getnames() == [expected], 'unexpected signature identity'
    signature = t.extractfile(expected).read()
with tempfile.TemporaryDirectory() as td:
    sig, body = Path(td)/'signature', Path(td)/'index.gz'
    sig.write_bytes(signature)
    body.write_bytes(streams[1][0])
    subprocess.run(['openssl', 'dgst', '-sha1', '-verify', str(public), '-signature', str(sig), str(body)], check=True)
with tarfile.open(fileobj=io.BytesIO(streams[1][1]), mode='r:') as t:
    content = t.extractfile('APKINDEX').read().decode()
entries = []
for block in content.strip().split('\n\n'):
    fields = dict(line.split(':', 1) for line in block.splitlines() if ':' in line)
    if 'P' in fields:
        entries.append((fields['P'], fields['V'], fields['A']))
expected = []
for apk in index.parent.glob('*.apk'):
    meta, _, _ = read(apk)
    expected.append((meta['pkgname'], meta['pkgver'], meta['arch']))
assert expected and sorted(entries) == sorted(expected), 'index does not match published packages'
print('Verified index signature and', len(entries), 'ARMv7 package entries')
