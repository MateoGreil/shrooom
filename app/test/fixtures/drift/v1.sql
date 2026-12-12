PRAGMA foreign_keys=ON;
BEGIN TRANSACTION;
CREATE TABLE IF NOT EXISTS "species_table" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "spots_table" ("id" TEXT NOT NULL, "name" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "spot_parts_table" ("id" TEXT NOT NULL, "spot_id" TEXT NOT NULL REFERENCES spots_table (id) ON DELETE CASCADE, "kind" TEXT NOT NULL, "center_latitude" REAL NULL, "center_longitude" REAL NULL, "radius_meters" REAL NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "spot_part_vertices_table" ("id" TEXT NOT NULL, "part_id" TEXT NOT NULL REFERENCES spot_parts_table (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "latitude" REAL NOT NULL, "longitude" REAL NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "finds_table" ("id" TEXT NOT NULL, "species_id" TEXT NOT NULL REFERENCES species_table (id), "spot_id" TEXT NULL REFERENCES spots_table (id), "latitude" REAL NULL, "longitude" REAL NULL, "quantity" INTEGER NULL, "uncertain" INTEGER NOT NULL DEFAULT 0 CHECK ("uncertain" IN (0, 1)), "found_at" INTEGER NOT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "find_photos_table" ("id" TEXT NOT NULL, "find_id" TEXT NOT NULL REFERENCES finds_table (id) ON DELETE CASCADE, "file_name" TEXT NOT NULL, "latitude" REAL NULL, "longitude" REAL NULL, "taken_at" INTEGER NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
INSERT INTO species_table VALUES ('1417add3-4c01-4a6c-919a-2c88a2515891', 'Champignon inconnu', 'champignon inconnu');
INSERT INTO spots_table VALUES
  ('named-spot', 'Sous le chêne', 1728898200),
  ('auto-spot', NULL, 1728898200),
  ('unattached-spot', NULL, 1728898200);
INSERT INTO spot_parts_table VALUES
  ('named-part', 'named-spot', 'area', NULL, NULL, NULL, 1728898200),
  ('auto-part', 'auto-spot', 'area', NULL, NULL, NULL, 1728898200),
  ('unattached-part', 'unattached-spot', 'point', 48.6, 2.7, NULL, 1728898200);
INSERT INTO spot_part_vertices_table VALUES
  ('named-v0', 'named-part', 0, 48.4, 2.7),
  ('named-v1', 'named-part', 1, 48.401, 2.7),
  ('named-v2', 'named-part', 2, 48.4, 2.701),
  ('auto-v0', 'auto-part', 0, 48.5, 2.7),
  ('auto-v1', 'auto-part', 1, 48.501, 2.7),
  ('auto-v2', 'auto-part', 2, 48.5, 2.701);
INSERT INTO finds_table VALUES
  ('named-find', '1417add3-4c01-4a6c-919a-2c88a2515891', 'named-spot', 48.4, 2.7, 1, 0, 1728898200, 1728898200),
  ('auto-find', '1417add3-4c01-4a6c-919a-2c88a2515891', 'auto-spot', 48.5, 2.7, 2, 1, 1728898200, 1728898200);
INSERT INTO find_photos_table VALUES
  ('named-photo', 'named-find', 'v1-named.jpg', NULL, NULL, NULL, 1728898200),
  ('auto-photo', 'auto-find', 'v1-auto.jpg', NULL, NULL, NULL, 1728898200);
PRAGMA user_version=1;
COMMIT;
