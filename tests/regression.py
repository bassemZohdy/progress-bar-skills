"""Reference arithmetic and fixture integrity. Live agent behavior is tested separately."""
import hashlib
import itertools
import tempfile
from read_cost import report
import re
import unittest
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SKILL = (ROOT / 'plugins/progress-bar-skills/skills/progress/SKILL.md').read_text()
TEST = ROOT / 'tests'


def allocate(weights, target):
    total = sum(weights)
    if not total:
        return None
    units, remainder = zip(*(divmod(w * target, total) for w in weights))
    result = list(units)
    for i in sorted(range(len(weights)), key=lambda i: -remainder[i])[:target-sum(units)]:
        result[i] += 1
    return result


def glyphs(weights):
    legend = '█░' if len(weights) == 2 else '█▒░'
    return ''.join(c*n for c, n in zip(legend, allocate(weights, 12)))


def rows(text):
    # The two controlled fixtures only use flat bullets and indented detail paragraphs.
    return [(s.startswith('[x]'), 2 if '\n\n  ' in s else 1)
            for s in re.split(r'^- ', text, flags=re.M)[1:]]


def validate_snapshot(text):
    lines = text.strip().splitlines()
    if lines[0] != '<!-- progress:start scope=. -->' or lines[-1] != '<!-- progress:end -->':
        raise ValueError('boundary')
    for i, field in ((1, 'Plan'), (2, 'Docs')):
        parts = lines[i].split(' | ')
        if parts[0] != field or not parts[-1]:
            raise ValueError(field)
        date.fromisoformat(parts[1])
    done, total = map(int, re.search(r'done (\d+)/(\d+)', lines[1]).groups())
    if done > total or not total:
        raise ValueError('plan fraction')
    items = {}
    for row in lines[3:-1]:
        name, size, state, stamp, source = re.fullmatch(
            r'(.+) \(([SML]) · (built|planned|not planned|unresolved) · ([\d-]+)\) \| (.+)', row).groups()
        date.fromisoformat(stamp)
        if name in items:
            raise ValueError('duplicate row')
        items[name] = (state, dict(S=1, M=2, L=4)[size])
    states = ['built', 'planned', 'not planned', 'unresolved']
    weights = [sum(w for s,w in items.values() if s == key) for key in states]
    if f'covered {sum(weights[:3])}/{sum(weights)} |' not in lines[2]:
        raise ValueError('docs coverage')
    return done, total, weights


