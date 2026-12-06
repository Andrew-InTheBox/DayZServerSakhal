# Sakhal custom scripts

The organized helpers came from the Nasdara server. Their defaults are relative to the script files and point to this server's `mpmissions/dayzOffline.sakhal` mission and `config` profile. Use the scripts in the category subfolders. The older copies at the top level were retained and may still have their original defaults.

## Vehicle spawn maps

Run these commands from the Sakhal server root.

```powershell
$python = 'C:\Users\andre\venv-dirs\venv-utils\Scripts\python.exe'
& $python custom_scripts/vehicles/plot_vehicle_spawns.py --no-labels
& $python custom_scripts/vehicles/plot_vehicle_spawns.py --no-labels --event VehicleMotorbike
```

The PNGs in [vehicles/output](vehicles/output/) show the mission's configured candidate sites. Actual vehicles occupy a subset of these sites. The plot uses `cfgeventspawns.xml`, `db/events.xml`, and any additional event files registered in `cfgeconomycore.xml`. Add `--land-only` to omit boats and aircraft. Add `--focus-region MIN_X MAX_X MIN_Z MAX_Z` to zoom in.

The background and 15,360 m world bounds come from [Bohemia's Sakhal Central Economy Tool project](https://github.com/BohemiaInteractive/DayZ-Central-Economy/tree/master/CETool/Sakhal).

| Active event | Nominal | Min | Max | Candidate sites |
| --- | ---: | ---: | ---: | ---: |
| Boat | 14 | 11 | 14 | 63 |
| Civilian sedan | 4 | 2 | 5 | 27 |
| Hatchback 02 | 4 | 2 | 5 | 60 |
| Military boat | 8 | 6 | 8 | 34 |
| Motorbike | 12 | 5 | 11 | 70 |
| Offroad hatchback | 4 | 2 | 5 | 35 |
| Sedan 02 | 4 | 2 | 5 | 47 |
| Truck 01 | 4 | 2 | 5 | 25 |

All eight event definitions and their candidate sites match the local Bohemia mission reference. The vanilla motorbike event selects the blue Jana 50 (`Motorbike_01_Blue`) and red Bitrak 682 (`Motorbike_02_Red`). Its nominal of 12 and max of 11 are also present in that reference. Both bike classes have spawnable entries with wheel attachments. Ten of the Bitrak shield loot entries differ from the reference in lifetime, category, or usage. The bike event and its attachments have the same configuration as the reference.

`expansion_ce/expansion_events.xml` is present on disk. The mission registers the Expansion loot and spawnable attachment files in `cfgeconomycore.xml`, so the Expansion hatchback and truck event definitions in that extra file are dormant. The December 5 startup log shows `VehicleMotorbike` initialized as active on server build 1.30.164423.89. The same log records a skeleton animation load error from `@A-Beautiful-Motorbike-Passenger`. Live bike counts and passenger behavior were outside the configuration review.

The read-only vehicle checks in `loot_types/` report missing definitions and compare loot counts against inherited tuning rules. A vehicle's zero nominal or minimum in `types.xml` is expected for these event-spawned classes. The event holds their population settings.

## Other helpers

- `ai_patrols/`, `animals/`, `player_spawns/`, and `roamers/` use the shared Sakhal map. Run `ai_patrols/plot_ai_patrols.py --html` to generate the offline patrol explorer.
- `loadouts/` works from the Expansion profile. `loot_types/` contains reports and one-off loot editing recipes. `maintenance/` contains XML validators and a territory editor.
- `market/`, `quests/`, and several loot recipes require inputs absent here. These include Expansion Market and Quests data, SNAFU and MMG (ATACS) definitions, and RF helicopter definitions. The AI location builder needs `docs/ai-locations-input.txt` and `docs/ai-locations-no-go-inputs.txt`.
- The bundled `ai_patrols/add_roamers.txt` is a Livonia example. `add_roaming_patrols.py` takes an explicit `--roamers` file with Sakhal locations. The territory editor takes an explicit `--circle X Z RADIUS` and `--multiplier`.
