# Security

## What the skill can do

The plugin (`plugins/progress-bar-skills/`) is one Markdown instruction file, JSON manifests and an icon. It contains no script, hook or MCP server, installs nothing and makes no network request of its own. The files under `tests/` are maintainer tools and are not part of the plugin.

An agent following the skill reads your plan, your documentation and the code and tests it needs to see what is built. It runs no command, build or test. It writes only after you agree to the content and the destination in that interaction: a scoped results block in your docs and, separately approved, a vision section. It never edits your plan or code and never commits, pushes or publishes. Review a plan or docs file from an untrusted source the way you review code, since it steers an agent.

## Reporting a vulnerability

Please do not open a public issue. Use GitHub's private vulnerability reporting on this repository ("Security" tab, "Report a vulnerability"). Include what you ran, what happened, and the skill text involved. You can expect an acknowledgement within a week.
