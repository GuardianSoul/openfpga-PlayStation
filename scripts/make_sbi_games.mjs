// SPDX-License-Identifier: MIT
// Writes worker/sbi_games.js: the games whose votes must say the .sbi was
// added, from docs/libcrypt.txt and docs/games.tsv. Run it after changing either.
//   node scripts/make_sbi_games.mjs [--check]
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const root = path.join(path.dirname(fileURLToPath(import.meta.url)), '..');
// docs/ and worker/ in the public tree, under release/ in the workspace.
const base = [root, path.join(root, 'release')].find((p) => fs.existsSync(path.join(p, 'docs/compat.js')));
const Compat = createRequire(import.meta.url)(path.join(base, 'docs/compat.js'));
const read = (name) => fs.readFileSync(path.join(base, 'docs', name), 'utf8');
const games = Compat.loadGames(read('games.tsv'), read('libcrypt.txt'));
const keys = [...games.byKey.values()].filter((g) => g.sbi).map((g) => g.key).sort();
const text = `// SPDX-License-Identifier: MIT
// Games that need an .sbi file (LibCrypt). Made by scripts/make_sbi_games.mjs.
export const SBI_GAMES = new Set([
${keys.map((k) => `  '${k}',\n`).join('')}]);
`;
const out = path.join(base, 'worker/sbi_games.js');
if (process.argv.includes('--check')) {
  if (fs.readFileSync(out, 'utf8') !== text) { console.error('worker/sbi_games.js is out of date'); process.exit(1); }
} else fs.writeFileSync(out, text);
console.log(`${keys.length} games need an .sbi`);
