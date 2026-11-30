-- Votes below Playable say what goes wrong: the kinds of problem and where in
-- the game. Run once on the live database before deploying the worker:
--   npx wrangler d1 execute playstation-game-list --remote --file migrations/0001_problems.sql
ALTER TABLE notes ADD COLUMN kinds TEXT NOT NULL DEFAULT '';
ALTER TABLE notes ADD COLUMN scene TEXT NOT NULL DEFAULT '';
