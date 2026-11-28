# feed-reader

A feed reader for the terminal.

## Features

- **Subscribe** to an RSS or Atom feed by its address: `feeds add <url>`.
- **Read** the newest entries of every feed in one list: `feeds list`.
- **Refresh** all feeds on a schedule, so the list is current when you open it.
- **Star** an entry and export the starred entries as Markdown: `feeds export`.

## Plan

The work is tracked in [PLAN.md](PLAN.md), one block per work package with a `status:` field.

## Tests

```bash
node --test
```
