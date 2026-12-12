# A9c — The whole village paved

**Owner:** Codex (art only) · **Approves:** the owner · **Imports:** Claude · **Branch:** `codex/A9c-paved`, cut from
`origin/claude/masmorras`

## Why

The owner approved your two pictures with every road and lot paved (`docs/tarefas/A9c/alvo.png` and `alvo-neve.png`). They
are the target. But they are finished scenes: the buildings, the labels, the cart, the trees of the festival and the
decorations are painted into them. The game draws all of those itself, so it needs **the ground alone**, clean.

## What to draw

Four maps, **1774 x 887**, the same frame, place and scale as `arquivo/arte_v5/map@hd.png` and
`arquivo/arte_v6/map_winter@hd.png`. **Paint over those two files**; the trees, water, hill and rocks stay where they are.

| File (in `arquivo/arte_v10/`) | What it shows |
|---|---|
| `map@hd.png` | The grass map with **the roads and the eight lots paved**, and nothing else new |
| `map_winter@hd.png` | The same on the snow |
| `map_all@hd.png` | `map@hd.png` **plus the paved places of the seven decorations**, joined to the road |
| `map_winter_all@hd.png` | The same on the snow |

- **No building, label, cart, number, light, smoke, pine, sleigh, snowman or decoration** in any of the four. The eight lots
  are empty paving, because a lot is seen empty until the player builds on it.
- The player buys the decorations one at a time, so the place of a piece only appears with it. Claude cuts each place out of
  the `_all` map. For that, **`_all` must be the same picture as its plain map, pixel by pixel, outside the seven places**:
  finish the plain map first, then paint the seven places over a copy of it. Do not generate the two separately.
- Each place must fit in a square of **214 x 214 pixels**, centred on the point below, and join the paving of the plain map
  with no seam (at the joint the kerb opens). Two places must not touch each other.

| Place | Centre (x, y) in the 1774 x 887 map | Joined to |
|---|---|---|
| `fountain` | 884, 500 | the road, which widens into a square around it and narrows again |
| `clock` | 462, 427 | the road below |
| `statue` | 1304, 427 | the road below |
| `bench` (and the lamp, to its left) | 481, 550 | the road above |
| `flowers` (and the banner, to its left) | 1320, 556 | the road above |
| `well` | 1298, 700 | the Barn's lot, to its right |
| `windmill` | 1424, 166 | nothing: a small round of paving on top of the hill |

The centre is where the feet of the piece stand (for the fountain, the middle of the square). The oak has no paving.

- The lots and roads keep the place, size and shape they have now: the buildings and the pieces do not move.
- The map is seen at about 640 px wide: stones not too small, with low contrast, so that the buildings stand out. The winter
  paving is the same, with snow on the kerbs.
- Keep the transparent rounded corners of the current maps.

## Deliver

- The four files in `arquivo/arte_v10/`, RGBA. Optional: previews in `arquivo/`.
- In the pull request, the four maps, and one sentence confirming that each pair is identical outside the seven places.
- Do not change any `.lua`, `.toc`, `Media/` or `ferramentas/` file. **End with commit, push and pull request** (base:
  `claude/masmorras`). An image that stays only in the Codex folder does not reach the game.
