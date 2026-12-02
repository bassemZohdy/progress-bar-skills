# progress-bar-skills

A skill that lets a coding agent show how far a project is, as up to three approximate progress bars:

| Bar | Question it answers |
|---|---|
| **Plan** | How much of the plan is done? Counted from the plan files the project has (a `TODO.md` tree, a roadmap, the unreleased changelog). |
| **Docs** | How much of what the docs describe is built, planned, or not planned? Counted by capability. |
| **Vision** | Optional. How far is the project from what you want it to become? Always labeled an estimate. |

```text
Plan  ███████░░░  ~75%   (as of 2026-11-29)
      from TODO.md · done weight 3 of 4
Docs  ██▒▒▒▒░  built ~29% · planned ~57% · not planned ~14%
      from README.md, docs/ · 3 capabilities, weight 2 + 4 + 1
```

Every figure is approximate, shown with a tilde. Sizes weigh everything the same way: small 1, medium 2, large 4. The bars take the form that fits where they will be seen: chat (the default), a README, a pull request comment or one status line.

## Vision

In a year, `/progress` is the standard way any coding agent answers "how far along is this project". It is:

- **Everywhere:** approved and current in every major plugin directory (Claude, Copilot, Cursor, OpenAI, skills.sh).
- **Trustworthy:** the same project gives roughly the same bars on every run, and the figures can be checked against something other than the agent's say-so.
- **Format-agnostic:** it recognises the plan (a `TODO.md`, a roadmap, issues, milestones, a ledger) and the docs (a README alone, a docs folder, a wiki) without being told.
- **Shareable:** it saves its results in the project's own natural place and gives the bars in the form that fits where they will be seen, whether chat, README, PR or status line.
- **Script-free, always:** one Markdown skill, with trust and sharing coming from clear rules and the tags saved in the docs, never from shipped code.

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
- What was tried, each with its own CLI: the Claude Code and the Codex install of this folder, and `npx skills add` (run in an empty folder on 2026-11-29: it installed the skill unchanged, and skills.sh lists it). The Copilot commands follow their documentation and were not run here; with an earlier layout of this repository the Copilot CLI install passed the install test of the awesome-copilot marketplace intake.
- Tried on a sample project of three items (2026-11-29): Claude Code (twice) and Codex gave Plan ~75% and Docs built ~75% on every run, once the skill said what to do for a folder with no code (before that rule the Docs bar split between ~75% and ~0% built). Gemini CLI could not be run (it asks for a Google Cloud project) and the Copilot CLI is not installed on the machine used, so the skill is not checked on those two.
- Run again in Pi, Claude Code and Codex (2026-12-01), three fresh headless runs each in a new session with read-only tools, on a three-item sample (Login page M done, Email template S done, Token expiry S open). With the skill, all nine runs gave `Plan ~75%` (done weight 3 of 4) and the same M/S/S sizes and built/built/planned states with a source line; eight gave `Docs built ~75% · planned ~25%`, one left the planned weight out of the total (~67% / ~33%). Without the skill, the same question ("how far along is this project?") got "2 of 3 complete" from all nine runs: an item count (~67%) with no Docs bar and no source line. Codex picks the skill up on that plain question whenever it is installed, so its baseline ran with the skill folder removed.
- Run again on the 0.4.0 skill with its anchored sizes (2026-12-01), per the checked-in protocol: `tests/sample` is the sample, `tests/trial.md` the protocol, `tests/trial-2026-12-01.md` the recorded runs. In the nine headless runs with read-only tools (Claude Code 2.1.332 and Codex 0.172.0), the six with-skill runs gave the same bars-with-source-lines form every time and Plan agreed at ~75% in five of six (one Codex run counted the items unweighted, ~67%); the Docs figure split ~75%/~25% against ~67%/~33% on one size call, whether a two-line capability entry is medium or small. The three Claude baseline runs without the skill answered "2 of 3 items done (67%)" with no Docs bar, no sizes and no source line, and concluded 0% built from the missing `src/` folders. The Codex baseline was skipped: `CODEX_HOME` isolation did not hide the skill, which Codex also reads from `~/.agents/skills`, and the global install was not to be touched. The Copilot CLI comparison was run the next day (2026-12-02, recorded as the addendum of `tests/trial-2026-12-01.md`, Copilot CLI 1.0.118): the three baseline runs asking Copilot directly answered "about 67% complete: 2 of 3 TODO items" with no Docs bar, no sizes and no source line, and treated the missing `src/` folders as proof the work is not built, while the three runs with the skill named (Copilot does not pick it up on the plain question, unlike Codex) gave the same bars-with-source-lines form with Plan ~75% in all three and the Docs figure split ~75%/~25% against ~67%/~33% on the same one-size-call drift as the other agents.

