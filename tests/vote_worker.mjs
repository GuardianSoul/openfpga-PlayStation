// SPDX-License-Identifier: MIT
// Runs the game list's vote service (worker/vote.js) against an in-memory
// SQLite stand-in for Cloudflare D1 and prints what each step answered.
//   node tests/vote_worker.mjs
import { DatabaseSync } from 'node:sqlite';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
// worker/ in the public tree, release/worker/ in the workspace.
const dir = ['../worker', '../release/worker'].map((p) => path.join(here, p)).find((p) => fs.existsSync(path.join(p, 'vote.js')));
const worker = (await import(pathToFileURL(path.join(dir, 'vote.js')))).default;

const sqlite = new DatabaseSync(':memory:');
sqlite.exec(fs.readFileSync(path.join(dir, 'schema.sql'), 'utf8'));
const statement = (sql, args = []) => ({
  bind: (...values) => statement(sql, values),
  all: async () => ({ results: sqlite.prepare(sql).all(...args) }),
  first: async () => sqlite.prepare(sql).get(...args) ?? null,
  run: async () => sqlite.prepare(sql).run(...args),
});
const env = { DB: { prepare: (sql) => statement(sql) }, SALT: 'test' };
const ctx = { waitUntil() {} };
// GitHub's releases feed, as the worker reads it.
const tags = ['v0.5.3', 'v0.5.2'];
const feed = () => tags.map((t) => `<link rel="alternate" type="text/html" href="https://github.com/GuardianSoul/openfpga-PlayStation/releases/tag/${t}"/>`).join('\n');
let githubDown = false;
const releases = async () => (githubDown ? new Response('', { status: 503 }) : new Response(`<feed>${feed()}</feed>`));

