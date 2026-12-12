PRAGMA foreign_keys=ON;
BEGIN TRANSACTION;
CREATE TABLE IF NOT EXISTS "species_table" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "name_key" TEXT NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "spots_table" ("id" TEXT NOT NULL, "name" TEXT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "spot_parts_table" ("id" TEXT NOT NULL, "spot_id" TEXT NOT NULL REFERENCES spots_table (id) ON DELETE CASCADE, "kind" TEXT NOT NULL, "center_latitude" REAL NULL, "center_longitude" REAL NULL, "radius_meters" REAL NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "spot_part_vertices_table" ("id" TEXT NOT NULL, "part_id" TEXT NOT NULL REFERENCES spot_parts_table (id) ON DELETE CASCADE, "position" INTEGER NOT NULL, "latitude" REAL NOT NULL, "longitude" REAL NOT NULL, PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "finds_table" ("id" TEXT NOT NULL, "species_id" TEXT NOT NULL REFERENCES species_table (id), "spot_id" TEXT NULL REFERENCES spots_table (id), "latitude" REAL NULL, "longitude" REAL NULL, "quantity" INTEGER NULL, "uncertain" INTEGER NOT NULL DEFAULT 0 CHECK ("uncertain" IN (0, 1)), "found_at" INTEGER NOT NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
CREATE TABLE IF NOT EXISTS "find_photos_table" ("id" TEXT NOT NULL, "find_id" TEXT NOT NULL REFERENCES finds_table (id) ON DELETE CASCADE, "file_name" TEXT NOT NULL, "latitude" REAL NULL, "longitude" REAL NULL, "taken_at" INTEGER NULL, "created_at" INTEGER NOT NULL DEFAULT (CAST(strftime('%s', CURRENT_TIMESTAMP) AS INTEGER)), PRIMARY KEY ("id"));
INSERT INTO species_table VALUES ('boletus-betulicola', 'Cèpe de Bordeaux', 'cèpe de bordeaux');
INSERT INTO spots_table VALUES ('auto-spot', NULL, 1728898200);
INSERT INTO spot_parts_table VALUES ('auto-part', 'auto-spot', 'area', NULL, NULL, NULL, 1728898200);
INSERT INTO spot_part_vertices_table VALUES
  ('auto-v0', 'auto-part', 0, 48.4, 2.7),
  ('auto-v1', 'auto-part', 1, 48.401, 2.7),
  ('auto-v2', 'auto-part', 2, 48.4, 2.701);
INSERT INTO finds_table VALUES ('catalog-find', 'boletus-betulicola', 'auto-spot', 48.4, 2.7, 3, 1, 1728898200, 1728898260);
INSERT INTO find_photos_table VALUES ('catalog-photo', 'catalog-find', 'v2-complete.jpg', 48.4, 2.7, 1728898200, 1728898260);
PRAGMA user_version=2;
COMMIT;
