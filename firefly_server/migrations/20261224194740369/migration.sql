BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "firefly_mission" (
    "id" bigserial PRIMARY KEY,
    "code" text NOT NULL,
    "host" text NOT NULL,
    "target" bigint NOT NULL,
    "signalSector" bigint NOT NULL,
    "revision" bigint NOT NULL,
    "expires" timestamp without time zone NOT NULL,
    "state" text NOT NULL
);

-- Indexes
CREATE UNIQUE INDEX "firefly_room_code" ON "firefly_mission" USING btree ("code");
CREATE INDEX "firefly_expiry" ON "firefly_mission" USING btree ("expires");


--
-- MIGRATION VERSION FOR firefly
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('firefly', '20261224194740369', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261224194740369', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();


COMMIT;
