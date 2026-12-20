import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

import yaml
from updates import choose, check_source, qt_ready, REPOS, ROOT
from check_candidate import check
from test_repository import package


class UpdatesTest(unittest.TestCase):
    def test_versions(self):
        versions = ['3.0.2', '2.4.1', '2.5.0', '2.10.0', '2.20.0-beta', '2.6.0+foo', '../3']
        self.assertEqual(choose('2.3.0', versions), ('2.10.0', '3.0.2'))
        self.assertEqual(choose('0.3.2', ['0.4.0', '0.3.1']), ('0.3.2', '0.4.0'))
        self.assertEqual(choose('6.3.1', ['6.3.2']), ('6.3.2', '6.3.2'))
        with self.assertRaises(ValueError):
            choose('2.0.0', ['2.1.0-rc1'])

    def test_qt_private_abi(self):
        text = 'qt6-qtbase=6.11.1-r3 qt6-qtdeclarative=6.11.1-r1'
        versions = {p+s: v for p,v in (x.split('=') for x in text.split()) for s in ('','-private-dev')}
        self.assertTrue(qt_ready(text, versions))
        versions['qt6-qtbase-private-dev'] = '6.12.1-r0'
        self.assertFalse(qt_ready(text, versions))
        self.assertFalse(qt_ready(text, {}))

    def test_cliamp_contract(self):
        with TemporaryDirectory() as d:
            root = Path(d)
            (root/'ipc').mkdir()
            (root/'ipc/v2.go').write_text('const protocolVersion2 = 3')
            with self.assertRaises(ValueError):
                check_source(root, 'cliamp')

    def test_boundary(self):
        data = yaml.load((ROOT/'.github/workflows/updates.yml').read_text(), Loader=yaml.BaseLoader)
        self.assertEqual(set(data['on']['workflow_dispatch']['inputs']['package']['options']),
                         {'all', 'gtelwifi-session', *REPOS})
        self.assertEqual(set(data['permissions'].values()), {'read'})
        self.assertNotIn('updates.yml', (ROOT/'ci/validate-run.py').read_text())
        self.assertNotIn('linux-samsung-gtelwifi', REPOS)
        with TemporaryDirectory() as d:
            apk = Path(d)/'bad.apk'
            apk.write_bytes(package())
            with self.assertRaises(ValueError):
                check(apk, dict(package='cliamp',version='2.5.0'))
