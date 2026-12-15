# progress-bar-skills

A skill that lets a coding agent show how far a project is, as up to three approximate progress bars:

| Bar | Question it answers |
|---|---|
| **Plan** | How much of the plan is done? Counted from the plan files the project has (a `TODO.md` tree, a roadmap, the unreleased changelog). |
| **Docs** | How much of what the docs describe is built, planned, or not planned? Counted by capability. |
| **Vision** | Optional. How far is the project from what you want it to become? Always labeled an estimate. |

```text
Plan  █████████░░░  ~75%   (as of 2026-11-29)
      from TODO.md · done weight 3 of 4
Docs  ███▒▒▒▒▒▒▒░░  built ~29% · planned ~57% · not planned ~14%
      from README.md, docs/ · 3 capabilities, weight 2 + 4 + 1
```

## Quick start

Install using a route below, then ask “Use the progress skill to show this project's progress.” Output is read-only by default. In a Claude plugin use `/progress-bar-skills:progress`. A manually installed skill uses `/progress`.

| Request | Result |
|---|---|
| `/progress` | Show scoped cached results, with dates, or calculate missing results. |
| `/progress --refresh` | Recalculate in memory. Preview changed sizes before any approved update. |
| `/progress --vision` | Review all stated goals and their weights before an estimated Vision bar. |
| `/progress --refresh --vision` | Use fresh evidence for both regular bars and the Vision review. |

Use the command names as ordinary words in other hosts. Ask for chat, a README or PR draft, or a single status line. The status line omits sources.

## Optional requests

- “Explain each number.” Get a read-only breakdown with evidence and uncertainty.

- “Show web and api separately, then combine them.” Get scoped results and a weighted total.

- “What changed since the saved results?” Recalculate in memory and show how each fraction moved.

- “Start with the index and read at most five files. Use plain text.” Partial reports name omissions. See [file read measurements](tests/read-cost.md).

## How to read the numbers

Plan counts unique leaf work across active tasks and unreleased changes. A release can change the denominator. A finished plan says nothing about further needs. A simple row weighs 1, a distinct detail paragraph weighs 2 and a dedicated section weighs 4. Wrapping text changes no weight. Each display uses the same raw weights for its percentage and 12 cells.

Docs groups repeated descriptions. Direct implementation evidence supports built status. With only plans available the separate reported result is unverified. Unresolved items appear outside the split with covered and total weight. An empty input has no percentage.

## Saving and removing results

Any save needs explicit approval for the file and contents in the current interaction. Vision requires separate approval. Tags never grant permission. No plan or code edits, commands, commits or posts. The plugin itself is one Markdown skill with manifests and documentation.

Look in a named document or the scoped README, `STATUS.md` or `docs/status.md`. A complete snapshot avoids an implementation scan. A dated answer reflects the original evidence. Refresh to pick up external changes. For a nonstandard location name the document again. Older percentage-only results have unknown counts. The 0.1.0 PROGRESS.md map is no longer read.

Removing the plugin leaves project edits intact. To remove saved results delete the block between the progress start and end comments, including both markers. Remove old inline tags, Plan lines or saved Vision prose separately only if unwanted. See [privacy](PRIVACY.md).

## Vision

In a year, `/progress` is the standard way any coding agent answers "how far along is this project". It is:

- **Everywhere:** approved and current in every major plugin directory (Claude, Copilot, Cursor, OpenAI, skills.sh).
- **Trustworthy:** the same project gives roughly the same bars on every run, and the figures can be checked against something other than the agent's say-so.
- **Format-agnostic:** it recognises the plan (a `TODO.md`, a roadmap, issues, milestones, a ledger) and the docs (a README alone, a docs folder, a wiki) without being told.
- **Shareable:** it saves its results in the project's own natural place and gives the bars in the form that fits where they will be seen, whether chat, README, PR or status line.
- **Script-free, always:** one Markdown skill, with trust and sharing coming from clear rules and the tags saved in the docs, never from shipped code.

## Install

