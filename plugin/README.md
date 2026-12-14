# progress-bar-skills (plugin)

One skill, `/progress`, that lets a coding agent show how far a project is, as up to three approximate progress bars:

| Bar | Question it answers |
|---|---|
| **Plan** | How much of the plan is done? |
| **Docs** | How much of what the documentation describes is built, planned, or not planned? |
| **Vision** | Optional, an estimate: how far is the project from what you want it to become? |

Add it from the directory listing or the repository marketplace; the host shows the exact steps for your setup.

| Call | Does |
|---|---|
| `/progress` | Show the saved results with their as-of date, or calculate the Plan and Docs bars if there are none |
| `/progress --refresh` | Recalculate in memory. Preview any changed sizes before an approved save. Preserve Vision. |
| `/progress --vision` | Also show the Vision bar |

This folder contains Markdown and JSON only. Results are read-only by default. Saving requires explicit approval for a named document and its content in this interaction. Vision needs separate approval. Existing tags grant no permission. Plans and code stay untouched. No commands, hooks, MCP server, credentials, network calls, commits or publishing.

Removing this plugin leaves results in your documents. Delete the marked results block or historical tags separately to remove them.

Full documentation and the tests are in the source repository. License: MIT.
