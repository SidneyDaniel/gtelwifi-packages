#!/usr/bin/env python3
"""Regression checks for the publication boundary, requiring no keys or Docker."""
import gzip
import io
import subprocess
import sys
import tarfile
import tempfile
import unittest
from pathlib import Path
from apkv2 import read

CI = Path(__file__).resolve().parent


def package(name='cliamp', version='2.3.0-r1', arch='armv7', payload=b'music'):
    def stream(path, data):
        buf = io.BytesIO()
        with tarfile.open(fileobj=buf, mode='w') as t:
            m = tarfile.TarInfo(path)
            m.size = len(data)
            t.addfile(m, io.BytesIO(data))
        return gzip.compress(buf.getvalue(), mtime=0)
    return stream('.PKGINFO', f'pkgname = {name}\npkgver = {version}\narch = {arch}\n'.encode()) + stream('usr/bin/example', payload)


class RepositoryTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.incoming = self.root / 'incoming'
        self.repo = self.root / 'repo'
        self.incoming.mkdir()
        self.repo.mkdir()

    def run_script(self, script, *args):
        return subprocess.run([sys.executable, str(CI / script), *map(str, args)], capture_output=True)

    def test_preserve_existing_and_idempotent_merge(self):
        old = self.repo / 'cliamp-2.2.0-r0.apk'
        old.write_bytes(package(version='2.2.0-r0'))
        new = self.incoming / 'cliamp-2.3.0-r1.apk'
        new.write_bytes(package())
        for _ in range(2):
            self.assertEqual(self.run_script('merge.py', self.incoming, self.repo).returncode, 0)
        self.assertEqual(old.read_bytes(), package(version='2.2.0-r0'))
        self.assertEqual((self.repo / new.name).read_bytes(), new.read_bytes())

    def test_collision_aborts_without_partial_write(self):
        (self.repo / 'cliamp-2.3.0-r1.apk').write_bytes(package(payload=b'old'))
        (self.incoming / 'cliamp-2.3.0-r1.apk').write_bytes(package())
        (self.incoming / 'aaa-1-r0.apk').write_bytes(package(name='aaa', version='1-r0'))
        self.assertNotEqual(self.run_script('merge.py', self.incoming, self.repo).returncode, 0)
        self.assertFalse((self.repo / 'aaa-1-r0.apk').exists())
        self.assertEqual((self.repo / 'cliamp-2.3.0-r1.apk').read_bytes(), package(payload=b'old'))

    def test_wrong_arch_and_filename_rejected(self):
        f = self.incoming / 'cliamp-2.3.0-r1.apk'
        f.write_bytes(package(arch='aarch64'))
        self.assertNotEqual(self.run_script('merge.py', self.incoming, self.repo).returncode, 0)
        f.write_bytes(package(version='2.4.0-r0'))
        self.assertNotEqual(self.run_script('merge.py', self.incoming, self.repo).returncode, 0)

    def test_collector_excludes_firmware_and_dependencies(self):
        n = 'device-samsung-gtelwifi'
        for name in [n, n + '-nonfree-firmware', 'firmware-samsung-gtelwifi-wifi']:
            (self.incoming / f'{name}-2.3.0-r1.apk').write_bytes(package(name=name))
        self.assertEqual(self.run_script('collect.py', self.incoming, n, self.repo).returncode, 0)
        self.assertEqual([f.name for f in self.repo.iterdir()], [f'{n}-2.3.0-r1.apk'])

    def test_reject_truncation_and_extra_stream(self):
        f = self.incoming / 'test.apk'
        for blob in [b'ADB.invalid-v3', package()[:-4], package() + gzip.compress(b'garbage')]:
            f.write_bytes(blob)
            with self.assertRaises((ValueError, tarfile.TarError)):
                read(f)


if __name__ == '__main__':
    unittest.main()
