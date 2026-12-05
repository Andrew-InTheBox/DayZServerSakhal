# Sakhal DayZ server

Run `start_autoMods.bat` from this folder. Use `start_autoMods.bat --update-only` while Sakhal is stopped to sync files and keys without launching. Use `start_autoMods.bat --once` to launch without restarting when DayZ exits. The normal launcher waits for DayZ to exit before restarting.

The default updater copies game files from the stock Steam `DayZServer` install next to this folder and mods from the Steam client's Workshop cache. Steam keeps those sources current. Copy `.env.example.dev` to `.env` for local overrides. SteamCMD mode downloads Workshop items in one session and uses a separate stock server directory for game updates. Both update paths keep `serverDZ.cfg`, the mission, profiles, and persistence outside the vendor file sync.

Folders beginning with `@` load for clients. Folders beginning with `_@` load server-side. Workshop mods are represented in Git by `meta.cpp` stubs. The locally maintained `_@Heatmap` is kept in Git with its payload. Both updater modes skip Heatmap by folder name and Workshop ID, and the launcher still loads it server-side.

The active mission is `mpmissions/dayzOffline.sakhal`, rebuilt from the stock Steam DayZ 1.30 mission. Its `expansion_ce` folder retains the previous Expansion economy files. The mission loads the Expansion loot and attachment XMLs and uses the stock vehicle events. The retained `expansion_events.xml` is a reference for legacy vehicle variants that are absent from the current economy.

Expansion generates its mission settings and `config/ExpansionMod` profile files on first boot. Review the generated `AIPatrolSettings.json` before tuning patrols. Expansion uses `AILocationSettings.json` for roaming destinations and can populate them from Sakhal's named locations. Airborne AI generates its own settings and uses the installed Expansion AI and Admiral's Parachute mods.

The previous configuration is available in Git at `6b4b54c`. The local `_backups/pre-fresh-sakhal-6b4b54c` directory holds the old mission, world persistence, and Expansion profile.

Sakhal and Nasdara both default to port 2302. Configure distinct game and Steam query ports if running them together.
