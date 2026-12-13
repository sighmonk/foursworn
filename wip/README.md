# Staged work in progress

This folder holds content that is not shipped to players. `.packwizignore` excludes
`/wip/`, so `packwiz refresh` never lists these files in `index.toml` and the
`.mrpack` never contains them.

## What is staged

The unfinished endgame, temporarily disabled for the friends playtest:

- `config/fiw_bosses/bosses/sighmonk_apocalypse_*.json` - the four custom Fiw
  Bosses encounters.
- `config/fiw_bosses/bosses/sighmonk_ender_dragon_reborn.json` - the final fight.
- `config/heracles/quests/bosses/bosses_ritual.json`,
  `bosses_final_dragon.json` and `bosses_final_dragon_repeat.json` - their quests.
- `kubejs/server_scripts/sighmonk_apocalypse.js` and
  `kubejs/startup_scripts/sighmonk_apocalypse_items.js` - the sigils, cores, the
  eye -> sigil and core -> crystal recipes.
- `kubejs/assets/kubejs/` - the lang, models and textures for those items.
- `config/boss_checklist/override/` - the Boss Checklist entry and its text for
  the five custom fights.

The dragon crystal blocks and items are registered by `sighmonk-bosses`, not by
the pack, so they still exist. The pack hides them from recipe viewers and they
have no recipe; a ritual built in creative mode fails to spawn a boss and the mod
reopens the End portal.

## Restoring the content

1. Move the files back to their original paths (the folder mirrors the repository
   root).
2. Delete `/wip/` from `.packwizignore` only if this README should ship; the
   `docs/` entry already keeps the instruction pages out of the pack.
3. Run `.\scripts\validate.ps1` and export both `.mrpack` files.

Keep `docs/bosses.md`, `docs/quests.md` and `docs/progression.md` in sync with the
re-enabled state.
