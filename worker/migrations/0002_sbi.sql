-- Votes on games that need an .sbi file say it was added. Run once on the
-- live database before deploying the worker:
--   npx wrangler d1 execute playstation-game-list --remote --file migrations/0002_sbi.sql
ALTER TABLE notes ADD COLUMN sbi TEXT NOT NULL DEFAULT '';