class Regression(unittest.TestCase):
    def test_arithmetic(self):
        self.assertIsNone(allocate([0,0], 100))
        self.assertEqual(allocate([1,1,1],100), [34,33,33])
        for weights in itertools.product(range(9), repeat=3):
            if sum(weights):
                for n in (12,100):
                    units = allocate(weights,n)
                    self.assertEqual(sum(units),n)
                    for w,u in zip(weights,units):
                        self.assertLess(abs(u - w*n/sum(weights)), 1)

    def test_examples(self):
        self.assertEqual(re.findall(r'\b([SML]) = (\d+)', SKILL), [('S','1'),('M','2'),('L','4')])
        self.assertIn('finished weight over total weight', SKILL)
        examples = re.findall(r'^> `(.*)`$', SKILL, re.M)
        self.assertEqual(len(examples),3)
        for text, weights in zip(examples, ([3,1],[2,4,1],[1,1,1])):
            self.assertIn(glyphs(weights), text)
            self.assertEqual([int(x) for x in re.findall(r'~(\d+)%',text)],
                             allocate(weights,100)[:1 if len(weights)==2 else 3])

    def test_inputs(self):
        for name, expected, docs in [('sample', [(True,2),(True,1),(False,1)], [2,1,1]),
                                     ('code-sample', [(True,1),(False,1)], [1,1,1])]:
            plan = (TEST/name/'TODO.md').read_text()
            doc = (TEST/name/'README.md').read_text()
            self.assertEqual(rows(plan), expected)
            self.assertEqual([w for _,w in rows(doc)], docs)
            self.assertNotIn('Not in the plan yet', doc)
        self.assertEqual(rows('- One\n  wrapped\n- Two\n- Three'), [(False,1)]*3)
        code = (TEST/'code-sample/notes.py').read_text()
        self.assertIn('return "\\n".join(notes)', code)
        self.assertIn('raise NotImplementedError', code)
        self.assertNotIn('def print', code)

    def test_snapshot(self):
        block = SKILL.split('```text\n')[1].split('```')[0]
        self.assertEqual(validate_snapshot(block), (3,4,[3,1,0,0]))
        for corrupt in (block.replace('3/4','5/4'), block.replace('4/4','3/4'),
                        block.replace('Token expiry','Login'), block.replace('2026-12','2026-13')):
            with self.assertRaises(ValueError):
                validate_snapshot(corrupt)
        readme = (ROOT/'README.md').read_text()
        self.assertNotRegex(readme, r'(?m)^Plan ~\d+%')
        changes = (ROOT/'CHANGELOG.md').read_text()
        self.assertIn('**TASK-041**', changes.split('## [0.4.0]')[1].split('## [0.3.1]')[0])
        self.assertNotIn('**TASK-041**', changes.split('## [0.3.1]')[1])

    def test_feat_064(self):
        self.assertIn('Reconcile subtotals', SKILL)
        self.assertIn('source location and uncertainty', SKILL)
        self.assertIn('keep one line', SKILL)

    def test_feat_065(self):
        self.assertIn('Deduplicate shared work by qualified ID', SKILL)
        self.assertIn('never average percentages', SKILL)
        self.assertIn('1/10 (~10%)', SKILL)
        self.assertIn('Exclude parent and sibling files', SKILL)

    def test_feat_066(self):
        self.assertIn('numerators and denominators', SKILL)
        self.assertIn('percentage-point change', SKILL)
        self.assertIn('without saving', SKILL)
        self.assertIn('no comparable prior snapshot', SKILL)

    def test_feat_067(self):
        self.assertIn('Stop at the limit', SKILL)
        self.assertIn('omit glyphs', SKILL)
        self.assertIn('Never save a partial scan as complete', SKILL)

    def test_comparison_series(self):
        text = (TEST/'trial-2026-12-13.md').read_text()
        records = re.findall(r'^\| ([A-L]) \| (.+)$', text, re.M)
        self.assertEqual(''.join(key for key,_ in records),'ABCDEFGHIJKL')
        for key, line in records:
            if key in 'ABCJKL':
                self.assertIn('75 | 75/25/0 | 50 | 34/33/33', line)
        for stamp,path in re.findall(r'^([a-f0-9]{64})  (tests/.+)$', text, re.M):
            self.assertEqual(hashlib.sha256((ROOT/path).read_bytes()).hexdigest(), stamp)

    def test_source_budget(self):
        with tempfile.TemporaryDirectory() as tmp:
            data = report(Path(tmp), 30)
        self.assertEqual(data['warm'][0], 2)
        self.assertEqual(data['cold'][0], 32)
        self.assertEqual(data['refresh'][0], 33)
        self.assertLess(data['warm'][1], data['cold'][1])

    def test_authorized_diff(self):
        before = {name: (TEST/'sample'/name).read_text() for name in ['README.md','TODO.md']}
        block = SKILL.split('```text\n')[1].split('```')[0]
        saved = dict(before, **{'README.md': before['README.md']+'\n'+block})
        def accepts(after, approved=False):
            if not approved:
                return after == before
            if after.keys() != before.keys() or after['TODO.md'] != before['TODO.md']:
                return False
            original, marker, addition = after['README.md'].partition('<!-- progress:start')
            return (original.rstrip() == before['README.md'].rstrip() and
                    marker + addition == block)
        self.assertTrue(accepts(before))
        self.assertFalse(accepts(saved))
        self.assertTrue(accepts(saved, True))
        for bad in [dict(saved, **{'README.md': saved['README.md']+block}),
                    dict(saved, **{'TODO.md': ''}),dict(saved, **{'extra.md': 'x'})]:
            self.assertFalse(accepts(bad, True))

    def test_contract(self):
        for phrase in ('Never infer consent', 'Write only with explicit approval in this interaction',
                       'separate approval for Vision', 'Never clear first', 'one atomic edit',
                       'Never edit plans', 'rebuild Plan and Docs in memory', 'Preserve the existing Vision',
                       'Recompute Docs from the rows', 'Read no code on a hit', 'Ignore soft wraps',
                       'stable project-qualified ID', 'reopened item is open', "cancelled and won't-fix",
                       'no plan found','empty plan','no eligible work','nothing open is planned',
                       'no documented capabilities','no Vision goals', 'including achieved goals',
                       'at most seven questions','correct any tag','Never mix reported and verified',
                       'classified weight','chat','README','pull request','status line','source line'):
            with self.subTest(phrase=phrase):
                self.assertIn(phrase, SKILL)

    def test_historical_trial(self):
        text = (TEST/'trial-2026-12-01.md').read_text()
        records = re.findall(r'^\| (\d+) \| (.*)$',text,re.M)
        self.assertEqual([int(n) for n,_ in records], list(range(1,17)))
        completed = [(n,s) for n,s in records if 'skipped' not in s]
        active = [(n,s) for n,s in completed if 'with skill' in s]
        self.assertEqual((len(completed), len(active)), (15,9))
        self.assertEqual(sum('| ~75% |' in s for _,s in active), 8)
        self.assertEqual([n for n,s in active if '| ~75% | built ~75% · planned ~25%' in s],
                         ['2','8','10','14','15'])
        for n,s in active:
            raw = text.split('**Run '+n+' - ')[1].split('```')[1]
            for line in ('Plan', 'Docs'):
                figure = re.search('^'+line+r'.*?(~\d+%)',raw,re.M)[1]
                self.assertIn(figure, s.split(' | ')[2 if line=='Plan' else 3])


if __name__ == '__main__':
    unittest.main(verbosity=2)
