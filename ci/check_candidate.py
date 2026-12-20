"""Check the unsigned-for-production candidate without running its binaries."""
from pathlib import Path
import io
import json
import tarfile

from apkv2 import members, read

PROGRAM = {'cliamp': 'cliamp', 'quickshell': 'quickshell',
           'sxmo-dwm-gtelwifi-gaps': 'dwm-gtelwifi-gaps'}


def check(apk, info):
    meta, _, _ = read(apk)
    if meta['pkgname'] != info['package'] or meta['pkgver'] != info['version'] + '-r0':
        raise ValueError('unexpected candidate identity')
    path = 'usr/bin/' + PROGRAM[info['package']]
    with tarfile.open(fileobj=io.BytesIO(members(apk.read_bytes())[-1][1])) as t:
        entry = t.getmember(path)
        if not entry.isfile() or not (entry.mode & 0o111):
            raise ValueError('missing executable')
        header = t.extractfile(entry).read(20)
        if header[:6] != b'\x7fELF\x01\x01' or header[18:20] != b'\x28\x00':
            raise ValueError('not a little-endian ARM32 ELF')
    print('ARMv7 candidate checked:', apk.name)


if __name__ == '__main__':
    apk, = Path('out').glob('*.apk')
    check(apk, json.loads(Path('candidate.json').read_text()))
