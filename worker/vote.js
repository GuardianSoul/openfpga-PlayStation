// SPDX-License-Identifier: MIT
// Vote service for the game list (docs/compatibility.html): a Cloudflare
// Worker with a D1 database (schema.sql). Anyone can vote how a game runs on a
// released core version, without an account. Each network address has one
// vote per game and version (a newer vote replaces it) and a few dozen votes
// an hour. Addresses are kept only as a salted hash.
//
//   GET  /versions -> { "versions": ["0.5.6", ...] }   (released, newest first)
//   GET  /votes -> { "<game>|<version>": { "<status>": count } }
//   GET  /latest -> { "<game>|<version>": <newest vote's time, ms> }
//   GET  /mine  -> { "<game>|<version>": "<status>" }   (this address's votes)
//   POST /vote  <- { game, version, status, problem }    (status "" withdraws it)
//   GET  /notes -> { "<game>|<version>": [{ status, how, place, sbi, kinds, scene, text, at }] }   (newest first)
//   GET  /mynotes -> { "<game>|<version>": { how, place, sbi, kinds, scene, text } }   (this address's notes)
//   POST /note  <- { game, version, how, place, sbi, kinds, scene, text }   (on your own vote; all empty removes it)
//
// A note says how the game was started (HOWS), where it was played (PLACES)
// and what goes wrong: the kinds of problem (KINDS), where in the game (scene)
// and, in up to 280 characters, what happens. Links aren't taken.
// A vote below Playable must say what goes wrong: problem = { kinds, scene,
// text, how, place } comes with it and is kept as its note (EXPLAINED).
// A vote on a game that needs an .sbi file (LibCrypt, SBI_GAMES) must say
// it was added: problem.sbi = "yes", with any status. Without the file the game
// can't run right, so "no" is refused.
// Votes from before these rules keep counting.
// To remove an unwanted note:
//   npx wrangler d1 execute playstation-game-list --remote --command "DELETE FROM notes WHERE text LIKE '%...%'"
//
// Settings: secret SALT (any long random text).

import { SBI_GAMES } from './sbi_games.js';   // made by scripts/make_sbi_games.mjs

const ORIGIN = 'https://guardiansoul.github.io';
const REPO = 'GuardianSoul/openfpga-PlayStation';
const STATUSES = ['Playable', 'Minor issues', 'Major issues', 'Boots', "Doesn't boot"];
const HOURLY_LIMIT = 30;   // votes per address per hour
const GAME = /^[a-z0-9]{1,100}\|(USA|Europe|Japan|Other)$/;
const HOWS = ['json', 'cue', 'other'];   // game file (.json), the .cue itself, anything else
const PLACES = ['handheld', 'dock', 'both'];
const NOTE_LENGTH = 280;
const SCENE_LENGTH = 120;
const KINDS = ['graphics', 'slowdown', 'audio', 'crash', 'save', 'controls', 'boot', 'other'];
// What a vote with each status must say: Boots, how far the game was played and what was seen;
// the others below Playable also the kind of problem.
const EXPLAINED = { 'Minor issues': ['kinds', 'scene', 'text'], 'Major issues': ['kinds', 'scene', 'text'],
                    "Doesn't boot": ['kinds', 'scene', 'text'], 'Boots': ['scene', 'text'] };
const MIN_TEXT = 10;
const NOTES_SHOWN = 20;   // per game and version
const LINK = /https?:|www\.|\b[a-z0-9-]+\.(com|net|org|io|gg|ru|cn|xyz|ly|me|co|tk|info|biz|link|click|top)\b/i;

const cors = { 'Access-Control-Allow-Origin': ORIGIN, 'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
               'Access-Control-Allow-Headers': 'Content-Type' };
const answer = (body, status = 200, extra = {}) =>
  new Response(JSON.stringify(body), { status, headers: { ...cors, 'Content-Type': 'application/json', ...extra } });

// One voter per network address, kept only as a salted hash.
async function voterOf(request, env) {
  const address = request.headers.get('CF-Connecting-IP') || '';
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(`${env.SALT || ''}|${address}`));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
}

