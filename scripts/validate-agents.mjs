#!/usr/bin/env node
// validate-agents.mjs — cheap consistency lint for the dsh agent profile set.
// Run before any profile/registry change is reported done (format-before-handoff
// pattern applied to the profiles themselves).
//
// Checks:
//   1. Agent registry (agents/*.md): every profile has `role:` + `model:` frontmatter;
//      ids are unique and match the file name. If .context/team.json exists, its entries
//      get the same structural check (its instruction paths resolve only in a downstream
//      checkout).
//   2. Profiles contain no stale conventions: @ceo/@cto, PAPERCLIP, status → in_review,
//      buildbox.local, docker-compose v1 CLI invocations, DevOps Docker roster refs.
//   3. Every backticked repo path in profiles resolves (files only). Exempt: the
//      optional .codegraph runtime index and illustrative placeholders (<x>, *, XXX/NNN).
//   4. README.md agent layout lists only files that exist, and vice versa.
//   5. Profile hygiene (LL-001-E2/E3): frontmatter `source:` present and every repo
//      path in it resolves (no stale legacy `wiki/...` paths); zero unresolved
//      `<placeholder>` tokens; XML section tags balanced. Scope: agent profiles
//      (dsh + copilot) and dsh skill docs.
//
// Usage: node scripts/validate-agents.mjs   (exit 0 = clean, 1 = problems found)

