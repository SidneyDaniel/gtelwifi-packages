#!/usr/bin/env python3
"""Accept only successful build jobs from this repository's manual main runs."""
import json
import os
import re
import subprocess

repo = os.environ['GITHUB_REPOSITORY']
run_id = os.environ['SOURCE_RUN_ID']
assert repo == 'SidneyDaniel/gtelwifi-packages' and run_id.isdigit()
def api(path):
    return json.loads(subprocess.check_output(['gh', 'api', path], text=True))
run = api(f'repos/{repo}/actions/runs/{run_id}')
assert run['head_repository']['full_name'] == repo
assert run['head_branch'] == 'main' and run['event'] == 'workflow_dispatch'
assert run['path'] in ['.github/workflows/publish.yml', '.github/workflows/build.yml']
sha = run['head_sha']
assert re.fullmatch(r'[0-9a-f]{40}', sha)
subprocess.run(['git', 'merge-base', '--is-ancestor', sha, 'HEAD'], check=True)
jobs = api(f'repos/{repo}/actions/runs/{run_id}/jobs?filter=latest&per_page=100')['jobs']
assert any(j['name'] in ['build', 'build / build'] and j['conclusion'] == 'success' for j in jobs)
with open(os.environ['GITHUB_OUTPUT'], 'a') as f:
    f.write(f'sha={sha}\n')
print('Verified trusted main build:', run_id, sha)
