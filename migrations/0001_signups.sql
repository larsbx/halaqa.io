-- One row per person per list, so each choice is confirmed and withdrawn separately.
CREATE TABLE IF NOT EXISTS signups (
  email        TEXT    NOT NULL,
  list         TEXT    NOT NULL CHECK (list IN ('waitlist', 'newsletter')),
  token        TEXT    NOT NULL,
  requested_at INTEGER NOT NULL,
  confirmed_at INTEGER,
  PRIMARY KEY (email, list)
) STRICT;
CREATE INDEX IF NOT EXISTS signups_token ON signups (token);
