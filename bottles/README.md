# The Bottles route

Abandoned. Kept because the failure it produced is informative.

## Why it was tried

`failed/26.2.9` establishes that the flake's own stack cannot get 26.2.9 to
paint. The next cheapest question was whether the problem is the *flake's
assembly* (mkwindowsapp's semi-sandbox, the wine it pins, the way it runs the
installer) or the *wine build itself*. Bottles is the obvious control: it builds
its own prefixes, ships its own DXVK, and lets the runner be swapped per bottle,
so it isolates "our assembly" from "the runner".

## What happened

| runner inside Bottles | result |
|---|---|
| GE-Proton 8-26 | same GPU-process stack exhaustion at `Creating resource descriptor heap` |
| GE-Proton 10-10 | identical |

So the failure follows the **runner**, not the assembly. That is the useful
result of this branch: it takes `mkwindowsapp` off the suspect list and makes the
wine build the thing to change.

## Why it was abandoned

Two reasons, one technical and one structural:

- it did not work either — same crash, and the pre-DXVK behaviour (reaches
  `App ready`, never paints) reproduces as well;
- a Bottles bottle is **imperative user state**, not configuration. It cannot be
  expressed in a flake, cannot be reproduced by `nix run`, and every user has to
  repeat the wizard by hand. For a repo whose entire premise is reproducibility,
  that is a step backwards even when it works.

## Using it, if you want to retry

The module here is a home-manager module, not part of the flake:

```nix
# home-manager
imports = [ /path/to/bottles/plasticity-bottles.nix ];
plasticity-bottles.enable = true;
```

Then run `plasticity --setup` once for the steps; `plasticity file.plasticity`
launches afterwards. Override the bottle or program name with
`PLASTICITY_BOTTLE` / `PLASTICITY_PROGRAM`.