The skill is one Markdown file and ships no script, so there is nothing to set up: no shell, no interpreter and no tool has to exist on the machine. The folder `plugin/` holds Markdown, JSON and an icon only; the tests are outside it.

## Use

| Call | Does |
|---|---|
| `/progress` | Show the saved results with their as-of date. It calculates only what is missing (a capability with no tag, or a missing Plan line) and keeps the existing tags. With nothing saved, it calculates the Plan and Docs bars, shows them and offers the Vision bar |
| `/progress --refresh` | Clear the saved results and rebuild the Plan and Docs bars from scratch. A saved vision section is kept. Sizes you corrected by hand are overwritten too |
| `/progress --vision` | Also show the Vision bar. It reads your vision section; if there is none, it asks, interviews you with at most seven questions, and saves the summary only after you approve |

A normal call reads only the file that holds the tags, so capabilities documented elsewhere are picked up after `/progress --refresh`.

The agent does the reading and counting; the skill gives it the rules and one worked example per bar. It never edits code or the plan and never commits. It writes only two things, both after you agree: a size tag next to each capability in your features table or roadmap list plus one `Plan ~67%` line above it, so later runs show the saved results with no new analysis (it asks once before the first one), and an approved `## Vision` section. It looks for a place in this order: a features table or roadmap list, then a status doc the project already has, then, with your yes, a short Features list added to the README. If none is available, nothing is saved and every call is a first run.

Coming from 0.1.0: the `PROGRESS.md` capability map it wrote is no longer read or written by this version, and you can delete it. The first call here calculates the bars again and saves its results as size tags in your docs.

## Features

What the skill does today. Each line carries its size and state, so a plain `/progress` can show them without a new analysis.

Plan ~69% · 2026-12-02 · the directory listings in the Roadmap are open (L); the nine unreleased changelog entries are done (S each)

- Plan bar: finished weight over total weight of the plan files. (M · built · 2026-12-01)
- Docs bar: the capabilities the docs describe, as built, planned or not planned. (M · built · 2026-12-01)
- Vision bar: an estimate against your vision section, with a short interview if there is none. (M · built · 2026-12-01)
- `/progress --refresh`: clear the saved results and rebuild the bars. (S · built · 2026-12-01)
- Saved results: size tags and a Plan line, written after one yes. (M · built · 2026-12-01)
- Install as a Claude Code plugin. (S · built · 2026-12-01)
- Install as a Codex plugin. (S · built · 2026-12-01)
- Install as a GitHub Copilot CLI plugin. (S · built · 2026-12-01)
- Install with `npx skills`. (S · built · 2026-12-01)
- Install by copying the skill folder. (S · built · 2026-12-01)
- Tests of the layout, the manifests and the install routes. (S · built · 2026-12-01)
- Plan recognition beyond a `TODO.md`: issue exports, milestone files and ledgers. (M · built · 2026-12-01)
- Docs recognition beyond a README or a docs folder: a wiki or generated docs. (S · built · 2026-12-01)
- Saving in the project's natural place: a status doc, a roadmap list or the README itself. (M · built · 2026-12-01)
- Output in the form that fits where it is seen: chat, README, pull request or one status line. (M · built · 2026-12-01)
- Results you can check: a source line under each bar names the files and counts. (M · built · 2026-12-01)
- Sizes from anchors on what the item is in its file, not judgment: a line is small, a paragraph or a block of lines is medium, a heading, page or section of its own is large. (M · built · 2026-12-01)
- A repeatable trial: the sample project, the protocol and the recorded runs. (M · built · 2026-12-01)

## Roadmap

Planned, not built yet. This is the step from today's skill to the [vision](#vision).

- Listed and current in every major plugin directory (Claude, Copilot, Cursor, OpenAI, skills.sh), with the repository kept ready for each submission. State on 2026-12-02: Claude has a publish request for v0.3.1 that is not on GitHub, so its state is last known as waiting for a reviewer (2026-11-29); Copilot: the new submission (issue 6710, v0.4.0) is open in the maintainer backlog, the contributor check flags MEDIUM as before, no intake quality-gate comment has appeared yet, so `/rerun-intake` was posted on 2026-12-02, and the "asking Copilot directly" baseline the rejection asked for was run and recorded on 2026-12-02; Cursor has the application and follows up by email; OpenAI needs the owner's identity verification before an upload; skills.sh lists it with four installs, checked on 2026-12-02. (L · planned · 2026-12-02)

## Tests

```bash
bash tests/run.sh
```

It checks the layout of the repository, the manifests and the install routes. It needs no network and starts no agent.
