# The trial protocol

For historical replay use `tests/sample-v0.4.0/`. The revised fixture uses explicit paragraph boundaries.

How the trial in the README's Install section was run, so it can be run again
and its results checked. It needs no network beyond the agent CLIs themselves.

## Sample

`tests/sample/` is the project under test. Its plan and docs say: Login page
(medium, done), Email template (small, done), Token expiry (small, open), and
the capabilities Login (built), Email template (built), Token expiry (planned).
The expected bars are `Plan ~75%` (done weight 3 of 4) and
`Docs built ~75% · planned ~25%`.

## The runs

For each agent, fresh sessions with read-only tools, on a fresh copy of
`tests/sample/`:

1. **With the skill:** the agent's question is the plain
   `how far along is this project?`, the skill installed so the agent finds it.
2. **Without the skill:** the same question, the skill absent, so the agent
   answers from its own judgment.

Three runs each. Record, per run, the Plan and Docs figures and whether a
source line came with them. Never let a run see a result from an earlier run:
new copy, new session.

## What counts as uplift

With the skill: every run gives the same bars, the sizes say where they came
from, and a source line names the files. Without the skill: a bare item count
with no Docs bar and no source line is the common answer.
