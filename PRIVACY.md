# Privacy policy

Last updated 2026-11-28.

progress-bar-skills is one Markdown instruction file (a skill) that a coding agent follows to show how far a project is, as three progress bars. The plugin has no server, account, MCP server, hook or script, and its maintainer operates no service that receives your data.

## What the plugin collects

Nothing. The plugin does not collect, store, transmit or sell personal data, and it contains no analytics, telemetry or tracking. It makes no network requests of its own: the skill tells the agent to read files in your repository (the plan, the documentation, and the code and tests it needs to see what is built) and to write one file, `PROGRESS.md`. The commands it names are `git rev-parse --show-toplevel`, to find the root of the repository, and three optional `awk` commands that count lines of your plan and of the map; it runs no build and no test unless you ask. Only when you ask it to take an issue tracker as the plan does the agent read that tracker, with the tools and the account you already use, and it then copies the IDs and titles of the issues into `PROGRESS.md`.

## Where your data goes

- **Your repository.** What the agent finds lives in `PROGRESS.md`, a file you own. The skill never edits your plan, your documentation or your code, and it never commits, pushes or publishes: what you do with the file is your decision.
- **Your agent.** The agent that runs the skill (Claude Code, Codex, GitHub Copilot or another) sends the text it reads, including the skill text and project files, to its own model provider. That processing is governed by the privacy policy and settings of that product and your account with it, not by this plugin.
- **Support requests.** If you open an issue on the project's GitHub repository, GitHub stores it under GitHub's privacy statement and the maintainer reads it. Do not put secrets, credentials or personal data in an issue.

## Retention and your controls

The plugin keeps nothing of its own, so there is nothing to retain or delete on its side. To remove what it wrote, delete `PROGRESS.md` in your repository, or remove the plugin with your agent's plugin command.

## Children

The plugin is a developer tool and is not directed at children under 13.

## Changes and contact

Changes to this policy are made in this file and listed in [CHANGELOG.md](CHANGELOG.md). Questions go to [the issue tracker](https://github.com/bassemZohdy/progress-bar-skills/issues).
