-- One row per voter (a salted hash of the network address), game and core version.
CREATE TABLE IF NOT EXISTS votes (
  voter TEXT NOT NULL,
  game TEXT NOT NULL,
  version TEXT NOT NULL,
  status TEXT NOT NULL,
  at INTEGER NOT NULL,
  PRIMARY KEY (voter, game, version)
);
CREATE INDEX IF NOT EXISTS votes_by_time ON votes (voter, at);

-- What a voter adds to their vote: how they started the game, where they
-- played it (handheld or Dock), if they added the .sbi file ("yes",
-- only for games that need one) and, below Playable, what goes wrong: kinds
-- (comma-separated), scene (where in the game) and text. Removed with the vote.
-- An existing database gets kinds and scene from migrations/0001_problems.sql
-- and sbi from migrations/0002_sbi.sql.
CREATE TABLE IF NOT EXISTS notes (
  voter TEXT NOT NULL,
  game TEXT NOT NULL,
  version TEXT NOT NULL,
  how TEXT NOT NULL,
  place TEXT NOT NULL,
  sbi TEXT NOT NULL DEFAULT '',
  kinds TEXT NOT NULL DEFAULT '',
  scene TEXT NOT NULL DEFAULT '',
  text TEXT NOT NULL,
  at INTEGER NOT NULL,
  PRIMARY KEY (voter, game, version)
);
CREATE INDEX IF NOT EXISTS notes_by_time ON notes (voter, at);
