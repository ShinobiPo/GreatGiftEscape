#!/usr/bin/env node
// Great Gift Escape docs check (adapted from ASCENSION tools/vault-check.mjs) — READ-ONLY. It never writes, renames or deletes anything.
//
// Usage (from the repo root):
//   node tools/vault-check.mjs            one summary line (exit 1 if there are issues)
//   node tools/vault-check.mjs --details  grouped report with file:line
//
// Issues (fail):     broken [[links]] / ![[embeds]], invalid frontmatter, missing required properties
// Warnings (info):   unknown status values, possible orphans, unresolved #heading anchors, placeholders
//
// Checked notes: every .md file except .git/, .obsidian/, .claude/ (vendored skills), .trash/
// and the snapshot folders 06_Source_Backups/<timestamp>/. Snapshot files are still valid link targets.
// Templates/ is checked for links and frontmatter syntax only (no status, required-property or orphan checks).
// Ignored when looking for links: fenced code blocks, `inline code`, %% comments %%, <!-- comments -->.

import { readFileSync, readdirSync } from 'node:fs';
import { join, relative, basename, extname, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const ROOT = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const DETAILS = process.argv.includes('--details');

// ---- vault conventions (edit here, not in notes) -------------------------------------------
const SKIP_DIRS = new Set(['.git', '.obsidian', '.claude', '.trash', 'node_modules', 'build', 'places', 'src']);
const isSnapshotPath = (_p) => false; // no snapshot folders in this project
const isTemplatePath = (p) => p.startsWith('docs/Templates/');
const NO_FRONTMATTER_OK = new Set(['CLAUDE.md', 'AGENTS.md', 'README.md', '.github/pull_request_template.md']);
const STANDALONE_OK = new Set(['docs/00_Home.md', 'CLAUDE.md', 'AGENTS.md', 'README.md', '.github/pull_request_template.md']);
const KNOWN_STATUS = new Set([
  'implemented', 'tested', 'planned', 'proposed', 'not-verified', 'not verified',
  'accepted', 'rejected', 'superseded', 'mixed', 'template',
]);
function requiredProps(path, fm) {
  if ((fm.status || '').toLowerCase() === 'template') return ['title', 'status'];
  if (/^docs\/Decisions\/ADR-/.test(path)) return ['title', 'status', 'date'];
  return ['title', 'status', 'last_verified', 'source'];
}
const PLACEHOLDER = /\{\{|\}\}|<[^>]*>|\bNNN\b|\.\.\.|…|^\s*$/;
// ---------------------------------------------------------------------------------------------

const files = [];
(function walk(dir) {
  for (const e of readdirSync(dir, { withFileTypes: true })) {
    if (e.isDirectory()) { if (!SKIP_DIRS.has(e.name)) walk(join(dir, e.name)); }
    else files.push(relative(ROOT, join(dir, e.name)).split('\\').join('/'));
  }
})(ROOT);

// Link-target index (Obsidian resolves case-insensitively by file name or by path suffix).
const byName = new Map();
for (const f of files) {
  for (const key of [basename(f), basename(f, extname(f))].map((k) => k.toLowerCase())) {
    if (!byName.has(key)) byName.set(key, []);
    byName.get(key).push(f);
  }
}
function resolveTarget(target) {
  const t = target.trim().replace(/\\/g, '/').toLowerCase();
  const hasExt = /\.[a-z0-9]{2,5}$/.test(t);
  const candidates = hasExt ? [t] : [t + '.md', t];
  if (t.includes('/')) {
    return files.find((f) => candidates.some((c) => f.toLowerCase() === c || f.toLowerCase().endsWith('/' + c)));
  }
  for (const c of candidates) { const hit = byName.get(c); if (hit) return hit.find((f) => f.toLowerCase().endsWith(c)) || hit[0]; }
  return undefined;
}

const notes = files.filter((f) => f.endsWith('.md') && !isSnapshotPath(f));
const issues = { link: [], embed: [], frontmatter: [], required: [] };
const warns = { status: [], orphan: [], heading: [], placeholder: [] };
const inbound = new Map(notes.map((n) => [n, 0]));
const headingsCache = new Map();
let linksChecked = 0;
const norm = (s) => s.toLowerCase().replace(/[#|^:%[\]*_`]/g, '').replace(/\s+/g, ' ').trim();
function headingsOf(file) {
  if (!headingsCache.has(file)) {
    const set = new Set();
    let fence = false;
    for (const line of readFileSync(join(ROOT, file), 'utf8').split(/\r?\n/)) {
      if (/^\s*(```|~~~)/.test(line)) fence = !fence;
      else if (!fence) { const m = line.match(/^#{1,6}\s+(.*?)\s*#*\s*$/); if (m) set.add(norm(m[1])); }
    }
    headingsCache.set(file, set);
  }
  return headingsCache.get(file);
}

for (const note of notes) {
  const text = readFileSync(join(ROOT, note), 'utf8');
  const lines = text.split(/\r?\n/);

  // --- frontmatter ---
  let fm = {}, fmEnd = 0;
  if (lines[0] === '---') {
    const close = lines.indexOf('---', 1);
    if (close === -1) issues.frontmatter.push(`${note}:1 frontmatter not closed`);
    else {
      fmEnd = close;
      for (let i = 1; i < close; i++) {
        const l = lines[i];
        if (/^\t/.test(l)) issues.frontmatter.push(`${note}:${i + 1} tab indentation in frontmatter`);
        const m = l.match(/^([A-Za-z_][\w-]*):\s*(.*)$/);
        if (m) {
          if (m[1] in fm) issues.frontmatter.push(`${note}:${i + 1} duplicate property "${m[1]}"`);
          fm[m[1]] = m[2].replace(/^["']|["']$/g, '');
        } else if (l.trim() && !/^(\s+\S|- |#)/.test(l)) issues.frontmatter.push(`${note}:${i + 1} unparsable line: ${l.slice(0, 60)}`);
      }
    }
  } else if (!NO_FRONTMATTER_OK.has(note) && !isTemplatePath(note)) {
    issues.frontmatter.push(`${note}:1 no frontmatter`);
  }

  if (!isTemplatePath(note) && fmEnd) {
    const missing = requiredProps(note, fm).filter((k) => !(k in fm) || fm[k] === '');
    if (missing.length) issues.required.push(`${note} missing: ${missing.join(', ')}`);
    const st = (fm.status || '').trim();
    if (st && !KNOWN_STATUS.has(st.toLowerCase())) warns.status.push(`${note}: "${st.length > 70 ? st.slice(0, 67) + '...' : st}"`);
  }

  // --- links and embeds ---
  let fence = false, pctBlock = false, htmlBlock = false;
  lines.forEach((raw, i) => {
    if (/^\s*(```|~~~)/.test(raw)) { fence = !fence; return; }
    if (fence) return;
    let line = raw;
    if (htmlBlock) { const e = line.indexOf('-->'); if (e === -1) return; line = line.slice(e + 3); htmlBlock = false; }
    line = line.replace(/<!--.*?-->/g, '');
    if (line.includes('<!--')) { line = line.slice(0, line.indexOf('<!--')); htmlBlock = true; }
    line = line.replace(/%%.*?%%/g, '');
    if (pctBlock) { const e = line.indexOf('%%'); if (e === -1) return; line = line.slice(e + 2); pctBlock = false; }
    if (line.includes('%%')) { line = line.slice(0, line.indexOf('%%')); pctBlock = true; }
    line = line.replace(/`[^`]*`/g, '');

    for (const m of line.matchAll(/(!?)\[\[([^\]]+?)\]\]/g)) {
      const embed = m[1] === '!';
      const inner = m[2];
      const target = inner.split(/\\?\|/)[0];
      const [file, anchor] = [target.split('#')[0], target.split('#').slice(1).join('#')];
      const where = `${note}:${i + 1} ${m[0]}`;
      if (!file.trim()) continue; // same-note anchor
      if (PLACEHOLDER.test(file)) { warns.placeholder.push(where); continue; }
      linksChecked++;
      const hit = resolveTarget(file);
      if (!hit) { (embed ? issues.embed : issues.link).push(where); continue; }
      if (hit !== note && inbound.has(hit) && !isTemplatePath(note)) inbound.set(hit, inbound.get(hit) + 1);
      if (anchor && !anchor.startsWith('^') && hit.endsWith('.md') && !headingsOf(hit).has(norm(anchor))) warns.heading.push(where);
    }
  });
}

for (const [note, n] of inbound) {
  if (n === 0 && !isTemplatePath(note) && !STANDALONE_OK.has(note) && basename(note) !== 'README.md') warns.orphan.push(note);
}

const count = (o) => Object.values(o).reduce((a, v) => a + v.length, 0);
const nIssues = count(issues), nWarns = count(warns);
console.log(
  `docs-check: ${notes.length} notes, ${linksChecked} links · ${issues.link.length} broken links · ${issues.embed.length} broken embeds · ` +
  `${issues.frontmatter.length} frontmatter errors · ${issues.required.length} missing required · ` +
  `warn: ${warns.status.length} unknown status, ${warns.orphan.length} possible orphans, ` +
  `${warns.heading.length} heading anchors, ${warns.placeholder.length} placeholders — ` +
  `${nIssues ? 'ISSUES' : 'OK'}${nIssues || nWarns ? (DETAILS ? '' : ' (--details)') : ''}`,
);
if (DETAILS) {
  const section = (title, list) => { if (list.length) { console.log(`\n## ${title} (${list.length})`); list.forEach((x) => console.log('  ' + x)); } };
  section('ISSUE broken links', issues.link);
  section('ISSUE broken embeds', issues.embed);
  section('ISSUE frontmatter errors', issues.frontmatter);
  section('ISSUE missing required properties', issues.required);
  section('WARN unknown status values (not normalized)', warns.status);
  section('WARN possible orphans (no inbound [[links]]; README/index roots excluded)', warns.orphan);
  section('WARN heading anchors not found (Obsidian matching may differ)', warns.heading);
  section('WARN placeholder links skipped', warns.placeholder);
}
process.exitCode = nIssues ? 1 : 0;
