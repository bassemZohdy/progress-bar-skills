# 0.5.0-rc.1 verification

**13 December 2026** · [tested candidate](https://github.com/bassemZohdy/progress-bar-skills/tree/57bf2ecd4769e55c6bf0151c3fb11b65501bfbc7) · plugin tree `9c14aa9b8f4a2e4002f4afb9584f34a04b1c9f88`

No release, tag change or marketplace submission. The open Copilot submission points to the previous v0.4.0 tree. See the [compatibility table](../README.md#compatibility-and-distribution) for other directory evidence.

## Reproduce locally

From a clean checkout of that revision with v0.4.0 fetched, run the following commands. The second uses a disposable Codex profile and local marketplace.

```bash
bash tests/ci.sh
bash tests/install-codex.sh
```

Both ran on a fresh checkout fetched back from GitHub. Results are local. The runner used Python 3.12.16 and Codex CLI 0.172.0-alpha.2.

| Check | Result |
|---|---|
| Required suite | 5 package and 13 regression tests passed on both checkout and archive |
| Controls | 15 defective variations rejected, compact equivalent JSON accepted, corrupted archive metadata rejected |
| Package | Five files under plugin/, three matching version fields, no images or links |
| Fresh install | Candidate contents matched the archive byte for byte. Removal cleared the candidate cache. |
| Update | v0.4.0 installed from the original tag. Explicit reinstall from the candidate matched the new folder. Removal cleared the candidate cache. |
| Outstanding | Claude validation, authenticated native CLI behavior and cross-host comparison. No hosted CI conclusion was observed during verification. |

## Focused behavior checks

The [paired comparison](trial-2026-12-13.md) used the earlier scoring revision. The following one-off observations supplement that experiment. They were made in fresh conversations with temporary project copies and no answer key. They are separate from automated checks.

| Scenario | Observed result |
|---|---|
| Two modules with a parent task | Web 1/1, API 0/9, combined 1/10. Excluded parent. No fabricated Docs percentage. |
| Compare saved 1/1 with current 1/2 | Explained a 50-point drop from new scope in plain text. The built Docs fraction stayed at one third despite rounding moving its display from 33% to 34%. |
| Three equally weighted goals | Verified export, documented import and undocumented sync yielded 34/33/33. |
| Refresh with a legacy tag and Vision | No file changed. Approval was requested for a new results block. |
| Approved save | The first attempt added unrequested headings and glyphs within the block. The instructions were tightened. A second fresh attempt preserved prior README bytes, left TODO unchanged and produced one parseable block with 3/4 and 3/1/0. |
| Read after save | A fresh session read the skill and README only, returned both 75% figures, identified the historical sources and labeled reported implementation unverified. |
| Output variants | The candidate returned source-bearing README and PR drafts for Notes without edits or posts. The one-line response was `Plan ~50% · Docs ~34% built · ~33% planned · ~33% not planned`. |

No automatic discovery or transfer to other hosts can be inferred from these observations. See [the trial protocol](trial.md) for the remaining work.
