"""Simulate a prepared tablet. Never touch the current user's profile."""
import contextlib
import io
from pathlib import Path
import runpy
import subprocess
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'recipes/gtelwifi-session'
module = runpy.run_path(str(SRC / 'gtelwifi-session'))
update, groups = module['update'], module['GROUPS']


class SessionTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name).resolve()
        for group in groups.values():
            for name in group:
                f = self.home / name
                f.parent.mkdir(parents=True, exist_ok=True)
                f.write_bytes(b'old')
                f.chmod(0o755 if '/bin/' in name else 0o644)

    def call(self, action, group='media', token=None):
        with contextlib.redirect_stdout(io.StringIO()):
            return update(self.home, SRC, group, action, token)

    def test_review_apply_and_restore(self):
        for group, names in groups.items():
            token = self.call('plan', group)
            self.assertTrue(token)
            self.assertTrue(all((self.home / n).read_bytes() == b'old' for n in names))
            self.call('apply', group, token)
            self.assertIsNone(self.call('plan', group))
            for n in names:
                dst = self.home / n
                self.assertEqual(dst.read_bytes(), (SRC / dst.name).read_bytes())
                self.assertEqual(dst.stat().st_mode & 0o777, 0o755 if '/bin/' in n else 0o644)
            self.call('rollback', group)
            self.assertTrue(all((self.home / n).read_bytes() == b'old' for n in names))

    def test_changed_files(self):
        token = self.call('plan')
        dst = self.home / groups['media'][1]
        dst.write_bytes(b'local edit')
        with self.assertRaises(ValueError):
            self.call('apply', token=token)
        self.call('apply', token=self.call('plan'))
        dst.write_bytes(b'new edit')
        with self.assertRaises(ValueError):
            self.call('rollback')
        self.assertEqual(dst.read_bytes(), b'new edit')

    def test_fail_closed(self):
        dst = self.home / groups['power'][-1]
        dst.unlink()
        with self.assertRaises(ValueError):
            self.call('plan', 'power')
        dst.symlink_to(self.home / groups['media'][0])
        with self.assertRaises(ValueError):
            self.call('plan', 'power')

    def test_partial_failure(self):
        original = module['replace']
        def fail_second(dst, data, mode):
            if dst.name == 'gtelwifi-soloist':
                raise OSError('simulated error')
            original(dst, data, mode)
        with patch.dict(update.__globals__, replace=fail_second):
            with self.assertRaises(OSError):
                self.call('apply', token=self.call('plan'))
        for name in groups['media']:
            self.assertEqual((self.home / name).read_bytes(), b'old')

    def test_sources(self):
        self.assertEqual((ROOT / 'apps/media-centre/gtelwifi-media').read_bytes(),
                         (SRC / 'gtelwifi-media').read_bytes())
        for f in SRC.iterdir():
            if f.read_bytes().startswith(b'#!/bin/sh'):
                subprocess.run(['sh', '-n', str(f)], check=True)
            elif 'python3' in f.read_text().splitlines()[0]:
                compile(f.read_bytes(), str(f), 'exec')
