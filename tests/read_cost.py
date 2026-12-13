"""Measure the I/O budget of a prescribed read set, without running a model."""
import statistics
import tempfile
import time
from pathlib import Path

BASE = Path(__file__).parent / 'code-sample'
REPEATS = 31


def measure(files):
    samples = []
    for _ in range(REPEATS):
        start = time.perf_counter_ns()
        count = sum(len(p.read_bytes()) for p in files)
        samples.append(time.perf_counter_ns() - start)
    return len(files), count, round(statistics.median(samples) / 1000, 1)


def report(root, copies):
    readme = root/'README.md'
    plan = root/'TODO.md'
    status = root/'STATUS.md'
    readme.write_bytes((BASE/readme.name).read_bytes())
    plan.write_bytes((BASE/plan.name).read_bytes())
    sources = []
    for i in range(copies):
        p = root/f'export_{i}.py'
        p.write_bytes((BASE/'notes.py').read_bytes())
        sources.append(p)
    full = [readme, plan, *sources]
    cold = measure(full)
    status.write_text("""<!-- progress:start scope=. -->
Plan | 2026-12-13 | done 1/2 | TODO.md
Docs | 2026-12-13 | verified | covered 3/3 | README.md, TODO.md, export_0.py
Export (S · built · 2026-12-13) | export_0.py#export
Import (S · planned · 2026-12-13) | TODO.md
Print (S · not planned · 2026-12-13) | README.md
<!-- progress:end -->
""")
    lookup = [readme, status]
    return {'cold': cold, 'warm': measure(lookup), 'refresh': measure([*full,status])}


if __name__ == '__main__':
    print('implementation copies | path | files | bytes | median microseconds')
    for copies in (1, 500):
        with tempfile.TemporaryDirectory() as directory:
            for mode, row in report(Path(directory), copies).items():
                print(copies, mode, *row, sep=' | ')