// Published core versions, from the releases feed (GitHub's API often turns
// away Cloudflare's shared addresses), checked at most every ten minutes, or
// every half minute while someone votes on a version the list doesn't have
// yet, so a new release takes votes right away.
// If GitHub can't be reached, any plain version number is taken, so votes
// don't stop; the page itself only counts released versions.
let released = { at: 0, versions: null };
const VERSION = /^\d+\.\d+(\.\d+)?$/;
async function releasedVersions(fetchImpl, wanted = '') {
  const age = Date.now() - released.at;
  const missing = released.versions && VERSION.test(wanted) && !released.versions.has(wanted);
  if (age < (missing ? 30000 : released.versions ? 600000 : 60000)) return released.versions;
  let versions = null;
  try {
    const response = await fetchImpl(`https://github.com/${REPO}/releases.atom`, { headers: { 'User-Agent': 'playstation-game-list' } });
    if (response.ok) {
      const tags = [...(await response.text()).matchAll(/\/releases\/tag\/v?([0-9][0-9.]*)"/g)].map((m) => m[1]);
      if (tags.length) versions = new Set(tags);
    }
  } catch (e) { /* keep the last list */ }
  released = { at: Date.now(), versions: versions || released.versions };
  return released.versions;
}

async function isReleased(version, fetchImpl) {
  const versions = await releasedVersions(fetchImpl, version);
  return versions ? versions.has(version) : VERSION.test(version);
}

// The page takes its version list from here too, so it always offers the
// version votes are checked against.
const newestFirst = (a, b) => {
  const x = a.split('.').map(Number), y = b.split('.').map(Number);
  for (let i = 0; i < Math.max(x.length, y.length); i++) if ((x[i] || 0) !== (y[i] || 0)) return (y[i] || 0) - (x[i] || 0);
  return 0;
};
async function versionList(fetchImpl) {
  return { versions: [...((await releasedVersions(fetchImpl)) || [])].filter((v) => VERSION.test(v)).sort(newestFirst) };
}

// Every vote counts, including votes below Playable from before they had to
// say what goes wrong (2026-11-30: they are still valuable).
async function tallies(env) {
  const { results } = await env.DB.prepare(
    'SELECT game, version, status, COUNT(*) AS n FROM votes GROUP BY game, version, status').all();
  const out = {};
  for (const row of results) (out[`${row.game}|${row.version}`] ||= {})[row.status] = row.n;
  return out;
}

// When each game last got a vote on each version, so the page can list the newest first.
async function latest(env) {
  const { results } = await env.DB.prepare('SELECT game, version, MAX(at) AS at FROM votes GROUP BY game, version').all();
  return Object.fromEntries(results.map((row) => [`${row.game}|${row.version}`, row.at]));
}

async function mine(voter, env) {
  const { results } = await env.DB.prepare('SELECT game, version, status FROM votes WHERE voter = ?').bind(voter).all();
  return Object.fromEntries(results.map((row) => [`${row.game}|${row.version}`, row.status]));
}

// Everyone's notes, newest first, with the status of the vote they belong to.
async function notes(env) {
  const { results } = await env.DB.prepare(
    'SELECT n.game, n.version, v.status, n.how, n.place, n.sbi, n.kinds, n.scene, n.text, n.at FROM notes n JOIN votes v ' +
    'ON v.voter = n.voter AND v.game = n.game AND v.version = n.version ORDER BY n.at DESC').all();
  const out = {};
  for (const row of results) {
    const list = (out[`${row.game}|${row.version}`] ||= []);
    if (list.length < NOTES_SHOWN) list.push({ status: row.status, how: row.how, place: row.place, sbi: row.sbi, kinds: kindList(row.kinds),
                                               scene: row.scene, text: row.text, at: row.at });
  }
  return out;
}

const kindList = (text) => String(text || '').split(',').filter(Boolean);

// A note's fields from a request body; error says what's wrong with them.
// The .sbi answer is kept only for the games that need the file.
function noteOf(body, game) {
  const how = String(body.how ?? ''), place = String(body.place ?? '');
  const sbi = SBI_GAMES.has(game) ? String(body.sbi ?? '') : '';
  const kinds = [...new Set((Array.isArray(body.kinds) ? body.kinds : []).map(String))];
  const scene = String(body.scene ?? '').replace(/\s+/g, ' ').trim();
  const text = String(body.text ?? '').replace(/\s+/g, ' ').trim();
  let error = '';
  if (how && !HOWS.includes(how)) error = 'unknown way of starting the game';
  else if (place && !PLACES.includes(place)) error = 'unknown place';
  else if (sbi && !['yes', 'no'].includes(sbi)) error = 'unknown .sbi answer';
  else if (kinds.some((k) => !KINDS.includes(k))) error = 'unknown kind of problem';
  else if (text.length > NOTE_LENGTH) error = `Keep it under ${NOTE_LENGTH} characters.`;
  else if (scene.length > SCENE_LENGTH) error = `Keep where it happens under ${SCENE_LENGTH} characters.`;
  else if (LINK.test(text) || LINK.test(scene)) error = 'Links aren’t allowed.';
  return { how, place, sbi, kinds, scene, text, error };
}

// What a vote with this status still has to say, or ''.
function missing(status, n, game) {
  const need = EXPLAINED[status] || [];
  if (SBI_GAMES.has(game) && n.sbi === 'no') return 'This game needs its .sbi file. Add it to the game first, then vote.';
  if (SBI_GAMES.has(game) && !n.sbi) return 'Say if you added the .sbi file.';
  if (need.includes('kinds') && !n.kinds.length) return 'Pick what goes wrong.';
  if (need.includes('scene') && !n.scene) return 'Say where in the game it happens.';
  if (need.includes('text') && n.text.length < MIN_TEXT) return 'Say what you see or hear.';
  return '';
}

async function saveNote(voter, game, version, n, now, env) {
  await env.DB.prepare('INSERT INTO notes (voter, game, version, how, place, sbi, kinds, scene, text, at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?) ' +
    'ON CONFLICT (voter, game, version) DO UPDATE SET how = excluded.how, place = excluded.place, sbi = excluded.sbi, kinds = excluded.kinds, ' +
    'scene = excluded.scene, text = excluded.text, at = excluded.at')
    .bind(voter, game, version, n.how, n.place, n.sbi, n.kinds.join(','), n.scene, n.text, now).run();
}

async function myNotes(voter, env) {
  const { results } = await env.DB.prepare('SELECT game, version, how, place, sbi, kinds, scene, text FROM notes WHERE voter = ?').bind(voter).all();
  return Object.fromEntries(results.map((row) => [`${row.game}|${row.version}`,
    { how: row.how, place: row.place, sbi: row.sbi, kinds: kindList(row.kinds), scene: row.scene, text: row.text }]));
}

async function note(request, voter, env) {
  let body;
  try { body = await request.json(); } catch (e) { return answer({ error: 'bad request' }, 400); }
  const game = String(body.game || ''), version = String(body.version || '');
  if (!GAME.test(game)) return answer({ error: 'unknown game' }, 400);
  const n = noteOf(body, game);
  if (n.error) return answer({ error: n.error }, 400);
  const own = await env.DB.prepare('SELECT status FROM votes WHERE voter = ? AND game = ? AND version = ?')
    .bind(voter, game, version).first();
  if (!own) return answer({ error: 'Vote first, then add a note.' }, 400);
  // A vote below Playable keeps saying what goes wrong.
  const gap = missing(own.status, n, game);
  if (gap) return answer({ error: gap }, 400);
  const now = Date.now();
  const recent = await env.DB.prepare('SELECT COUNT(*) AS n FROM notes WHERE voter = ? AND at > ?')
    .bind(voter, now - 3600000).first();
  if (recent && recent.n >= HOURLY_LIMIT) return answer({ error: 'Too many notes in an hour; try again later.' }, 429);
  if (n.how || n.place || n.sbi || n.kinds.length || n.scene || n.text) await saveNote(voter, game, version, n, now, env);
  else await env.DB.prepare('DELETE FROM notes WHERE voter = ? AND game = ? AND version = ?').bind(voter, game, version).run();
  return answer({ ok: true });
}

async function vote(request, voter, env, fetchImpl) {
  let body;
  try { body = await request.json(); } catch (e) { return answer({ error: 'bad request' }, 400); }
  const game = String(body.game || ''), version = String(body.version || ''), status = String(body.status ?? '');
  if (!GAME.test(game)) return answer({ error: 'unknown game' }, 400);
  if (!(await isReleased(version, fetchImpl))) return answer({ error: `core ${version} isn't a released version` }, 400);
  if (status && !STATUSES.includes(status)) return answer({ error: 'unknown status' }, 400);
  // Below Playable, the vote says what goes wrong, where and what happens.
  const n = body.problem ? noteOf(body.problem, game) : null;
  if (n?.error) return answer({ error: n.error }, 400);
  const gap = status && missing(status, n || noteOf({}, game), game);
  if (gap) return answer({ error: gap }, 400);
  const now = Date.now();
  const recent = await env.DB.prepare('SELECT COUNT(*) AS n FROM votes WHERE voter = ? AND at > ?')
    .bind(voter, now - 3600000).first();
  if (recent && recent.n >= HOURLY_LIMIT) return answer({ error: 'Too many votes in an hour; try again later.' }, 429);
  if (status) {
    await env.DB.prepare('INSERT INTO votes (voter, game, version, status, at) VALUES (?, ?, ?, ?, ?) ' +
      'ON CONFLICT (voter, game, version) DO UPDATE SET status = excluded.status, at = excluded.at')
      .bind(voter, game, version, status, now).run();
    if (n && (n.how || n.place || n.sbi || n.kinds.length || n.scene || n.text)) await saveNote(voter, game, version, n, now, env);
  } else {
    await env.DB.prepare('DELETE FROM votes WHERE voter = ? AND game = ? AND version = ?').bind(voter, game, version).run();
    await env.DB.prepare('DELETE FROM notes WHERE voter = ? AND game = ? AND version = ?').bind(voter, game, version).run();
  }
  return answer({ ok: true });
}

export default {
  async fetch(request, env, ctx, fetchImpl = fetch) {
    const url = new URL(request.url);
    if (request.method === 'OPTIONS') return new Response(null, { headers: cors });
    if (request.method === 'GET' && ['/votes', '/latest', '/notes'].includes(url.pathname)) {
      // Counted at most every 30 seconds, to stay well inside the free plan's database reads.
      const cache = globalThis.caches?.default, key = new Request(url.toString());
      const hit = cache && await cache.match(key);
      if (hit) return hit;
      const body = await { '/votes': tallies, '/latest': latest, '/notes': notes }[url.pathname](env);
      const fresh = answer(body, 200, { 'Cache-Control': 'public, max-age=30' });
      if (cache) ctx.waitUntil(cache.put(key, fresh.clone()));
      return fresh;
    }
    if (request.method === 'GET' && url.pathname === '/versions') {
      return answer(await versionList(fetchImpl), 200, { 'Cache-Control': 'public, max-age=60' });
    }
    if (request.method === 'GET' && url.pathname === '/mine') {
      return answer(await mine(await voterOf(request, env), env), 200, { 'Cache-Control': 'no-store' });
    }
    if (request.method === 'GET' && url.pathname === '/mynotes') {
      return answer(await myNotes(await voterOf(request, env), env), 200, { 'Cache-Control': 'no-store' });
    }
    if (request.method === 'POST' && (url.pathname === '/vote' || url.pathname === '/note')) {
      const voter = await voterOf(request, env);
      const response = url.pathname === '/vote' ? await vote(request, voter, env, fetchImpl) : await note(request, voter, env);
      // A new vote shows at once: drop the saved counts so the next load counts again.
      const cache = globalThis.caches?.default;
      if (cache && response.ok) {
        for (const path of ['/votes', '/latest', '/notes']) await cache.delete(new Request(new URL(path, url).toString()));
      }
      return response;
    }
    return answer({ error: 'not found' }, 404);
  },
};
