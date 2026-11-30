#!/usr/bin/env python3
"""Offline validation. Never sources APKBUILDs or accesses signing material."""
import hashlib
import json
import re
import subprocess
import tarfile
from pathlib import Path
import yaml

ROOT = Path(__file__).resolve().parent.parent
expected = json.loads((ROOT / 'ci/recipes.sha256.json').read_text())
actual = {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
          for p in (ROOT / 'recipes').rglob('*') if p.is_file()}
assert actual == expected, 'recipe inventory/hash mismatch: update reviewed manifest'
count = 0
for recipe in sorted((ROOT / 'recipes').iterdir()):
    assert recipe.is_dir() and not recipe.is_symlink()
    apkbuild = recipe / 'APKBUILD'
    subprocess.run(['sh', '-n', str(apkbuild)], check=True)
    text = apkbuild.read_text()
    assert 'arch="armv7"' in text
    assert 'SKIP' not in text
    for digest, name in re.findall(r'(?m)^([a-f0-9]{128})  (\S+)', text):
        assert Path(name).name == name
        f = recipe / name
        if not f.exists():
            # Only the large kernel archive is downloaded. pmbootstrap verifies it.
            assert recipe.name == 'linux-samsung-gtelwifi' and name.endswith('.tar.gz')
            continue
        assert not f.is_symlink()
        assert hashlib.sha512(f.read_bytes()).hexdigest() == digest, str(f)
        count += 1
        if name.endswith('.tar.gz'):
            with tarfile.open(f) as t:
                for m in t:
                    p = Path(m.name)
                    assert not p.is_absolute() and '..' not in p.parts, m.name
                    assert not m.isdev() and not m.isfifo(), m.name
                    # Sources only: reject binary object/package artifacts.
                    assert p.suffix not in {'.apk', '.o', '.so', '.a', '.exe'}, m.name
for p in sorted((ROOT / '.github/workflows').glob('*.yml')):
    # BaseLoader keeps GitHub's YAML 1.2 key `on` as text.
    workflow = yaml.load(p.read_text(), Loader=yaml.BaseLoader)
    assert 'on' in workflow and workflow.get('jobs'), str(p)
    for job in workflow['jobs'].values():
        for step in job.get('steps', []):
            if 'uses' in step:
                assert re.fullmatch(r'[^@]+@[a-f0-9]{40}', step['uses']), step['uses']
            if 'run' in step:
                subprocess.run(['bash', '-n'], input=step['run'], text=True, check=True)
for p in (ROOT / 'ci').glob('*.sh'):
    subprocess.run(['bash', '-n', str(p)], check=True)
    assert 'set -e' in p.read_text()
print(f'OK: {len(actual)} recipe files; {count} SHA512 entries; workflows and shell syntax')
