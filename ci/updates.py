#!/usr/bin/env python3
"""Stage candidates only in a throwaway checkout. Never invoke a release workflow."""
import argparse
import gzip
import hashlib
import io
import json
import os
from pathlib import Path
import re
import subprocess
import tarfile
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parents[1]
DWM = 'sxmo-dwm-gtelwifi-gaps'
REPOS = {'cliamp': 'https://github.com/bjarneo/cliamp.git',
         'quickshell': 'https://github.com/quickshell-mirror/quickshell.git',
         DWM: 'https://git.sr.ht/~mil/sxmo-dwm'}
VERSION = r'(?:0|[1-9][0-9]{0,5})'
STABLE = re.compile(rf'{VERSION}\.{VERSION}\.{VERSION}')


def key(version):
    if not STABLE.fullmatch(version):
        raise ValueError('invalid stable version')
    return tuple(map(int, version.split('.')))


def choose(current, versions):
    base = key(current)
    stable = [v for v in versions if STABLE.fullmatch(v)]
    if not stable:
        raise ValueError('no stable versions found')
    # Before 1.0, treat minor API changes as a manual migration.
    width = 1 if base[0] else 2
    eligible = [v for v in stable if key(v)[:width] == base[:width]]
    return max([current, *eligible], key=key), max(stable, key=key)


def fetch(url, limit):
    with urllib.request.urlopen(url, timeout=30) as stream:
        data = stream.read(limit + 1)
    if len(data) > limit:
        raise ValueError('download exceeds limit')
    return data


def git(*args, cwd=ROOT):
    return subprocess.check_output(['git', '-c', 'core.hooksPath=/dev/null', *args],
                                   cwd=cwd, timeout=120, text=True).strip()


def releases(name):
    if name == 'cliamp':
        items = json.loads(subprocess.check_output(['gh', 'api', 'repos/bjarneo/cliamp/releases?per_page=100'], timeout=45))
        return [r['tag_name'][1:] for r in items if not r['draft'] and not r['prerelease']
                and r['tag_name'].startswith('v')]
    prefix = 'refs/tags/' + ('' if name == DWM else 'v')
    return [ref[len(prefix):] for line in git('ls-remote', '--tags', '--refs', REPOS[name]).splitlines()
            for ref in [line.split()[1]] if ref.startswith(prefix)]


def qt_versions():
    data = fetch('https://dl-cdn.alpinelinux.org/alpine/edge/community/armv7/APKINDEX.tar.gz', 16000000)
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz', ignore_zeros=True) as archive:
        index = archive.extractfile('APKINDEX').read(64000000).decode()
    return dict(re.findall(r'^P:(qt6-(?:qtbase|qtdeclarative)(?:-private-dev)?)\nV:([0-9.]+-r[0-9]+)$', index, re.M))


def qt_ready(text, versions):
    pins = dict(re.findall(r'(qt6-(?:qtbase|qtdeclarative))=([0-9.]+-r[0-9]+)', text))
    return len(pins) == 2 and all(versions.get(p) == versions.get(p+'-private-dev') == v
                                  for p, v in pins.items())


def report(message):
    print(message, flush=True)
    if 'GITHUB_STEP_SUMMARY' in os.environ:
        with open(os.environ['GITHUB_STEP_SUMMARY'], 'a') as f:
            print(message, file=f)


def check_source(source, name):
    if name == 'cliamp':
        for filename, marker in [('ipc/v2.go', 'const protocolVersion2 = 2'),
                                 ('ipc/operations.go', '"provider.load"'),
                                 ('ipc/server.go', '"job.get"'), ('ipc_client.go', '"operation.submit"')]:
            if marker not in (source / filename).read_text():
                raise ValueError('Cliamp IPC v2 contract needs manual review')
        if not (source / 'go.sum').is_file():
            raise ValueError('missing go.sum')


