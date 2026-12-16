# Sakhal server setup

This server was cloned from the Nasdara server. The active mission is
`mpmissions/dayzOffline.sakhal`, based on Bohemia's Sakhal mission.

The active profile is `config/`. Check all inherited coordinates, patrols,
traders, events, and quest locations against Sakhal before using them.

The launcher is `start_autoMods.bat`, and `serverDZ.cfg` loads
`dayzOffline.sakhal`. The launcher loads root-level `@*` directories as
client mods and `_@*` directories as server-side mods.

The official vanilla source is:
`C:\Users\andre\OneDrive\Documents\DayZ Official Mission Files\bohemia_repo_official\DayZ-Central-Economy\dayzOffline.sakhal`

We use the core components of the **DayZ Expansion** mod:

- Docs: https://github.com/salutesh/DayZ-Expansion-Scripts/wiki

General DayZ modding info: https://github.com/StarDZ-Team/DayZ-Modding-Wiki/tree/main

## Key File Locations

| Purpose | Path |
|---|---|
| AI/bot patrol settings | `mpmissions\dayzOffline.sakhal\expansion\settings\AIPatrolSettings.json` |
| Global AI settings | `config\ExpansionMod\Settings\AISettings.json` |
| AI death loot drops | `config\ExpansionMod\AI\LootDrops\*.json` |
| Patrol loadouts | `config\ExpansionMod\Loadouts\*.json` |

## Working with Large Config Files

Many XML/JSON config files are 3000+ lines. Don't read them in full — instead:

- Search for relevant sections, or
- Write a Python script to analyze/edit their contents

**Python venv:** always use `C:\Users\andre\venv-dirs\venv-utils` for scripts. Install additional packages into it as needed.

## economy.xml Reference

Each category controls a different part of the loot/spawn economy:

| Category | Meaning |
|---|---|
| `dynamic` | Loot from `types.xml` (tents, containers, etc.) |
| `animals` | Bears, wolves, etc. |
| `zombies` | Infected |
| `vehicles` | Cars (wrecks, bonfires, containers, DE) |
| `randoms` | Dynamic events (e.g. helicopter crashes) |
| `custom` | Map group positions, init, territories |
| `building` | Building doors on the map |
| `player` | Player persistence |

Each category has four flags (`1` = on, `0` = off):

- `init` — initial load-up
- `load` — object spawns
- `respawn` — respawning
- `save` — save to persistence files

**Values in `mpmissions/dayzOffline.sakhal/db/economy.xml`:**

```xml
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<economy>
    <dynamic init="1" load="1" respawn="1" save="1"/>
    <animals init="1" load="0" respawn="1" save="0"/>
    <zombies init="1" load="0" respawn="1" save="0"/>
    <vehicles init="1" load="1" respawn="1" save="1"/>
    <randoms init="0" load="0" respawn="1" save="0"/>
    <custom init="0" load="0" respawn="0" save="0"/>
    <building init="1" load="1" respawn="0" save="1"/>
    <player init="1" load="1" respawn="1" save="1"/>
</economy>
```

### Resetting Loot State (Soft Wipe)

Use this to reset loot state without a full wipe (source: [Discord](https://discord.com/channels/523890175563137034/1062856027810304130)):

1. Stop the server.
2. Set `dynamic`'s `init` and `load` to `0`.
3. Start the server, then stop it again.
4. Set `dynamic`'s `init` and `load` back to `1`.
5. Start the server and give it time — loot should regenerate correctly.

Note: this won't fix custom buildings where the map itself has been updated.
