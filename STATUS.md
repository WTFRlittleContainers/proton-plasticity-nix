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

Nothing in this fork has been pushed. A repo-local pre-push hook refuses to
publish commits authored with the personal address; rewrite them to the
WTFR noreply before publishing.

Inherited work is `crabdancing/windows-plasticity-nix`, GPLv3. The 26.2.9
experiments and the Steam route are this fork's additions.
