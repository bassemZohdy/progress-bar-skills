# progress-bar-skills (plugin)

One skill, `/progress`, that lets a coding agent show how far a project is, as up to three approximate progress bars:

| Bar | Question it answers |
|---|---|
| **Plan** | How much of the plan is done? |
| **Docs** | How much of what the documentation describes is built, planned, or not planned? |
| **Vision** | Optional, an estimate: how far is the project from what you want it to become? |

Install in Claude Code with `/plugin install progress-bar-skills --marketplace bassemZohdy/progress-bar-skills`; the command is then `/progress-bar-skills:progress`. In Codex: `codex plugin marketplace add bassemZohdy/progress-bar-skills`, then `codex plugin add progress-bar-skills@progress-bar-skills`.

| Call | Does |
|---|---|
| `/progress` | Show the saved results with their as-of date, or calculate the Plan and Docs bars if there are none |
| `/progress --refresh` | Clear the saved results and rebuild them; a saved vision section is kept |
| `/progress --vision` | Also show the Vision bar |

This folder is Markdown, JSON and an icon only; nothing here runs. The skill never edits the plan or code and never commits. With your consent it adds size tags next to the capabilities in your docs with one Plan line above them, and, once you approve it, a `## Vision` section. It has no MCP server and no hook, reads no credentials and uses no network.

Full documentation and the tests are in the repository: https://github.com/bassemZohdy/progress-bar-skills. License: MIT.