def stage(name, old, new, tag, commit):
    directory = ROOT / 'recipes' / name
    base = 'sxmo-dwm-' if name == DWM else name + '-'
    prefix = base + new
    archive = directory / (base + tag + '.tar.gz')
    oldarchive = directory / (base + ('' if name == DWM else 'v') + old + '.tar.gz')
    with tempfile.TemporaryDirectory() as temp:
        repo = Path(temp) / 'repo'
        git('init', '-q', str(repo))
        git('fetch', '-q', '--no-tags', '--depth=1', REPOS[name], 'refs/tags/'+tag, cwd=repo)
        if git('rev-parse', 'FETCH_HEAD^{commit}', cwd=repo) != commit:
            raise ValueError('tag changed during staging')
        raw = Path(temp) / 'source.tar'
        git('archive', '--format=tar', '--prefix='+prefix+'/', '-o', str(raw), commit, cwd=repo)
        if raw.stat().st_size > 128 * 1024 * 1024:
            raise ValueError('archive too large')
        with tarfile.open(raw) as t:
            for m in t:
                if (name == "cliamp" and m.issym() and m.name == prefix + "/AGENTS.md"
                        and m.linkname == "CLAUDE.md" and t.getmember(prefix + "/CLAUDE.md").isfile()):
                    continue
                if not (m.isfile() or m.isdir()) or '..' in Path(m.name).parts or Path(m.name).parts[0] != prefix:
                    raise ValueError('unsafe archive member')
            t.extractall(temp, filter='data')
        source = Path(temp) / prefix
        check_source(source, name)
        text = (directory / 'APKBUILD').read_text()
        if name == 'cliamp' and key(new) >= (2, 5, 0) and key(old) < (2, 5, 0):
            (directory / 'tablet-balanced-visualizer.patch').write_bytes((ROOT / 'ci/cliamp-v2.5.patch').read_bytes())
        for patch in re.findall(r'^\w{128}  ([\w.-]+\.patch)$', text, re.M):
            subprocess.run(['patch', '--batch', '--forward', '--fuzz=0', '-p1', '-i', str(directory / patch)],
                           cwd=source, check=True, timeout=30)
        archive.write_bytes(gzip.compress(raw.read_bytes(), mtime=0))
    oldarchive.unlink()
    text = text.replace('pkgver='+old+'\n', 'pkgver='+new+'\n').replace(oldarchive.name, archive.name)
    text = re.sub(r'^pkgrel=\d+$', 'pkgrel=0', text, flags=re.M)
    if name == 'quickshell':
        text = text.replace('-DGIT_REVISION=v'+old, '-DGIT_REVISION=v'+new)
    def checksum(match):
        path = directory / match[1]
        return hashlib.sha512(path.read_bytes()).hexdigest() + '  ' + path.name
    text = re.sub(r'^[0-9a-f]{128}  ([\w.-]+)$', checksum, text, flags=re.M)
    (directory / 'APKBUILD').write_text(text)
    inventory = ROOT / 'ci/recipes.sha256.json'
    hashes = json.loads(inventory.read_text())
    del hashes[str(oldarchive.relative_to(ROOT))]
    for f in directory.iterdir():
        hashes[str(f.relative_to(ROOT))] = hashlib.sha256(f.read_bytes()).hexdigest()
    inventory.write_text(json.dumps(hashes, indent=2, sort_keys=True)+'\n')
    return hashes[str(archive.relative_to(ROOT))]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('name', choices=REPOS)
    parser.add_argument('--stage', action='store_true')
    args = parser.parse_args()
    name = args.name
    text = (ROOT / 'recipes' / name / 'APKBUILD').read_text()
    old = re.search(r'^pkgver=(.+)$', text, re.M)[1]
    new, latest = choose(old, releases(name))
    report(f'**{name}** · receita {old} · candidata {new} · última estável {latest}')
    if key(latest) > key(new):
        report(f'Versão {latest} requer revisão da compatibilidade antes da migração.')
    if name == 'quickshell':
        versions = qt_versions()
        if not versions:
            raise ValueError('no Qt packages in ARMv7 index')
        if not qt_ready(text, versions):
            report('Qt ARMv7 divergente das versões fixadas. Revisar ABI antes do build. ' + str(versions))
            return
    if new == old:
        return
    tag = ('' if name == DWM else 'v') + new
    refs = dict(line.split()[::-1] for line in git('ls-remote', '--tags', REPOS[name],
                'refs/tags/'+tag, 'refs/tags/'+tag+'^{}').splitlines())
    commit = refs.get('refs/tags/'+tag+'^{}') or refs['refs/tags/'+tag]
    if not re.fullmatch('[0-9a-f]{40}', commit):
        raise ValueError('invalid commit')
    report(f'Fonte {tag} em `{commit}`')
    if not args.stage:
        return
    if os.getenv('GITHUB_ACTIONS') != 'true' or os.getenv('GITHUB_REF') != 'refs/heads/main':
        raise ValueError('staging requires a disposable main runner')
    stamp = hashlib.sha256((commit + text + (ROOT / 'ci/versions.env').read_text()
                            + Path(__file__).read_text() + (ROOT / 'ci/cliamp-v2.5.patch').read_text()).encode()).hexdigest()[:20]
    artifact = f'candidate-{name}-{new}-{stamp}'
    if os.environ.get('GITHUB_EVENT_NAME') == 'schedule':
        path = f"repos/{os.environ['GITHUB_REPOSITORY']}/actions/artifacts?name={artifact}&per_page=100"
        found = json.loads(subprocess.check_output(['gh', 'api', path], timeout=30))
        if any(not item['expired'] and item['name'] == artifact for item in found['artifacts']):
            report('Artefato já disponível. Build repetido dispensado.')
            return
    sha = stage(name, old, new, tag, commit)
    report(f'SHA-256 do arquivo de fonte `{sha}`')
    Path('candidate.json').write_text(json.dumps(dict(package=name, version=new, tag=tag,
        repo=REPOS[name], commit=commit, sha256=sha), indent=2)+'\n')
    with open(os.environ['GITHUB_OUTPUT'], 'a') as out:
        print('artifact='+artifact, file=out)


if __name__ == '__main__':
    main()
