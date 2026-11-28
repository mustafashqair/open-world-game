#!/usr/bin/env node
/**
 * reassemble_for_godot.mjs
 *
 * Reassembles ALL THREE split/packed binary asset formats in `open-world-game`
 * into standard `.glb`, `.webp`, `.exr` files ready for Godot 4 (plus an optional
 * single concatenated JS reference `v50g3-full.mjs` for reading the source code).
 *
 * Formats handled (159 files total on tab/v50g3):
 *   1. `large-files/manifest.json`  -> 31 files (>3 MB, `.part000..`, SHA-256 verified)
 *   2. `index.html` fetch-split map -> 72 `.glb` files (`.0/.1/...`, exact size + `glTF` magic verified)
 *   3. `v42/emb/e-000..012.txt`     -> 56 packed `.glb` files (`EMB42.I` byte slices, `glTF` magic verified)
 *
 * Usage:
 *   node tools/reassemble_for_godot.mjs                    # outputs to ./godot-ready/ (does NOT mutate repo)
 *   node tools/reassemble_for_godot.mjs --out /path/to/dir # custom output directory
 *   node tools/reassemble_for_godot.mjs --in-place         # writes Format 1 & 2 into repo root + Format 3 into ./emb-unpacked/
 *   node tools/reassemble_for_godot.mjs --copy-all         # also copies all standalone .glb/.webp/.mp3/.woff2/.exr into --out
 *   node tools/reassemble_for_godot.mjs --repo /path       # specify repo root (defaults to parent of tools/)
 *
 * Requires Node.js >= 18 (zero external npm dependencies).
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { fileURLToPath } from 'node:url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

// Parse CLI args
const args = process.argv.slice(2);
const hasFlag = (f) => args.includes(f);
const getArg = (f, def = null) => {
  const i = args.indexOf(f);
  return i >= 0 && i + 1 < args.length ? args[i + 1] : def;
};

if (hasFlag('-h') || hasFlag('--help')) {
  console.log(`Usage: node tools/reassemble_for_godot.mjs [--out <dir>] [--in-place] [--copy-all] [--repo <dir>]`);
  process.exit(0);
}

const repoRoot = path.resolve(getArg('--repo', path.resolve(__dirname, '..')));
const inPlace = hasFlag('--in-place');
const copyAll = hasFlag('--copy-all');
const outRoot = inPlace ? repoRoot : path.resolve(getArg('--out', path.join(repoRoot, 'godot-ready')));

const ensureDir = (p) => fs.mkdirSync(path.dirname(p), { recursive: true });
const isGlbMagic = (buf) => buf.length >= 4 && buf[0] === 0x67 && buf[1] === 0x6c && buf[2] === 0x54 && buf[3] === 0x46; // "glTF"

let errors = 0;
const stats = {
  largeFiles: { ok: 0, total: 0, bytes: 0 },
  dotSplit: { ok: 0, total: 0, bytes: 0 },
  embedded: { ok: 0, total: 0, bytes: 0 },
  standaloneCopied: { ok: 0, bytes: 0 },
};

console.log(`[godot-reassemble] repo: ${repoRoot}`);
console.log(`[godot-reassemble] out:  ${outRoot}${inPlace ? ' (IN-PLACE)' : ''}`);

// ---------------------------------------------------------------------------
// 1. Format 1: large-files/manifest.json (31 files > 3 MB, SHA-256 verified)
// ---------------------------------------------------------------------------
{
  const manPath = path.join(repoRoot, 'large-files', 'manifest.json');
  if (!fs.existsSync(manPath)) {
    console.error(`[FAIL] Missing ${manPath}`);
    errors++;
  } else {
    const manifest = JSON.parse(fs.readFileSync(manPath, 'utf8'));
    const entries = Object.entries(manifest);
    stats.largeFiles.total = entries.length;
    for (const [relPath, meta] of entries) {
      const dest = path.join(outRoot, relPath);
      ensureDir(dest);
      const hash = crypto.createHash('sha256');
      const chunks = [];
      let totalLen = 0;
      let missing = false;
      for (const partRel of meta.parts) {
        const partAbs = path.join(repoRoot, partRel);
        if (!fs.existsSync(partAbs)) {
          console.error(`[FAIL] large-files missing part: ${partRel}`);
          missing = true;
          errors++;
          break;
        }
        const b = fs.readFileSync(partAbs);
        chunks.push(b);
        hash.update(b);
        totalLen += b.length;
      }
      if (missing) continue;
      const digest = hash.digest('hex');
      if (totalLen !== meta.size || digest !== meta.sha256) {
        console.error(`[FAIL] large-files mismatch for ${relPath}: size=${totalLen}/${meta.size} sha256=${digest}/${meta.sha256}`);
        errors++;
        continue;
      }
      const joined = Buffer.concat(chunks, totalLen);
      if (relPath.endsWith('.glb') && !isGlbMagic(joined)) {
        console.error(`[FAIL] large-files bad glTF magic: ${relPath}`);
        errors++;
        continue;
      }
      fs.writeFileSync(dest, joined);
      stats.largeFiles.ok++;
      stats.largeFiles.bytes += totalLen;
    }
    console.log(`[1/3] large-files: ${stats.largeFiles.ok}/${stats.largeFiles.total} files verified (${(stats.largeFiles.bytes / 1048576).toFixed(2)} MB)`);
  }
}

// ---------------------------------------------------------------------------
// 2. Format 2: index.html fetch-split map (*.0, *.1, ... -> 72 GLB files)
// ---------------------------------------------------------------------------
{
  const htmlPath = path.join(repoRoot, 'index.html');
  if (!fs.existsSync(htmlPath)) {
    console.error(`[FAIL] Missing ${htmlPath}`);
    errors++;
  } else {
    const html = fs.readFileSync(htmlPath, 'utf8');
    const anchor = html.indexOf('of0 = window.fetch');
    if (anchor < 0) {
      console.error('[FAIL] Could not locate fetch-split map in index.html');
      errors++;
    } else {
      const startVar = html.lastIndexOf('var ', anchor);
      const slice = html.slice(startVar, anchor);
      const jsonStr = slice.slice(slice.indexOf('{'), slice.lastIndexOf('}') + 1);
      const splitMap = JSON.parse(jsonStr);
      const entries = Object.entries(splitMap);
      stats.dotSplit.total = entries.length;

      for (const [relPath, [partCount, expectedSize]] of entries) {
        const chunks = [];
        let totalLen = 0;
        let missing = false;
        for (let i = 0; i < partCount; i++) {
          const partAbs = path.join(repoRoot, `${relPath}.${i}`);
          if (!fs.existsSync(partAbs)) {
            console.error(`[FAIL] dot-split missing chunk: ${relPath}.${i}`);
            missing = true;
            errors++;
            break;
          }
          const b = fs.readFileSync(partAbs);
          chunks.push(b);
          totalLen += b.length;
        }
        if (missing) continue;
        if (totalLen !== expectedSize) {
          console.error(`[FAIL] dot-split size mismatch for ${relPath}: got ${totalLen}, expected ${expectedSize}`);
          errors++;
          continue;
        }
        const joined = Buffer.concat(chunks, totalLen);
        if (relPath.endsWith('.glb') && !isGlbMagic(joined)) {
          console.error(`[FAIL] dot-split bad glTF magic: ${relPath}`);
          errors++;
          continue;
        }
        const dest = path.join(outRoot, relPath);
        ensureDir(dest);
        fs.writeFileSync(dest, joined);
        stats.dotSplit.ok++;
        stats.dotSplit.bytes += totalLen;
      }
      console.log(`[2/3] dot-split (.0/.1/...): ${stats.dotSplit.ok}/${stats.dotSplit.total} files verified (${(stats.dotSplit.bytes / 1048576).toFixed(2)} MB)`);
    }
  }
}

// ---------------------------------------------------------------------------
// 3. Format 3: v42/emb/e-000..012.txt -> 56 packed GLB models (EMB42.I)
// ---------------------------------------------------------------------------
{
  const p0Path = path.join(repoRoot, 'v50g3', 'code', 'part-000.txt');
  if (!fs.existsSync(p0Path)) {
    console.error(`[FAIL] Missing ${p0Path} for EMB42 index`);
    errors++;
  } else {
    const p0 = fs.readFileSync(p0Path, 'utf8');
    const m = /const I = (\{[^}]+\}),\s*N = (\d+),\s*L = (\d+)/.exec(p0);
    if (!m) {
      console.error('[FAIL] Could not parse EMB42.I table from v50g3/code/part-000.txt');
      errors++;
    } else {
      const indexMap = JSON.parse(m[1]);
      const N = Number(m[2]);
      const expectedTotal = Number(m[3]);
      const embChunks = [];
      let sumLen = 0;
      let okEmb = true;
      for (let i = 0; i < N; i++) {
        const partAbs = path.join(repoRoot, 'v42', 'emb', `e-${String(i).padStart(3, '0')}.txt`);
        if (!fs.existsSync(partAbs)) {
          console.error(`[FAIL] Missing embedded pack chunk: ${partAbs}`);
          okEmb = false;
          errors++;
          break;
        }
        const b = fs.readFileSync(partAbs);
        embChunks.push(b);
        sumLen += b.length;
      }
      if (okEmb) {
        if (sumLen !== expectedTotal) {
          console.error(`[FAIL] v42/emb total size mismatch: got ${sumLen}, expected ${expectedTotal}`);
          errors++;
        } else {
          const fullBuf = Buffer.concat(embChunks, sumLen);
          const entries = Object.entries(indexMap);
          stats.embedded.total = entries.length;
          const embOutDir = inPlace ? path.join(repoRoot, 'emb-unpacked') : path.join(outRoot, 'emb-unpacked');
          fs.mkdirSync(embOutDir, { recursive: true });
          for (const [name, [offset, length]] of entries) {
            const slice = fullBuf.subarray(offset, offset + length);
            if (!isGlbMagic(slice)) {
              console.error(`[FAIL] EMB42 bad glTF magic for ${name} at ${offset}+${length}`);
              errors++;
              continue;
            }
            const dest = path.join(embOutDir, `${name}.glb`);
            fs.writeFileSync(dest, slice);
            stats.embedded.ok++;
            stats.embedded.bytes += length;
          }
          console.log(`[3/3] v42/emb packed GLBs: ${stats.embedded.ok}/${stats.embedded.total} files extracted to ${path.relative(repoRoot, embOutDir) || embOutDir}/ (${(stats.embedded.bytes / 1048576).toFixed(2)} MB)`);
        }
      }
    }
  }
}

// ---------------------------------------------------------------------------
// 4. Optional: join v50g3/code/part-000..002.txt into a single readable JS file
//    (only when writing to a separate --out folder, never dirtying repo root)
// ---------------------------------------------------------------------------
if (!inPlace) {
  const parts = [0, 1, 2].map((i) => path.join(repoRoot, 'v50g3', 'code', `part-00${i}.txt`));
  if (parts.every((p) => fs.existsSync(p))) {
    const joinedCode = parts.map((p) => fs.readFileSync(p, 'utf8')).join('');
    const codeDest = path.join(outRoot, 'reference-code', 'v50g3-full.mjs');
    ensureDir(codeDest);
    fs.writeFileSync(codeDest, joinedCode, 'utf8');
    console.log(`[ref] Joined v50g3 source -> ${path.relative(outRoot, codeDest)} (${(joinedCode.length / 1048576).toFixed(2)} MB)`);
  }
}

// ---------------------------------------------------------------------------
// 5. Optional: --copy-all copies all standalone .glb/.webp/.mp3/.woff2/.exr/.jpg/.png
// ---------------------------------------------------------------------------
if (copyAll && !inPlace) {
  const KEEP_EXT = new Set(['.glb', '.webp', '.mp3', '.woff2', '.exr', '.jpg', '.png', '.json']);
  const SKIP_DIRS = new Set(['.git', 'large-files', 'vendor', 'tools', 'docs', 'godot-ready', 'v40', 'v42u', 'v44b', 'v45g', 'v46h', 'v46p', 'v49', 'v50bnkgd', 'v50c', 'v50d', 'v50d2', 'v50d3', 'v50d4', 'v50d4b', 'v50d5', 'v50e', 'v50f', 'v50g', 'v50g2']);
  const walk = (dir) => {
    for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
      const abs = path.join(dir, ent.name);
      const rel = path.relative(repoRoot, abs);
      if (ent.isDirectory()) {
        if (SKIP_DIRS.has(ent.name) && dir === repoRoot) continue;
        walk(abs);
      } else if (ent.isFile()) {
        const ext = path.extname(ent.name).toLowerCase();
        if (!KEEP_EXT.has(ext)) continue;
        if (rel.startsWith('v42' + path.sep + 'emb')) continue;
        const dest = path.join(outRoot, rel);
        if (fs.existsSync(dest)) continue; // don't overwrite freshly reassembled file
        ensureDir(dest);
        fs.copyFileSync(abs, dest);
        stats.standaloneCopied.ok++;
        stats.standaloneCopied.bytes += fs.statSync(abs).size;
      }
    }
  };
  walk(repoRoot);
  console.log(`[copy-all] Copied ${stats.standaloneCopied.ok} standalone asset files (${(stats.standaloneCopied.bytes / 1048576).toFixed(2)} MB)`);
}

const totalFiles = stats.largeFiles.ok + stats.dotSplit.ok + stats.embedded.ok;
const totalBytes = stats.largeFiles.bytes + stats.dotSplit.bytes + stats.embedded.bytes;
console.log(`\nDONE: ${totalFiles} split/packed files reassembled (${(totalBytes / 1048576).toFixed(2)} MB), errors=${errors}`);
process.exit(errors ? 1 : 0);
