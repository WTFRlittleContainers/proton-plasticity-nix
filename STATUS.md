# You are on the live branch

This is `wip/26.2.9`, where the Plasticity 26.2.9 attempt continues.

**Read [`docs/STATUS.md`](docs/STATUS.md) first.** It is the entry point: rules of
engagement, what is proven and disproven, the exact next experiment, run and
cleanup commands, and where prior evidence lives (including preserved run logs
under `docs/evidence/`).

Other branches, if you need them:

| branch | purpose |
|---|---|
| `working/steam` | the route that works today — read `docs/steam.md` there |
| `failed/26.2.9` | the original failure record |
| `wip/bottles` | proof the failure follows the runner, not the assembly |
| `use/steam` | clean standalone branch for later packaging |
| `master` | upstream history |

Published to `github.com/WTFRlittleContainers/proton-plasticity-nix`. History was
rewritten before publishing: every commit this fork added is authored and
committed as the WTFR noreply identity, upstream commits keep their original
SHAs and authorship, and local usernames were scrubbed from the evidence logs.
The repo-local pre-push hook still refuses anything authored with the personal
address.

Inherited work is `crabdancing/windows-plasticity-nix`, GPLv3. The 26.2.9
experiments and the Steam route are this fork's additions.