The plugin is the folder `plugins/progress-bar-skills/` of this repository: the skill, `plugins/progress-bar-skills/skills/progress`, in the [Agent Skills](https://agentskills.io) format, and a manifest for each kind of agent. Use the row for your agent:

| Agent | Install |
|---|---|
| Claude Code | `/plugin install progress-bar-skills --marketplace bassemZohdy/progress-bar-skills` |
| Codex | `codex plugin marketplace add bassemZohdy/progress-bar-skills`, then `codex plugin add progress-bar-skills@progress-bar-skills` |
| GitHub Copilot CLI | `copilot plugin marketplace add bassemZohdy/progress-bar-skills`, then `copilot plugin install progress-bar-skills@progress-bar-skills` |
| Any agent that reads skills | `npx skills add bassemZohdy/progress-bar-skills` |
| Gemini CLI, Cursor, OpenCode and others, by hand | Copy `plugins/progress-bar-skills/skills/progress` into the skills folder the agent reads: `~/.agents/skills/` for Codex, Gemini CLI, Copilot, Cursor and OpenCode, `~/.claude/skills/` for Claude Code |

By hand, for Claude Code:

```bash
git clone https://github.com/bassemZohdy/progress-bar-skills
mkdir -p ~/.claude/skills && cp -r progress-bar-skills/plugins/progress-bar-skills/skills/progress ~/.claude/skills/
```

- Claude Code older than 2.1.275 takes two steps: `/plugin marketplace add bassemZohdy/progress-bar-skills`, then `/plugin install progress-bar-skills@progress-bar-skills`.
For manual installs, choose a new destination to avoid overwriting an existing personal customization.

## Compatibility and distribution

Install commands describe repository installation. A directory listing and automatic discovery are separate checks. The commands above normally use the default branch. To preview this development branch, copy its skill folder manually.

| Host | Evidence | Directory status and follow-up |
|---|---|---|
| Claude Code | Prior local install. Plain question exercised on 0.4.0. | 0.5.0-rc.1 published on 15 Dec 2026 from `plugins/progress-bar-skills` (portal shows it live). The earlier listing is delisted. Text updates to a live plugin are refused automatically. Use the portal's appeal. |
| Codex | Local installation checked. Native discovery for this revision unverified. | OpenAI identity verification last reported pending on 2 Dec 2026. Confirm in the publisher account. |
| Copilot CLI | 0.4.0 required naming the skill. | [6710](https://github.com/github/awesome-copilot/issues/6710) was open on 13 Dec 2026 for v0.4.0 at d8f4359. Verify review status before proposing a new SHA. |
| Cursor | Marketplace metadata checked offline. | Application last reported on 2 Dec 2026. Version and outcome unknown. Check the publisher email. |
| skills.sh | Prior npx install checked 29 Nov 2026. | Listed on 2 Dec 2026. Recheck listing and contents for the next version. |
| Other manual installs | No current native discovery result. | Verify locally before claiming support. |

## Candidate checks

The development version is `0.5.0-rc.1`. Packaging checks cover the actual plugin directory in a Git archive. For optional Codex installation testing run `bash tests/install-codex.sh` from a checkout with v0.4.0 available. This uses temporary local profiles for a clean install, explicit reinstall from the old tag, content comparison and removal. It does not publish the candidate.

## Validation

Run `bash tests/run.sh` with Bash and Python 3.9+ for offline checks plus optional Claude validation if installed. `bash tests/ci.sh` checks the checkout, a Git archive of HEAD and a set of 16 validation controls without a model or network. No test code ships inside the plugin.

- [Candidate verification](tests/candidate-0.5.0-rc.1.md) with the exact plugin tree, install results and remaining checks.
- [Controlled comparison](tests/trial-2026-12-13.md) of two projects in twelve sessions. All three explicit invocations produced the expected splits. A detailed prompt also recovered the weights. Native CLI coverage remains open.
- [Historical 0.4.0 results and correction](tests/trial-2026-12-01.md). Plan matched in 8/9 and both numerical targets in 5/9. The earlier Pi series was separate.
- [Reproduction protocol](tests/trial.md) and [task tree](TODO.md).
