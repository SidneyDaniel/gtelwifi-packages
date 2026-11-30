#!/usr/bin/env python3
"""Replace only the signature stream; preserve control and payload byte for byte."""
import subprocess
import sys
import tempfile
from pathlib import Path
from apkv2 import read

incoming, public, private = map(Path, sys.argv[1:])
for apk in sorted(incoming.glob('*.apk')):
    _, control, data = read(apk)
    with tempfile.TemporaryDirectory() as td:
        index = Path(td) / 'control.tar.gz'
        index.write_bytes(control)
        subprocess.run(['abuild-sign', '-k', str(private), '-p', str(public), str(index)], check=True)
        signed = index.read_bytes() + data
        test = Path(td) / apk.name
        test.write_bytes(signed)
        _, new_control, new_data = read(test)
        if (new_control, new_data) != (control, data):
            raise ValueError('resigning changed package content')
        subprocess.run(['apk', '--keys-dir', str(public.parent), 'verify', str(test)], check=True)
        apk.write_bytes(signed)
