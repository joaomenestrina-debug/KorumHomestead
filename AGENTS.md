# Instructions for coding agents (Codex and others)

Korum Homestead is a World of Warcraft addon: an idle village minigame. It runs inside the game client (Lua 5.1) and is
tested outside it with a small mock of the client in Python.

## Your role (Codex) — since 17/11, decided by the owner

**You do art, text review and, since 22/11, the lines of the village's characters (`docs/personagens.md`). You do not write or change code** (no `.lua`, no `.py`, no tests, no
`.toc`), even if you see a bug: write it in your pull request instead. All code is Claude's.

- **Art:** pixel art for places, decorations, portraits and the addon's own icons, following the art kit of the task in
  `docs/tarefas/` (sizes, palette, references). Deliver PNG sources in `arquivo/` as the task says; Claude imports them.
  Item icons always come from the game, never drawn. The owner approves every piece.
- **Text review:** read the texts in `Locales.lua` (English and Brazilian Portuguese) named in the task and fix tone,
  clarity, spelling and length (a line must fit its place on the screen; check the simulator pictures). You may edit
  only the **values** of `Locales.lua`, never the keys and never anything else in the file.

The sections below about code are for Claude; for you they explain what not to break.

## Before anything

Read **`docs/conhecimento.md`** (Portuguese: the knowledge base, what exists and the rules) and **`docs/CONTEXTO.md`** (Portuguese): where the project is, what to do now, the decisions already taken and the
map of the code. When your task is done, update its sections 1 and 2 (the state of your task) in your pull request.

## Where things are

| Path | What |
|---|---|
| `*.lua`, `KorumHomestead.toc`, `Media/` (root) | the addon. The `.toc` lists the Lua files in load order |
| `tests/` | the tests (`test_homestead.py`) and the client mock (`client_mock.py`) |
| `ferramentas/simulador_ui.py` | opens the addon outside the game and saves pictures of its screens |
| `docs/plano-2.0.md`, `docs/cronograma-2.0.md` | the 2.0 plan and schedule (Portuguese) |
| `docs/tarefas/T-x.y.md` | **your task briefs**: one file per task, read it fully before starting |

## Commands

```
pip install lupa pillow pytest
python -m pytest tests -q                 # must pass before and after your change
python ferramentas/simulador_ui.py        # pictures of every screen in arquivo/telas/homestead/
```

GitHub Actions runs the tests on every pull request. A red run is not done.

## How to work

- Do exactly the task in the brief. Anything else you notice goes in the pull request description, not in the code.
- Branch: `codex/T-x.y-short-name` (Codex) or `claude/...` (Claude). Pull request title: `T-x.y: <what it does>`. One task per pull request.
- In the pull request description: what changed, how it was tested, and anything you were unsure of.
- **Commits and pull requests are signed as Korum** (the creator's name). Commit as the repository's configured user
  (`Korum`); never add `Co-Authored-By` lines or mention Codex, Claude or any AI in commit messages, pull request titles
  or descriptions, comments or changelogs.
- **The game folder always has the newest development copy** (the owner's rule, 03/12). The installer (`Addons WOW/ferramentas/instalar.py`) records the commit it installed and refuses a copy that does not contain it. If it says "NÃO instalado", do not use `--force`: install from the branch that has everything, or merge first.
- **Never create or push git tags.** A tag publishes a file on CurseForge; releases are tagged by Claude only.
- Do not change the version in `KorumHomestead.toc`, `CHANGELOG.md`, `.pkgmeta`, `LICENSE` or anything in `Media/`
  unless the brief says so.

## Rules of the project

- **Independent.** The addon uses no other addon and no library. Never add `## Dependencies`, `## OptionalDeps` or any
  reference to another addon. A test enforces this.
- **Lua 5.1, WoW client API.** No `goto`, no integer division `//`, no `utf8` library. The WoW Forever client has no global
  `GetItemInfo`/`GetItemIcon` guaranteed: use `C_Item.*` with a `pcall` and a fallback, as `Data.lua` does. `string.format`
  with `%d` takes 32-bit numbers only.
- **No new global names.** Everything hangs on the addon table (`local addonName, KH = ...`). The only globals are
  `KorumHomestead`, `KorumHomesteadDB`, the frames named `KorumHomestead*` and the `/kh` command.
- **Every text the player reads is in `Locales.lua`, in English and in Brazilian Portuguese** (same keys in both). Call
  `KH.T("key", ...)`. No text written straight into the UI code.
- **Everything has a control on the screen.** A slash command is only a shortcut, never the only way.
- **Items use the game's item icons** (by item id, through `KH.Data.Icon`). Pixel art is only for places, decorations and
  portraits, and it is made by the project owner, not by code.
- **Saved data must survive.** Never rename or delete a field of `KorumHomesteadDB`; add new ones to the defaults in
  `Core.lua`, and when the shape changes add a migration (from task T0.7 on: `Migrate.lua`).
- **Nothing punishes a player who was away.** No decay, no loss of what was earned.
- **Every change the player can notice goes in "What's new".** Add its line(s) under the last entry of `KH.NEWS`
  (`News.lua`) as `news<id>_<n>` in `Locales.lua`, in both languages, short and in the player's words. The screen opens
  by itself once after the update. Changes nobody sees (code moved, tests) do not go there.
- **Time:** use `KH.Now()` (never `time()` directly), so the tests can move the clock.
- **Randomness:** use `KH.Rand` (or the helper the brief names), so the tests can fix it.

## Code style

- Comments and identifiers in English, in plain words; say why, not what.
- Follow the shape of the code around you: local functions, small tables, `function X:Method()`.
- UI: build frames once, update them in `Refresh`; use the helpers of `Kit.lua` (buttons, text, colours) for every new
  element, so the look stays the same.

## Tests

- Every change of behaviour comes with a test in `tests/test_homestead.py` (or a new `tests/test_*.py`).
- The tests drive the addon through its own functions and screens (`self.open("garden")`, `self.press(...)`,
  `self.ev("lua expression")`); look at the existing ones first.
- Move the clock with `NOW = NOW + seconds` in the Lua state; fix chance with the seed or `KH.Rand`.
