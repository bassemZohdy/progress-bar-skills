"""Offline distribution checks. No dependencies outside Python's standard library."""
import json
from pathlib import Path
import re
import sys
import unittest

ROOT = Path(__file__).resolve().parents[1]
PLUGIN = ROOT / 'plugin'
MANIFESTS = ('.claude-plugin/plugin.json', 'plugin.json', '.codex-plugin/plugin.json')
MARKETS = ('.claude-plugin/marketplace.json', '.agents/plugins/marketplace.json',
           '.cursor-plugin/marketplace.json')
SKILL = 'skills/progress/SKILL.md'
NAME = 'progress-bar-skills'
URL = 'https://github.com/bassemZohdy/' + NAME


def unique(pairs):
    data = dict(pairs)
    if len(data) != len(pairs):
        raise ValueError("duplicate JSON key")
    return data


def read_json(path):
    if path.is_symlink() or not path.is_file():
        raise ValueError(f'expected regular file: {path}')
    return json.loads(path.read_text(encoding='utf-8'), object_pairs_hook=unique,
                      parse_constant=lambda token: int(token))


class Package(unittest.TestCase):
    def test_inventory(self):
        allowed = set(MANIFESTS) | {SKILL, 'README.md'}
        self.assertFalse(PLUGIN.is_symlink())
        paths = list(PLUGIN.rglob('*'))
        self.assertEqual([str(p) for p in paths if p.is_symlink()], [])
        self.assertEqual({p.relative_to(PLUGIN).as_posix() for p in paths if not p.is_dir()}, allowed)
        for p in paths:
            if p.is_file():
                self.assertFalse(p.read_text(encoding='utf-8-sig').startswith('#!'), p)
        for name in ('skills', 'plugin.json', 'gemini-extension.json', '.claude-plugin/plugin.json'):
            self.assertFalse((ROOT / name).exists(), name)

    def test_manifests(self):
        claude, generic, codex = [read_json(PLUGIN / name) for name in MANIFESTS]
        self.assertEqual(generic.pop('$schema'), 'https://agent-plugins.org/schemas/1.0.0/plugin.schema.json')
        self.assertEqual(set(generic), set('name version description author homepage repository license keywords'.split()))
        self.assertEqual(generic['name'], NAME)
        self.assertRegex(generic['version'], r'^\d+\.\d+\.\d+(?:-[\w.-]+)?$')
        self.assertEqual(generic['repository'], URL)
        self.assertEqual(generic['homepage'], URL + '#readme')
        self.assertEqual(generic['license'], 'MIT')
        self.assertIn('MIT License', (ROOT / 'LICENSE').read_text())
        self.assertEqual(generic['author'], {'name':'Bassem Zohdy', 'url': URL.rsplit('/', 1)[0]})
        self.assertIsInstance(generic['keywords'], list)
        self.assertTrue(generic['keywords'] and all(re.fullmatch('[a-z0-9-]+', x) for x in generic['keywords']))
        self.assertTrue(generic['description'].strip())
        privacy = URL + '/blob/main/PRIVACY.md'
        self.assertEqual(claude, dict(generic, displayName='Progress Bars',
                         supportUrl=URL+'/issues', privacyPolicyUrl=privacy))
        ui = codex.pop('interface')
        self.assertEqual(codex, dict(generic, skills='./skills/'))
        self.assertEqual(ui['capabilities'], ['Interactive', 'Read', 'Write'])
        self.assertEqual(ui['displayName'], claude['displayName'])
        self.assertEqual(ui['websiteURL'], URL)
        self.assertEqual(ui['supportURL'], URL+'/issues')
        self.assertEqual(ui['privacyPolicyURL'], privacy)
        for field in ('shortDescription','longDescription','developerName','category'):
            self.assertTrue(ui[field].strip(), field)
        self.assertIsInstance(ui['defaultPrompt'], list)
        self.assertTrue(ui['defaultPrompt'] and all(x.strip() for x in ui['defaultPrompt']))
        policy = (ROOT / 'PRIVACY.md').read_text()
        self.assertRegex(policy, r'^# Privacy policy\s+Last updated \d{4}-\d\d-\d\d\.')
        self.assertIn('## What the plugin collects', policy)
        self.assertIn('size tags', policy)

    def test_marketplaces(self):
        for path, source in zip(MARKETS, ('./plugin', {'source':'local','path':'./plugin'}, 'plugin')):
            with self.subTest(path=path):
                market = read_json(ROOT / path)
                self.assertEqual(market['name'], NAME)
                entry, = market['plugins']
                self.assertEqual(entry['name'], NAME)
                self.assertEqual(entry['source'], source)
                self.assertNotIn('version', entry)
                if path == MARKETS[1]:
                    self.assertEqual(entry['policy'], {'installation':'AVAILABLE','authentication':'ON_INSTALL'})
                else:
                    self.assertTrue(market['owner']['name'].strip())
                    self.assertTrue(entry['description'].strip())
                if path == MARKETS[2]:
                    self.assertEqual(entry['description'], read_json(PLUGIN / 'plugin.json')['description'])

    def test_skill_metadata(self):
        text = (PLUGIN / SKILL).read_text()
        self.assertTrue(text.startswith('---\n'))
        front, body = text[4:].split('\n---\n', 1)
        fields = front.split('\n')
        self.assertEqual(fields[0], 'name: progress')
        self.assertEqual(fields[2], 'license: MIT')
        self.assertEqual(fields[4:], ['metadata:', '  argument-hint: "[--refresh] [--vision]"'])
        for line, key, limit in [(fields[1], 'description', 1024), (fields[3], 'compatibility', 500)]:
            self.assertTrue(line.startswith(key + ': '))
            value = line.split(': ', 1)[1]
            self.assertTrue(0 < len(value.encode()) <= limit)
            self.assertRegex(value, r'^[A-Za-z]')
            self.assertNotRegex(value, r': | #')
        self.assertTrue(body.strip())

    def test_commands(self):
        for path in [PLUGIN / SKILL, PLUGIN / 'README.md', ROOT / 'README.md']:
            text = path.read_text()
            allowed = {'--refresh', '--vision'}
            if path.name == 'README.md':
                allowed.add('--marketplace')
            self.assertEqual(set(re.findall(r'(?<![\w-])--[a-zA-Z][\w-]*', text)), allowed, path)
            if path.parent != ROOT:
                self.assertNotRegex(text, r'CLAUDE_(SKILL_DIR|PLUGIN_ROOT)|scripts/|\.sh\b|curl |wget |git clone|&&')
        slug = URL.split('github.com/')[1]
        commands = [f'/plugin install {NAME} --marketplace {slug}', f'codex plugin marketplace add {slug}',
                    f'codex plugin add {NAME}@{NAME}', f'/plugin install {NAME}@{NAME}',
                    f'copilot plugin marketplace add {slug}', f'copilot plugin install {NAME}@{NAME}',
                    f'npx skills add {slug}']
        for i, command in enumerate(commands):
            self.assertIn(chr(96)+command+chr(96), (ROOT / 'README.md').read_text())
            if i < 3:
                self.assertIn(chr(96)+command+chr(96), (PLUGIN / 'README.md').read_text())


if __name__ == '__main__':
    unittest.main(verbosity=2)
