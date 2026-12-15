"""Check that the offline suite distinguishes defects from formatting changes."""
import json
from pathlib import Path
import shutil
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
K = 'plugins/progress-bar-skills/skills/progress/SKILL.md'
A = '.claude-plugin/marketplace.json'
C = 'plugins/progress-bar-skills/.codex-plugin/plugin.json'


def replace(old, new):
    def mutate(path):
        text = path.read_text()
        assert old in text
        path.write_text(text.replace(old, new, 1))
    return mutate


CASES = [
    (K, replace('L = 4', 'L = 40')),
    (K, replace('finished weight over total weight','total weight over finished weight')),
    (K, replace('Write only with explicit approval', 'Write automatically')),
    (K, replace('rebuild Plan and Docs in memory', 'erase the previous snapshot')),
    (K, replace('done 3/4 |', 'done 8/4 |')),
    (K, replace('Plan | 2026-12-01 | done 3/4 | TODO','')),
    ('tests/sample/TODO.md', replace('[ ] Token expiry', '[x] Token expiry')),
    ('tests/trial-2026-12-01.md', lambda p: p.write_text('| # | Agent | Mode |')),
    (A, replace('"plugins": [','"plugins": [ [')),
    (C, replace('"Interactive"', '"nonsense"')),
    ('plugins/progress-bar-skills/extra.md', lambda p: p.symlink_to('README.md')),
    ('.cursor-plugin/marketplace.json', lambda p: p.unlink()),
    ('plugins/progress-bar-skills/README.md', replace('/progress --vision', '/progress --bogus')),
    ('plugins/progress-bar-skills/plugin.json', lambda p: p.write_text(json.dumps(dict(json.loads(p.read_text()),version='99.0.1')))),
    ('plugins/progress-bar-skills/extra.md', lambda p: p.write_text('extra')),
]


def check(path, mutate, should_pass=False):
    with tempfile.TemporaryDirectory() as tmp:
        dest = Path(tmp)/'copy'
        shutil.copytree(ROOT, dest, symlinks=True, ignore=shutil.ignore_patterns('.git','__pycache__'))
        mutate(dest/path)
        run = subprocess.run(['bash','tests/run.sh','--strict'], cwd=dest, capture_output=True, text=True)
        if (run.returncode == 0) != should_pass or (not should_pass and 'FAILED (' not in run.stderr):
            raise RuntimeError(f'Unexpected result for {path}\n{run.stdout}\n{run.stderr}')


if __name__ == '__main__':
    for name, change in CASES:
        check(name,change)
    check(A,lambda p: p.write_text(json.dumps(json.loads(p.read_text()), separators=(',',':'))),True)
    print(f'{len(CASES)} invalid variations rejected, equivalent JSON accepted')
