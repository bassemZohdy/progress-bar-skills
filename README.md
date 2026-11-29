# progress-bar-skills

A skill that lets a coding agent show how far a project is, as up to three approximate progress bars:

| Bar | Question it answers |
|---|---|
| **Plan** | How much of the plan is done? Counted from the plan files the project has (a `TODO.md` tree, a roadmap, the unreleased changelog). |
| **Docs** | How much of what the docs describe is built, planned, or not planned? Counted by capability. |
| **Vision** | Optional. How far is the project from what you want it to become? Always labeled an estimate. |

```text
Plan  ███████░░░  ~75%   (as of 2026-11-29)
Docs  ██▒▒▒▒░  built ~29% · planned ~57% · not planned ~14%
```

Every figure is approximate, shown with a tilde. Sizes weigh everything the same way: small 1, medium 2, large 4.

## Install

The plugin is the folder `plugin/` of this repository: the skill, `plugin/skills/progress`, in the [Agent Skills](https://agentskills.io) format, and a manifest for each kind of agent. Use the row for your agent:

| Agent | Install |
|---|---|
| Claude Code | `/plugin install progress-bar-skills --marketplace bassemZohdy/progress-bar-skills` |
| Codex | `codex plugin marketplace add bassemZohdy/progress-bar-skills`, then `codex plugin add progress-bar-skills@progress-bar-skills` |
| GitHub Copilot CLI | `copilot plugin marketplace add bassemZohdy/progress-bar-skills`, then `copilot plugin install progress-bar-skills@progress-bar-skills` |
| Any agent that reads skills | `npx skills add bassemZohdy/progress-bar-skills` |
| Gemini CLI, Cursor, OpenCode and others, by hand | Copy `plugin/skills/progress` into the skills folder the agent reads: `~/.agents/skills/` for Codex, Gemini CLI, Copilot, Cursor and OpenCode, `~/.claude/skills/` for Claude Code |

By hand, for Claude Code:

```bash
git clone https://github.com/bassemZohdy/progress-bar-skills
mkdir -p ~/.claude/skills && cp -r progress-bar-skills/plugin/skills/progress ~/.claude/skills/
```

- Claude Code older than 2.1.275 takes two steps: `/plugin marketplace add bassemZohdy/progress-bar-skills`, then `/plugin install progress-bar-skills@progress-bar-skills`.
- In Claude Code the command is `/progress` when the folder was copied by hand and `/progress-bar-skills:progress` when the plugin was installed. In another agent, name the skill ("use the progress skill") and give the switches of the table below as words.
- What was tried, each with its own CLI: the Claude Code and the Codex install of this folder. The Copilot and the `npx skills` commands follow their documentation and were not run here; with an earlier layout of this repository the Copilot CLI install passed the install test of the awesome-copilot marketplace intake.

The skill is one Markdown file and ships no script, so there is nothing to set up: no shell, no interpreter and no tool has to exist on the machine. The folder `plugin/` holds Markdown, JSON and an icon only; the tests are outside it.

## Use

| Call | Does |
|---|---|
| `/progress` | Show the saved results with their as-of date. It calculates only what is missing (a capability with no tag, or a missing Plan line) and keeps the existing tags. With nothing saved, it calculates the Plan and Docs bars, shows them and offers the Vision bar |
| `/progress --refresh` | Clear the saved results and rebuild the Plan and Docs bars from scratch. A saved vision section is kept. Sizes you corrected by hand are overwritten too |
| `/progress --vision` | Also show the Vision bar. It reads your vision section; if there is none, it asks, interviews you with at most seven questions, and saves the summary only after you approve |

A normal call reads only the file that holds the tags, so capabilities documented elsewhere are picked up after `/progress --refresh`.

The agent does the reading and counting; the skill gives it the rules and one worked example per bar. It never edits code or the plan and never commits. It writes only two things, both after you agree: a size tag next to each capability in your features table or roadmap list plus one `Plan ~67%` line above it, so later runs show the saved results with no new analysis (it asks once before the first one), and an approved `## Vision` section. If your docs have no natural place for the tags, nothing is saved and every call is a first run.

## Tests

```bash
bash tests/run.sh
```

It checks the layout of the repository, the manifests and the install routes. It needs no network and starts no agent.