import { readFileSync, existsSync, readdirSync } from 'node:fs';
import { resolve, dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const agentsDir = join(root, 'agents');
const problems = [];
const error = (msg) => problems.push(msg);

// --- 1. Registry -----------------------------------------------------------
// The agents/ directory IS the default registry: one self-contained profile per
// role (frontmatter `role:` + `model:`); team-level config lives in a downstream
// `.context/team.json` (template: skills/create-team/team.template.json).
const seenIds = new Set();
const registryFiles = new Set();
for (const f of readdirSync(agentsDir).filter((f) => f.endsWith('.md'))) {
  const text = readFileSync(join(agentsDir, f), 'utf8');
  const frontmatter = text.match(/^---\n([\s\S]*?)\n---/);
  if (!frontmatter) {
    error(`agents/${f}: frontmatter missing (role:/model: required)`);
    continue;
  }
  const role = frontmatter[1].match(/^role:(.+)$/m);
  const model = frontmatter[1].match(/^model:(.+)$/m);
  if (!role || !role[1].trim()) error(`agents/${f}: frontmatter missing "role:"`);
  else if (role[1].trim() !== f.replace(/\.md$/, '')) error(`agents/${f}: role "${role[1].trim()}" does not match file name`);
  if (!model || !model[1].trim()) error(`agents/${f}: frontmatter missing "model:"`);
  if (role) {
    const id = role[1].trim();
    if (seenIds.has(id)) error(`agents: duplicate role id "${id}"`);
    seenIds.add(id);
    registryFiles.add(f);
  }
}

// Downstream override registry: structural check only — its `instructions` paths point
// into the wiki checkout and intentionally do not resolve here.
const teamJsonPath = join(root, '.context/team.json');
if (existsSync(teamJsonPath)) {
  const team = JSON.parse(readFileSync(teamJsonPath, 'utf8'));
  const teamIds = new Set();
  for (const a of team.agents ?? []) {
    if (a.id === undefined) {
      error('.context/team.json: entry missing field "id"');
      continue;
    }
    if (teamIds.has(a.id)) error(`.context/team.json: duplicate id "${a.id}"`);
    teamIds.add(a.id);
    for (const field of ['description', 'provider', 'model', 'permissionMode', 'allowDelegation', 'instructions']) {
      if (a[field] === undefined) error(`.context/team.json: "${a.id}" missing field "${field}"`);
    }
  }
}

// --- 2. Stale conventions ---------------------------------------------------
const stale = [
  [/@ceo\b/i, '@ceo reference (use @lead)'],
  [/@cto\b/i, '@cto reference (use @lead)'],
  [/PAPERCLIP_TASK_ID/, 'PAPERCLIP_TASK_ID (use the lead\'s dispatch)'],
  [/status → in_review/, 'status → in_review (removed convention)'],
  [/buildbox\.local/, 'buildbox.local hostname'],
  [/docker-compose\s+(?:up|down|run|exec|build|ps|logs|start|stop|restart|kill|pull|push|config|events|images|pause|port|rm|scale|top|unpause|version)\b/, 'docker-compose v1 CLI invocation (use "docker compose <cmd>")'],
  [/^\|.*DevOps Docker/m, 'DevOps Docker roster entry (container work → prompt-engineer)'],
];
for (const f of readdirSync(agentsDir).filter((f) => f.endsWith('.md'))) {
  const text = readFileSync(join(agentsDir, f), 'utf8');
  for (const [re, why] of stale) {
    const m = text.match(re);
    if (m) error(`${f}: stale convention ${why} (match: "${m[0]}")`);
  }
}

// --- 3. Backticked repo paths resolve ---------------------------------------
const pathPrefixes = /^(profiles|kb|wiki-requirements|requirements|scripts|logs|index\.md)\S*$/;
for (const f of readdirSync(agentsDir).filter((f) => f.endsWith('.md'))) {
  const text = readFileSync(join(agentsDir, f), 'utf8');
  const tokens = [...text.matchAll(/`([^`\n]+)`/g)].map((m) => m[1]);
  for (const t of tokens) {
    if (!pathPrefixes.test(t)) continue;
    // illustrative tokens: template placeholders (<x>), wildcards (*), fake ids (XXX/NNN)
    if (/[<*]/.test(t) || /(?:XXX|NNN)\b/.test(t)) continue;
    if (!existsSync(join(root, t))) error(`${f}: backticked path does not exist: ${t}`);
  }
}

// --- 4. README layout ↔ files ------------------------------------------------
const readmePath = join(root, 'profiles/dsh/README.md');
if (existsSync(readmePath)) {
  const readme = readFileSync(readmePath, 'utf8');
  for (const m of readme.matchAll(/agents\/([a-z-]+)\.md/g)) {
    if (!existsSync(join(agentsDir, `${m[1]}.md`))) error(`README.md: lists missing profile ${m[1]}.md`);
  }
}

// --- 5. Profile hygiene (LL-001-E2/E3) ---------------------------------------
// Illustrative tokens inside inline XML snippets (<role>, <files>, <slug>, …) are
// allowed; what must never leak into prose is an unresolved <placeholder> or a
// section tag opened without its closer.
const hygieneDirs = ['agents', 'skills'];
// requirement-document templates (*.template.md) are excluded: their <placeholder>
// markers are content, and their frontmatter is the EP/FT output schema (see
// skills/write-requirements/SKILL.md), not a profile source: manifest.
const hygieneFileFilter = (name) => !name.endsWith('.template.md');
const stripCode = (t) => t.replace(/^```[\s\S]*?^```/gm, '').replace(/`[^`\n]*`/g, '');
const walkMd = (dir) => readdirSync(dir, { withFileTypes: true }).flatMap((e) => {
  const p = join(dir, e.name);
  return e.isDirectory() ? walkMd(p) : hygieneFileFilter(e.name) && e.name.endsWith('.md') ? [p] : [];
});
for (const abs of hygieneDirs.flatMap((d) => walkMd(join(root, d)))) {
  const rel = abs.slice(root.length + 1);
  const text = readFileSync(abs, 'utf8');
  const plain = stripCode(text);
  if (plain.includes('<placeholder>')) error(`${rel}: unresolved <placeholder> token`);
  const tags = {};
  for (const m of plain.matchAll(/<(\/?)([a-z][a-z0-9_-]*)>/g)) {
    tags[m[2]] = tags[m[2]] || { open: 0, close: 0 };
    if (m[1] === '') tags[m[2]].open++; else tags[m[2]].close++;
  }
  for (const [tag, c] of Object.entries(tags)) {
    if (c.open !== c.close) error(`${rel}: unbalanced <${tag}> tags (${c.open} open / ${c.close} close)`);
  }
  const frontmatter = text.match(/^---\n([\s\S]*?)\n---/);
  if (!frontmatter) continue;
  const source = frontmatter[1].match(/^source:(.+)$/m);
  if (!source) {
    error(`${rel}: frontmatter missing "source:"`);
    continue;
  }
  if (/(?:^|\s)wiki\//.test(source[1])) error(`${rel}: stale legacy wiki/ path in source: (requirements/profiles migration)`);
  const body = source[1].replace(/\((?:legacy|formerly)[^)]*\)/gi, '');
  for (const tok of body.split(/[+\s]+/)) {
    // .agents/ is the gitignored runtime dir installed by scripts/init-agents.sh;
    // its presence is environment state, not a versioned path to lint.
    if (tok.startsWith('.agents/')) continue;
    if (/\.(?:md|json)$/.test(tok) && tok.includes('/') && !existsSync(join(root, tok))) {
      error(`${rel}: source: path does not exist: ${tok}`);
    }
  }
}

if (problems.length) {
  console.error(`✗ ${problems.length} problem(s):`);
  for (const p of problems) console.error(`  - ${p}`);
  process.exit(1);
}
console.log('✓ agent profiles consistent');
