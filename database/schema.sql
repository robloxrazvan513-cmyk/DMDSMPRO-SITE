CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE TABLE IF NOT EXISTS discord_users (
 discord_id TEXT PRIMARY KEY, username TEXT NOT NULL, global_name TEXT, avatar TEXT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE TABLE IF NOT EXISTS listings (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 owner_discord_id TEXT NOT NULL REFERENCES discord_users(discord_id),
 name VARCHAR(70) NOT NULL, host VARCHAR(253) NOT NULL,
 port INTEGER NOT NULL CHECK(port BETWEEN 1 AND 65535),
 edition TEXT NOT NULL CHECK(edition IN ('java','bedrock')),
 website TEXT, description VARCHAR(700) NOT NULL,
 status TEXT NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','rejected','suspended','offline')),
 online BOOLEAN NOT NULL DEFAULT false, players_online INTEGER, players_max INTEGER, version TEXT,
 discord_thread_id TEXT UNIQUE, last_checked_at TIMESTAMPTZ, offline_since TIMESTAMPTZ,
 moderation_note TEXT, created_at TIMESTAMPTZ NOT NULL DEFAULT now(), updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS listings_one_live_endpoint ON listings(lower(host),port)
 WHERE status IN ('pending','active','offline');
CREATE INDEX IF NOT EXISTS listings_public_idx ON listings(status,online,created_at DESC);
CREATE TABLE IF NOT EXISTS moderation_log (
 id BIGSERIAL PRIMARY KEY, listing_id UUID REFERENCES listings(id) ON DELETE SET NULL,
 moderator_discord_id TEXT NOT NULL, action TEXT NOT NULL, note TEXT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
