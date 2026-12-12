# A9b — A small pass over the ground of the decorations

**Owner:** Codex (art only) · **Approves:** the owner · **Imports:** Claude · **Branch:** `codex/A9b-ground`, cut from
`origin/claude/masmorras` · Small task: the ten pieces of A9 are done and stay as they are.

## Why

The decorations now stand on patches of earth joined to the road (`docs/tarefas/A9b/mapa-atual.png`, and
`mapa-atual-neve.png` for Winter Veil). A script made those patches from the earth of the map
(`ferramentas/chao_das_decoracoes.py`), and it shows. The owner's main complaint: **the fountain stands on top of the road,
and the road does not part around it.**

## What to draw

1. **Must: the fountain.** The road comes from the left, **parts in two around the fountain and joins again on the
   right**, like a small roundabout. Between the two arms there is a round island with a low stone or grass edge, and the
   fountain stands in its middle. You paint over the old straight road: grass (or snow) where the road was and no longer is.
   The road must meet the map at both sides of the square with no visible seam.
2. **Only if needed: the other six patches** (`clock`, `statue`, `bench`, `flowers`, `well`, `windmill`). Look at each one
   beside the lots of the buildings and redo those that look worse: the same soft edge, a few small stones and yellow
   flowers like the lots have, a clean joint with the road (`well`: with the Barn's lot). Leave out the ones that are fine.

## The files

- One square per piece, **512 x 512**, transparent where the map stays as it is: `deco_<name>_ground@hd.png`, and the same
  patch for the snowy map, `deco_<name>_ground_winter@hd.png`. Always deliver the two together.
- Each square covers exactly **80 x 80 units** of the map (the map is 664 x 332), with the **feet of the piece at the centre,
  (256, 256)**. `docs/tarefas/A9b/base_<name>.png` and `base_<name>_winter.png` are those squares cut from the two maps:
  **draw over them, at the same place and scale**, and deliver only your patch, without the map under it.
- Do not draw the piece itself: Claude puts it on top. The fountain covers about x 130–380, y 5–260 of its square.
- The labels of the buildings cover part of the road: between the Hall's and the Workshop's, about x 110–400 of the
  fountain's square is visible. The parting must read inside that width.
- During Winter Veil a decorated pine stands just above the fountain (its feet at about y 20 of the square).

## If a piece should move or change size

Do not change the code: write it in the pull request (piece, how many units, why) and Claude does it.

## Deliver

- In `arquivo/arte_v9/`: only the squares you drew.
- In the pull request: the whole map before and after, with the pieces on it, for the grass and for the snow.
- Do not change any `.lua`, `.toc`, `Media/` or `ferramentas/` file. **End with commit, push and pull request** (base:
  `claude/masmorras`).
