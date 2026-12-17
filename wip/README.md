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
  `kubejs/startup_scripts/sighmonk_apocalypse_items.js` - the sigils, cores and
  the four separate apocalypse summon items, plus the eye -> sigil, core ->
  crystal and summon item recipes. Each Fiw Bosses config lists both the sigil and
  the summon item in its `summon` array.
- `kubejs/assets/kubejs/` - the lang, models and textures for those items.
- `config/boss_checklist/override/` - the Boss Checklist entry and its text for
  the five custom fights.

The playtest build keeps the ritual working with the Cataclysm trophy recipes and
a real, tiered Ender Dragon; its files are live in `config/` and `kubejs/`, not
here. `wip/playtest/` holds those playtest variants while playtest mode is
disabled, so the same three quest paths exist in both states.

## Switching states

Use the script instead of moving files by hand:

```powershell
.\scripts\playtest.ps1 -Disable   # put the custom fights back
.\scripts\playtest.ps1 -Enable    # restore the playtest endgame
```

It swaps the WIP originals with the playtest variants, refreshes `index.toml` and
runs `validate.ps1`. After `-Disable`, run `/function endfight:config/setup_config`
once in every existing world so the ordinary dragon returns to 500 health.

Keep `docs/bosses.md`, `docs/quests.md`, `docs/progression.md` and
`docs/playtest.md` in sync with the active state.
