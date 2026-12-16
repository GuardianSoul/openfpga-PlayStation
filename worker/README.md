# Game list votes

The vote service behind the game list page: a Cloudflare Worker with a D1
database, both on Cloudflare's free plan. Voting needs no account.

```
npx wrangler d1 create playstation-game-list      # put the id in wrangler.toml
npx wrangler d1 execute playstation-game-list --remote --file schema.sql
npx wrangler secret put SALT                      # any long random text
npx wrangler deploy
```

Then set `VOTES` in `docs/compat.js` to the worker's address.

## Votes below Playable say what goes wrong (migration)

A vote of Minor issues, Major issues or Doesn't boot must come with the kinds
of problem, where in the game and what happens (Boots: how far and what was
seen); the worker refuses it otherwise. Votes from before keep counting,
described or not. The notes table gains two columns. Run the migration first, then deploy, then publish the page:

```
npx wrangler d1 execute playstation-game-list --remote --file migrations/0001_problems.sql
npx wrangler deploy
```

## Votes on LibCrypt games say the .sbi was added (migration)

`docs/libcrypt.txt` lists the discs that need an `.sbi` file. A vote on one of
those games must say it was added ("No" is refused); votes from before keep counting. After
changing that list or `docs/games.tsv`, run `node scripts/make_sbi_games.mjs`
and deploy again. Migration first, then deploy, then publish the page:

```
npx wrangler d1 execute playstation-game-list --remote --file migrations/0002_sbi.sql
npx wrangler deploy
```

`node tests/compat_serve.mjs` serves the page with this worker on an
in-memory database to try it locally first.
