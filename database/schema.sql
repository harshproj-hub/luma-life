CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE TABLE IF NOT EXISTS users(id UUID PRIMARY KEY DEFAULT gen_random_uuid(),name VARCHAR(80) NOT NULL,email VARCHAR(180) NOT NULL UNIQUE,password_hash TEXT NOT NULL,created_at TIMESTAMPTZ NOT NULL DEFAULT NOW());
CREATE TABLE IF NOT EXISTS user_settings(user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,preferences JSONB NOT NULL DEFAULT '{}'::jsonb,updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW());
CREATE TABLE IF NOT EXISTS records(id UUID PRIMARY KEY DEFAULT gen_random_uuid(),user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,type VARCHAR(24) NOT NULL CHECK(type IN('task','habit','journal','goal','routine','sleep','mood','hydration','book','event','reflection','vision','exercise','note','finance')),title VARCHAR(180) NOT NULL,body TEXT,data JSONB NOT NULL DEFAULT '{}'::jsonb,completed BOOLEAN NOT NULL DEFAULT FALSE,occurred_at TIMESTAMPTZ,created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW());
CREATE INDEX IF NOT EXISTS records_user_type_date_idx ON records(user_id,type,occurred_at DESC);

-- Extended modules: calendar, cycle care, sleep analytics, vision board and reminders.
CREATE TABLE IF NOT EXISTS calendar_events (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 title VARCHAR(180) NOT NULL, description TEXT,
 starts_at TIMESTAMPTZ NOT NULL, ends_at TIMESTAMPTZ,
 all_day BOOLEAN NOT NULL DEFAULT FALSE,
 category VARCHAR(32) NOT NULL DEFAULT 'personal',
 color VARCHAR(24), reminder_minutes INTEGER,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS calendar_events_user_date_idx ON calendar_events(user_id, starts_at);

CREATE TABLE IF NOT EXISTS cycle_profiles (
 user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
 tracking_mode VARCHAR(12) NOT NULL DEFAULT 'solo' CHECK(tracking_mode IN ('solo','paired')),
 last_period_start DATE,
 average_cycle_length SMALLINT NOT NULL DEFAULT 28 CHECK(average_cycle_length BETWEEN 18 AND 45),
 average_period_length SMALLINT NOT NULL DEFAULT 5 CHECK(average_period_length BETWEEN 2 AND 10),
 fertility_estimates_enabled BOOLEAN NOT NULL DEFAULT FALSE,
 share_period_dates BOOLEAN NOT NULL DEFAULT FALSE,
 share_symptoms BOOLEAN NOT NULL DEFAULT FALSE,
 share_mood BOOLEAN NOT NULL DEFAULT FALSE,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS cycle_logs (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 log_date DATE NOT NULL,
 flow VARCHAR(16) CHECK(flow IN ('spotting','light','medium','heavy','none')),
 symptoms JSONB NOT NULL DEFAULT '[]'::jsonb,
 mood VARCHAR(40), notes TEXT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 UNIQUE(user_id, log_date)
);
CREATE INDEX IF NOT EXISTS cycle_logs_user_date_idx ON cycle_logs(user_id, log_date DESC);

CREATE TABLE IF NOT EXISTS pair_invites (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 owner_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 invite_code_hash TEXT NOT NULL UNIQUE,
 expires_at TIMESTAMPTZ NOT NULL,
 redeemed_by UUID REFERENCES users(id) ON DELETE SET NULL,
 redeemed_at TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS pair_links (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 user_a UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 user_b UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 status VARCHAR(16) NOT NULL DEFAULT 'pending' CHECK(status IN ('pending','active','revoked')),
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 CHECK(user_a <> user_b),
 UNIQUE(user_a,user_b)
);
CREATE TABLE IF NOT EXISTS pair_share_preferences (
 pair_link_id UUID NOT NULL REFERENCES pair_links(id) ON DELETE CASCADE,
 owner_user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 share_dates BOOLEAN NOT NULL DEFAULT FALSE,
 share_symptoms BOOLEAN NOT NULL DEFAULT FALSE,
 share_mood BOOLEAN NOT NULL DEFAULT FALSE,
 updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 PRIMARY KEY(pair_link_id, owner_user_id)
);

CREATE TABLE IF NOT EXISTS sleep_logs (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 sleep_at TIMESTAMPTZ NOT NULL,
 wake_at TIMESTAMPTZ NOT NULL,
 quality SMALLINT CHECK(quality BETWEEN 1 AND 5),
 interruptions SMALLINT NOT NULL DEFAULT 0,
 notes TEXT,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 CHECK(wake_at > sleep_at)
);
CREATE INDEX IF NOT EXISTS sleep_logs_user_date_idx ON sleep_logs(user_id, sleep_at DESC);

CREATE TABLE IF NOT EXISTS vision_items (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 title VARCHAR(180) NOT NULL,
 description TEXT,
 image_url TEXT,
 target_date DATE,
 category VARCHAR(60),
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
 updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE TABLE IF NOT EXISTS reminders (
 id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
 user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
 title VARCHAR(180) NOT NULL,
 message TEXT,
 remind_at TIMESTAMPTZ NOT NULL,
 channel VARCHAR(16) NOT NULL DEFAULT 'in_app' CHECK(channel IN ('in_app','email','push')),
 quiet_start TIME, quiet_end TIME,
 snoozed_until TIMESTAMPTZ,
 sent_at TIMESTAMPTZ,
 created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
CREATE INDEX IF NOT EXISTS reminders_due_idx ON reminders(remind_at) WHERE sent_at IS NULL;

ALTER TABLE records DROP CONSTRAINT IF EXISTS records_type_check;
ALTER TABLE records ADD CONSTRAINT records_type_check CHECK(type IN('task','habit','journal','goal','routine','sleep','mood','hydration','book','event','reflection','vision','exercise','note','finance'));

-- Google Calendar OAuth credentials are encrypted by the API before storage.
CREATE TABLE IF NOT EXISTS google_calendar_connections (
 user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
 google_email VARCHAR(254),
 encrypted_tokens TEXT NOT NULL,
 scope TEXT,
 updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
ALTER TABLE calendar_events ADD COLUMN IF NOT EXISTS google_event_id TEXT;
CREATE UNIQUE INDEX IF NOT EXISTS calendar_events_google_unique_idx
 ON calendar_events(user_id,google_event_id) WHERE google_event_id IS NOT NULL;
