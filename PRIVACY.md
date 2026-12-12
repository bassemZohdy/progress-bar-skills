# Privacy policy

Last updated 2026-12-13.

progress-bar-skills is one Markdown instruction file (a skill) that a coding agent follows to show how far a project is, as up to three progress bars. The plugin has no server, account, MCP server, hook or script, and its maintainer operates no service that receives your data.

## What the plugin collects

Nothing. The plugin does not collect, store, transmit or sell personal data, and it contains no analytics, telemetry or tracking. It makes no network requests of its own: the skill tells the agent to read files in your repository (the plan, the documentation, and the code and tests it needs to see what is built) and, only with your explicit agreement in this interaction for the content and destination, to write two things: a scoped results block with size tags, evidence paths, dates, coverage and a Plan line, and a separately approved vision section. It runs no command, no build and no test.

## Where your data goes

- **Your repository.** What the agent saves lives in your own docs: the size tags, the Plan line and the vision section. The skill never edits your plan or your code, never touches anything else in those docs, and never commits, pushes or publishes: what you do with the file is your decision.
- **Your agent.** The agent that runs the skill (Claude Code, Codex, GitHub Copilot or another) sends the text it reads, including the skill text and project files, to its own model provider. That processing is governed by the privacy policy and settings of that product and your account with it, not by this plugin.
- **Support requests.** If you open an issue on the project's GitHub repository, GitHub stores it under GitHub's privacy statement and the maintainer reads it. Do not put secrets, credentials or personal data in an issue.

## Retention and your controls

The plugin keeps nothing of its own, so there is nothing to retain or delete on its side. To remove what it wrote, delete the results block, any legacy size tags and Plan line, and any unwanted approved Vision text from your docs, from the document. Removing the plugin leaves those edits in place. Existing tags never authorize a write.

## Children

The plugin is a developer tool and is not directed at children under 13.

## Changes and contact

Changes to this policy are made in this file and listed in [CHANGELOG.md](CHANGELOG.md). Questions go to [the issue tracker](https://github.com/bassemZohdy/progress-bar-skills/issues).
