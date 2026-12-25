BEGIN;

--
-- ACTION CREATE TABLE
--
CREATE TABLE "firefly_claude_spend" (
    "id" bigserial PRIMARY KEY,
    "missionId" bigint NOT NULL,
    "bookedAt" timestamp without time zone NOT NULL,
    "sonnet" boolean NOT NULL
);


--
-- MIGRATION VERSION FOR firefly
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('firefly', '20261225064700467', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261225064700467', "timestamp" = now();

--
-- MIGRATION VERSION FOR serverpod
--
INSERT INTO "serverpod_migrations" ("module", "version", "timestamp")
    VALUES ('serverpod', '20261016112037532', now())
    ON CONFLICT ("module")
    DO UPDATE SET "version" = '20261016112037532', "timestamp" = now();


COMMIT;
