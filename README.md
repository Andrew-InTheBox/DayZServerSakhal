# Sakhal DayZ server

Run `start_autoMods.bat` from this folder. Use `start_autoMods.bat --update-only` while Sakhal is stopped to sync files and keys without launching. Use `start_autoMods.bat --once` to launch without restarting when DayZ exits. The normal launcher waits for DayZ to exit before restarting.

The default updater copies game files from the stock Steam `DayZServer` install next to this folder and mods from the Steam client's Workshop cache. Steam keeps those sources current. Copy `.env.example.dev` to `.env` for local overrides. SteamCMD mode downloads Workshop items in one session and uses a separate stock server directory for game updates. Both update paths keep `serverDZ.cfg`, the mission, profiles, and persistence outside the vendor file sync.

Folders beginning with `@` load for clients. Folders beginning with `_@` load server-side. Workshop mods are represented in Git by `meta.cpp` stubs. The locally maintained `_@Heatmap` is kept in Git with its payload. Both updater modes skip Heatmap by folder name and Workshop ID, and the launcher still loads it server-side.

The active mission is `mpmissions/dayzOffline.sakhal`, rebuilt from the stock Steam DayZ 1.30 mission. Its `expansion_ce` folder retains the previous Expansion economy files. The mission loads the Expansion loot and attachment XMLs and uses the stock vehicle events. The retained `expansion_events.xml` is a reference for legacy vehicle variants that are absent from the current economy.

Expansion generates its mission settings and `config/ExpansionMod` profile files on first boot. Review the generated `AIPatrolSettings.json` before tuning patrols. Expansion uses `AILocationSettings.json` for roaming destinations and can populate them from Sakhal's named locations. Airborne AI generates its own settings and uses the installed Expansion AI and Admiral's Parachute mods.

The active Expansion patrols use Nasdara's tuning for Sakhal's roaming routes, Mi-8 crash, and two police sedan wreck variants. The Spatial AI addon remains installed and defaults to disabled. Set `ENABLE_SPATIAL_AI=1` in `.env` to load it again. Airborne AI uses its own settings.

The previous configuration is available in Git at `6b4b54c`. The local `_backups/pre-fresh-sakhal-6b4b54c` directory holds the old mission, world persistence, and Expansion profile.

Sakhal and Nasdara both default to port 2302. Configure distinct game and Steam query ports if running them together.

## PermissionsFramework admins

Manage shared admin assignments in `config/PermissionsFramework/admin-roster.json`. Use the player profile filename without `.json` as the identifier. `Grant` adds the `admin` role. To remove a managed admin, move their identifier from `Grant` to `Revoke`. Players absent from both lists keep their current roles.

The launcher applies the roster before starting DayZ and during `--update-only`. If production uses another launcher, run `powershell.exe -NoProfile -File .\sync_permissions_admins.ps1` while DayZ is stopped. Pass `-Players` if the host uses a different profile location. Player profiles and direct permission overrides stay local. The sync preserves other player fields and roles.

## Updating an existing server

Run `git fetch origin` and review `git status --short --branch` and `git diff --name-status HEAD origin/master`. Stop the server and its restart launcher before backing up the active mission and its `storage_*` directories, the active profile, `serverDZ.cfg`, `.env`, and the ban and whitelist files. Save the backup outside the checkout.

This migration removes previously tracked runtime and host-owned files from Git. The first pull can remove those files from the checkout. Preserve and restore the host's `ban.txt`, `whitelist.txt`, `config/Users/`, `config/CommunityOnlineTools/Webhooks.json`, and the `Permissions/` and `Players/` directories under `config/PermissionsFramework/`. DayZ can regenerate `config/DataCache/`. Preserve local edits to the host's `serverDZ.cfg`. Keep the updated shared role definitions, Expansion `AISettings.json`, patrol settings, and loot-drop definitions when restoring host data.

Resolve local changes that overlap incoming files, then run `git pull --ff-only`. Restore the host files before running `start_autoMods.bat --update-only`. Check the server and Workshop sources in the host's `.env` before launching. The tracked `serverDZ.cfg` provides a baseline for new installs. Existing servers should keep their own instance settings and passwords.
