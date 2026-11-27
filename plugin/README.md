# progress-bar-skills (plugin)

One skill, `/progress`, that lets a coding agent analyse a project and show how far it is, as three progress bars with sub-sections:

| Bar | Question it answers |
|---|---|
| **1 PLAN** | How much of the current plan is done? |
| **2 DOCS** | How much of what the documentation describes is built, planned, or not planned yet? |
| **3 POTENTIAL** | How much could the project achieve, and how much of that is not documented yet? |

Install in Claude Code with `/plugin install progress-bar-skills --marketplace bassemZohdy/progress-bar-skills`; the command is then `/progress-bar-skills:progress`. In Codex: `codex plugin marketplace add bassemZohdy/progress-bar-skills`, then `codex plugin add progress-bar-skills@progress-bar-skills`.

| Call | Does |
|---|---|
| `/progress` | Analyse the project, create or update `PROGRESS.md`, show the bars and a short report |
| `/progress --show` | Show the bars from the current files, without analysis and without writing |
| `/progress --prospect [<focus>]` | Also look for new prospects, optionally about one theme |
| `--depth N` | Levels of sub-sections to show (default 2) |

The agent keeps what it finds in one Markdown file in your project, `PROGRESS.md` (the capability map), so that a later run updates it and the bars stay comparable. It reads the plan files, the documentation and the code and tests it needs to see what is built.

This folder is Markdown, JSON and an icon only. The agent counts and draws the bars itself, from rules in the skill; nothing here runs. The skill writes only `PROGRESS.md`, never edits the plan, the docs or code, never commits, has no MCP server and no hook, reads no credentials, and uses no network unless you ask it to read an issue tracker as the plan.

Full documentation, the format of the map and the tests are in the repository: https://github.com/bassemZohdy/progress-bar-skills. License: MIT.