async function call(method, route, ip, body) {
  const request = new Request(`https://votes.example${route}`, {
    method, headers: { 'CF-Connecting-IP': ip || '', 'Content-Type': 'application/json' },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const response = await worker.fetch(request, env, ctx, releases);
  return { status: response.status, cors: response.headers.get('Access-Control-Allow-Origin'),
           body: method === 'OPTIONS' ? null : await response.json() };
}

const tekken = 'tekken3|USA';
const out = {};
out.first = await call('POST', '/vote', '1.1.1.1', { game: tekken, version: '0.5.3', status: 'Playable' });
// Below Playable a vote must say what goes wrong, where and what happens.
out.problemMissing = await call('POST', '/vote', '1.1.1.1', { game: tekken, version: '0.5.3', status: 'Minor issues' });
out.problemNoWhere = await call('POST', '/vote', '1.1.1.1', { game: tekken, version: '0.5.3', status: 'Minor issues',
  problem: { kinds: ['audio'], scene: '', text: 'Music stops in stage 2' } });
out.problemBadKind = await call('POST', '/vote', '1.1.1.1', { game: tekken, version: '0.5.3', status: 'Minor issues',
  problem: { kinds: ['broken'], scene: 'Stage 2', text: 'Music stops in stage 2' } });
out.replaced = await call('POST', '/vote', '1.1.1.1', { game: tekken, version: '0.5.3', status: 'Minor issues', problem: { kinds: ['audio'], scene: 'Stage 2', text: 'Music stops in stage 2', how: 'json', place: 'dock' } });   // replaces
await call('POST', '/vote', '2.2.2.2', { game: tekken, version: '0.5.3', status: 'Playable' });
await call('POST', '/vote', '3.3.3.3', { game: tekken, version: '0.5.2', status: 'Boots', problem: { scene: 'Title', text: 'Reached the title only' } });
await call('POST', '/vote', '3.3.3.3', { game: tekken, version: '0.5.2', status: '' });              // withdraws
out.badVersion = await call('POST', '/vote', '4.4.4.4', { game: tekken, version: '9.9', status: 'Playable' });
out.unreleased = await call('POST', '/vote', '4.4.4.4', { game: tekken, version: '0.6.0', status: 'Playable' });
// A new release takes votes once the feed lists it, without waiting ten minutes.
tags.unshift('v0.6.0');
const realNow = Date.now;
Date.now = () => realNow() + 60000;
out.newRelease = await call('POST', '/vote', '4.4.4.4', { game: tekken, version: '0.6.0', status: 'Playable' });
await call('POST', '/vote', '4.4.4.4', { game: tekken, version: '0.6.0', status: '' });
Date.now = realNow;
out.badGame = await call('POST', '/vote', '4.4.4.4', { game: '<b>x</b>|USA', version: '0.5.3', status: 'Playable' });
out.badStatus = await call('POST', '/vote', '4.4.4.4', { game: tekken, version: '0.5.3', status: 'Great' });
out.votes = await call('GET', '/votes', '9.9.9.9');
// Notes: how the game was started and what goes wrong, only on your own vote.
out.note = await call('POST', '/note', '1.1.1.1', { game: tekken, version: '0.5.3', how: 'json', place: 'dock', kinds: ['audio'],
  scene: ' Stage 2 ', text: '  Music  stops\nin stage 2 ' });
// A vote below Playable can't drop what goes wrong from its note.
out.noteDrops = await call('POST', '/note', '1.1.1.1', { game: tekken, version: '0.5.3', how: 'json', text: '' });
out.noteLink = await call('POST', '/note', '1.1.1.1', { game: tekken, version: '0.5.3', how: 'json', text: 'see www.example.com' });
out.noteLong = await call('POST', '/note', '1.1.1.1', { game: tekken, version: '0.5.3', how: 'json', text: 'x'.repeat(281) });
out.noteHow = await call('POST', '/note', '1.1.1.1', { game: tekken, version: '0.5.3', how: 'cdrom', text: '' });
out.notePlace = await call('POST', '/note', '1.1.1.1', { game: tekken, version: '0.5.3', how: 'json', place: 'tv', text: '' });
out.noteNoVote = await call('POST', '/note', '8.8.8.8', { game: tekken, version: '0.5.3', how: 'cue', text: 'hi' });
await call('POST', '/vote', '8.8.8.8', { game: tekken, version: '0.5.3', status: 'Playable' });
await call('POST', '/note', '8.8.8.8', { game: tekken, version: '0.5.3', how: 'cue', text: '' });
out.notes = await call('GET', '/notes', '9.9.9.9');
out.mynotes = await call('GET', '/mynotes', '1.1.1.1');
await call('POST', '/vote', '8.8.8.8', { game: tekken, version: '0.5.3', status: '' });   // takes the note with it
out.notesAfter = await call('GET', '/notes', '9.9.9.9');
// A game that needs an .sbi file: every vote says it was added, and "no" can't vote.
const ape = 'apeescape|Europe', sbiVote = (ip, status, problem) => call('POST', '/vote', ip, { game: ape, version: '0.5.3', status, problem });
out.sbiMissing = await sbiVote('6.1.1.1', 'Playable');
out.sbiJunk = await sbiVote('6.1.1.1', 'Playable', { sbi: 'maybe' });
out.sbiBelow = await sbiVote('6.1.1.1', "Doesn't boot", { kinds: ['boot'], scene: 'Start', text: 'Stays on a black screen' });
out.sbiYes = await sbiVote('6.1.1.1', 'Playable', { sbi: 'yes' });
out.sbiNo = await sbiVote('6.2.2.2', "Doesn't boot", { sbi: 'no', kinds: ['boot'], scene: 'Start', text: 'Stays on a black screen' });
out.sbiNoteDrops = await call('POST', '/note', '6.1.1.1', { game: ape, version: '0.5.3', how: 'json' });
out.sbiNoPlayable = await sbiVote('6.2.2.2', 'Playable', { sbi: 'no' });
out.sbiNoteNo = await call('POST', '/note', '6.1.1.1', { game: ape, version: '0.5.3', how: 'json', sbi: 'no' });
out.sbiCount = (await call('GET', '/votes', '9.9.9.9')).body[`${ape}|0.5.3`];
out.sbiNotes = (await call('GET', '/notes', '9.9.9.9')).body[`${ape}|0.5.3`].map((n) => n.sbi).sort();
out.sbiMine = (await call('GET', '/mynotes', '6.1.1.1')).body[`${ape}|0.5.3`].sbi;
out.sbiIgnored = await call('POST', '/vote', '6.3.3.3', { game: tekken, version: '0.5.2', status: 'Playable', problem: { how: 'json', sbi: 'no' } });
out.sbiElsewhere = (await call('GET', '/mynotes', '6.3.3.3')).body[`${tekken}|0.5.2`].sbi;
for (const [ip, game, version] of [['6.1.1.1', ape, '0.5.3'], ['6.2.2.2', ape, '0.5.3'], ['6.3.3.3', tekken, '0.5.2']])
  out.sbiWithdrawn = await call('POST', '/vote', ip, { game, version, status: '' });   // takes no answer
out.versions = await call('GET', '/versions', '9.9.9.9');
out.latest = await call('GET', '/latest', '9.9.9.9');
out.mine = await call('GET', '/mine', '1.1.1.1');
let limited = null;
for (let i = 0; i < 40 && limited === null; i++) {
  const r = await call('POST', '/vote', '5.5.5.5', { game: `game${i}|Japan`, version: '0.5.3', status: 'Playable' });
  if (r.status === 429) limited = i;
}
out.limitedAt = limited;
out.missing = await call('GET', '/nothing', '1.1.1.1');
// Counts are saved for half a minute, but a vote clears them so a reload shows it.
const saved = new Map();
globalThis.caches = { default: {
  match: async (r) => saved.get(r.url)?.clone(), put: async (r, res) => { saved.set(r.url, res); },
  delete: async (r) => saved.delete(r.url) } };
await call('GET', '/votes', '9.9.9.9');
await call('POST', '/vote', '7.7.7.7', { game: tekken, version: '0.5.3', status: 'Boots', problem: { scene: 'Title', text: 'Reached the title only' } });
out.afterVote = (await call('GET', '/votes', '9.9.9.9')).body[`${tekken}|0.5.3`];
delete globalThis.caches;
// A worker that has never reached GitHub still takes plain version numbers.
const fresh = (await import(pathToFileURL(path.join(dir, 'vote.js')) + '?fresh')).default;
githubDown = true;
const down = (version) => fresh.fetch(new Request('https://votes.example/vote', { method: 'POST',
  headers: { 'CF-Connecting-IP': '6.6.6.6' }, body: JSON.stringify({ game: tekken, version, status: 'Playable' }) }), env, ctx, releases);
out.downPlain = (await down('0.5.3')).status;
out.downJunk = (await down('latest')).status;
// Votes from before the rule: below Playable they still count, described or not.
for (const [voter, status, text] of [['a'.repeat(64), 'Major issues', ''], ['b'.repeat(64), 'Major issues', 'Crashes after the intro'],
                                     ['c'.repeat(64), "Doesn't boot", 'bad']]) {
  sqlite.prepare('INSERT INTO votes VALUES (?, ?, ?, ?, ?)').run(voter, 'crash|USA', '0.5.3', status, 1);
  if (text) sqlite.prepare("INSERT INTO notes (voter, game, version, how, place, text, at) VALUES (?, ?, ?, 'json', '', ?, 1)")
    .run(voter, 'crash|USA', '0.5.3', text);
}
out.oldVotes = (await call('GET', '/votes', '9.9.9.9')).body['crash|USA|0.5.3'];
out.voters = sqlite.prepare('SELECT DISTINCT voter FROM votes').all().map((r) => r.voter);
console.log(JSON.stringify(out));
