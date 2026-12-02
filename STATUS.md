# Fork status

This fork of [crabdancing/windows-plasticity-nix](https://github.com/crabdancing/windows-plasticity-nix)
is a **research archive** published as-is, not a drop-in alternative to upstream.
Every branch is on the remote; commit identities were rewritten to the WTFR
noreply before the first push, and upstream history keeps its original SHAs and
authorship.

Read this before working on it.

## If you want a working Plasticity 26.2.9 today

Use Steam with a Proton runner. The recipe and a NixOS module fragment are on
the `working/steam` branch — start at `docs/steam.md` there. It does not use this
flake's `mkWindowsApp` approach at all.

## If you want to continue the 26.2.9 flake attempt

Switch to `wip/26.2.9` and read **`docs/STATUS.md`** on that branch. It carries
the rules of engagement, what is proven and disproven, the exact next experiment,
the run/cleanup commands, and where every piece of prior evidence lives —
including preserved run logs under `docs/evidence/`.

## Branches

| branch | contents |
|---|---|
| `master` | upstream history, plus this file |
| `failed/26.2.9` | version bump and the failure record |
| `wip/26.2.9` | the live attempt: plan, rung 0 results, evidence, STATUS |
| `wip/bottles` | the Bottles route, and the proof the failure follows the runner |
| `working/steam` | the route that works today |
| `use/steam` | clean standalone branch for later packaging |

## Attribution

Everything inherited from `crabdancing/windows-plasticity-nix` remains theirs
under GPLv3; the flakes, the `mkWindowsApp` approach and the README above it are
their work. This fork's additions are the 26.2.9 experiments and the Steam
route.
