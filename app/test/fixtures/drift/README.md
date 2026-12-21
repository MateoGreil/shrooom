# Historical Drift upgrade fixtures

| Fixture | Historical `AppDatabase` source |
| --- | --- |
| `v1.sql` | `v1.0.0` (`762f0bd120a9b70c1571eeb952c1908157018636`) |
| `v2.sql` | First catalogue integration (`47860809613986218f645dd8205019d82158b390`) |
| `v3.sql` | Catalogue favorites (`aa45581`) |

The `CREATE TABLE` statements come from SQLite's `.dump` of a fresh file created by the `AppDatabase.forTesting(NativeDatabase(file))` at each pinned revision. To recheck them, trigger database creation with `customSelect('PRAGMA user_version').getSingle()`, then run `sqlite3 <file> .dump`. The v1 and v2 schemas are identical: v2 changed which species IDs the app writes, not the table definitions. V3 adds catalogue favorites. Each snapshot adds the historical `PRAGMA user_version` and deterministic example rows. The test restores it with SQLite before the current Drift entry point reads the version and runs its migrations; no current Drift schema or repository is used to create the historical rows.

## Cleanup contract

- The v1-only cutover removes legacy species, finds and their photo rows because the old user-entered names and IDs do not map reliably to catalogue IDs. It removes the unnamed spots attached to those finds and their geometry, but preserves named spots and unattached spots.
- A v2 upgrade only adds favourites. Complete catalogue-era finds, their spot geometry and their photo rows and files must survive both the v2 upgrade and every later open. Names may later be refreshed by stable ID without changing those links.
- A v4 upgrade assigns each spot its species. A mixed-species spot is split into one spot per species, with its name and geometry copied to each clone and every find kept attached to its species. Spots without finds are preserved without a species, and the first overlapping harvest claims one. The composite foreign key then rejects any find whose species differs from its spot.
- Startup discards temporary draft files. After migrations, the database's committed photo references determine which permanent files to keep. A file already promoted when a find transaction was interrupted before commit has no committed photo row and is removed at the next open. A complete find's referenced file is kept; cleanup does not delete rows or try to reconstruct missing files.
