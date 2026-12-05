#!/usr/bin/env node
/**
 * strip_meshopt_for_godot.mjs
 *
 * Strips EXT_meshopt_compression AND dequantizes KHR_mesh_quantization from all
 * .glb files in an input directory tree so Godot 4.x imports them natively with
 * zero extension-rejection errors, while preserving 100% of geometry, UVs,
 * WebP/PNG/JPEG textures, materials, skins/skeletons, and animation clips.
 *
 * Usage:
 *   node tools/strip_meshopt_for_godot.mjs \
 *     --in ./godot-assets \
 *     --out ./godot-assets-clean \
 *     --manifest ./docs/godot_asset_audit_manifest.json \
 *     [--modules-dir /path/to/node_modules]
 *
 * Dependencies (install outside the repo or in a temp folder):
 *   npm install @gltf-transform/core @gltf-transform/extensions @gltf-transform/functions meshoptimizer
 */

import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { pathToFileURL } from 'node:url';

function parseArgs(argv) {
  const args = { inDir: null, outDir: null, manifest: null, modulesDir: null, copyPassthrough: true };
  for (let i = 2; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--in') args.inDir = path.resolve(argv[++i]);
    else if (a === '--out') args.outDir = path.resolve(argv[++i]);
    else if (a === '--manifest') args.manifest = path.resolve(argv[++i]);
    else if (a === '--modules-dir') args.modulesDir = path.resolve(argv[++i]);
    else if (a === '--no-passthrough') args.copyPassthrough = false;
    else if (a === '--help' || a === '-h') {
      console.log('Usage: node tools/strip_meshopt_for_godot.mjs --in <dir> --out <dir> [--manifest <file.json>] [--modules-dir <node_modules>]');
      process.exit(0);
    }
  }
  if (!args.inDir || !args.outDir) {
    console.error('Error: --in and --out are required.');
    process.exit(1);
  }
  return args;
}

async function loadDeps(modulesDir) {
  const importPkg = async (pkg, sub = null) => {
    if (modulesDir) {
      const base = path.join(modulesDir, pkg);
      const target = sub ? path.join(base, sub) : path.join(base, 'dist', 'index.js');
      return import(pathToFileURL(target).href);
    }
    return import(sub ? `${pkg}/${sub}` : pkg);
  };
  const core = await importPkg('@gltf-transform/core');
  const extensions = await importPkg('@gltf-transform/extensions');
  const functions = await importPkg('@gltf-transform/functions');
  const meshopt = modulesDir
    ? await import(pathToFileURL(path.join(modulesDir, 'meshoptimizer', 'meshopt_decoder.mjs')).href)
    : await import('meshoptimizer/decoder');
  return {
    NodeIO: core.NodeIO,
    ALL_EXTENSIONS: extensions.ALL_EXTENSIONS,
    dequantize: functions.dequantize,
    MeshoptDecoder: meshopt.MeshoptDecoder,
  };
}

function sha256File(filePath) {
  const h = crypto.createHash('sha256');
  h.update(fs.readFileSync(filePath));
  return h.digest('hex');
}

function inspectGlb(filePath) {
  const buf = fs.readFileSync(filePath);
  if (buf.length < 20) throw new Error('GLB too short');
  const magic = buf.subarray(0, 4).toString('ascii');
  if (magic !== 'glTF') throw new Error(`Invalid GLB magic: ${magic}`);
  const version = buf.readUInt32LE(4);
  if (version !== 2) throw new Error(`Unsupported glTF version: ${version}`);
  const jLen = buf.readUInt32LE(12);
  const jType = buf.readUInt32LE(16);
  if (jType !== 0x4E4F534A) throw new Error('First chunk is not JSON');
  const j = JSON.parse(buf.subarray(20, 20 + jLen).toString('utf8'));
  const meshes = j.meshes || [];
  const primitives = meshes.reduce((acc, m) => acc + (m.primitives || []).length, 0);
  const skins = (j.skins || []).length;
  const animations = (j.animations || []).map((a, idx) => a.name || `anim_${idx}`);
  const materials = j.materials || [];
  const uvWarnings = [];
  for (let mi = 0; mi < materials.length; mi++) {
    const mat = materials[mi];
    const pbr = mat.pbrMetallicRoughness || {};
    for (const slot of ['baseColorTexture', 'metallicRoughnessTexture']) {
      if (pbr[slot] && (pbr[slot].texCoord || 0) !== 0) {
        uvWarnings.push({ materialIndex: mi, materialName: mat.name || '', slot, texCoord: pbr[slot].texCoord });
      }
    }
    for (const slot of ['normalTexture', 'occlusionTexture', 'emissiveTexture']) {
      if (mat[slot] && (mat[slot].texCoord || 0) !== 0) {
        uvWarnings.push({ materialIndex: mi, materialName: mat.name || '', slot, texCoord: mat[slot].texCoord });
      }
    }
  }
  return {
    bytes: buf.length,
    extensionsUsed: j.extensionsUsed || [],
    extensionsRequired: j.extensionsRequired || [],
    meshes: meshes.length,
    primitives,
    materials: materials.length,
    images: (j.images || []).length,
    skins,
    animationCount: animations.length,
    animations,
    uvWarnings,
  };
}

function walkGlbs(dir, rootDir = dir, out = []) {
  for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, ent.name);
    if (ent.isDirectory()) walkGlbs(full, rootDir, out);
    else if (ent.isFile() && ent.name.toLowerCase().endsWith('.glb')) {
      out.push(path.relative(rootDir, full));
    }
  }
  return out;
}

async function main() {
  const args = parseArgs(process.argv);
  const { NodeIO, ALL_EXTENSIONS, dequantize, MeshoptDecoder } = await loadDeps(args.modulesDir);
  await MeshoptDecoder.ready;

  const io = new NodeIO()
    .registerExtensions(ALL_EXTENSIONS)
    .registerDependencies({ 'meshopt.decoder': MeshoptDecoder });

  const relFiles = walkGlbs(args.inDir).sort();
  fs.mkdirSync(args.outDir, { recursive: true });

  const entries = [];
  let converted = 0;
  let passthrough = 0;
  let errors = 0;
  let totalInBytes = 0;
  let totalOutBytes = 0;

  const t0 = Date.now();
  for (let i = 0; i < relFiles.length; i++) {
    const rel = relFiles[i];
    const inPath = path.join(args.inDir, rel);
    const outPath = path.join(args.outDir, rel);
    fs.mkdirSync(path.dirname(outPath), { recursive: true });

    try {
      const before = inspectGlb(inPath);
      const beforeSha = sha256File(inPath);
      totalInBytes += before.bytes;

      const needsStrip =
        before.extensionsUsed.includes('EXT_meshopt_compression') ||
        before.extensionsRequired.includes('EXT_meshopt_compression') ||
        before.extensionsUsed.includes('KHR_mesh_quantization') ||
        before.extensionsRequired.includes('KHR_mesh_quantization');

      let action = 'passthrough';
      if (needsStrip) {
        const doc = await io.read(inPath);
        for (const ext of doc.getRoot().listExtensionsUsed()) {
          if (ext.extensionName === 'EXT_meshopt_compression') ext.dispose();
        }
        await doc.transform(dequantize());
        for (const ext of doc.getRoot().listExtensionsUsed()) {
          if (ext.extensionName === 'KHR_mesh_quantization') ext.dispose();
        }
        await io.write(outPath, doc);
        action = 'decompressed_and_dequantized';
        converted++;
      } else if (args.copyPassthrough) {
        fs.copyFileSync(inPath, outPath);
        passthrough++;
      }

      const after = inspectGlb(outPath);
      const afterSha = action === 'passthrough' ? beforeSha : sha256File(outPath);
      totalOutBytes += after.bytes;

      const badExt =
        after.extensionsUsed.includes('EXT_meshopt_compression') ||
        after.extensionsRequired.includes('EXT_meshopt_compression') ||
        after.extensionsUsed.includes('KHR_mesh_quantization') ||
        after.extensionsRequired.includes('KHR_mesh_quantization');

      const skinsMatch = before.skins === after.skins;
      const animsMatch =
        before.animationCount === after.animationCount &&
        JSON.stringify([...before.animations].sort()) === JSON.stringify([...after.animations].sort());

      if (badExt || !skinsMatch || !animsMatch) {
        throw new Error(
          `Verification failed: badExt=${badExt}, skins ${before.skins}->${after.skins}, anims ${before.animationCount}->${after.animationCount}`
        );
      }

      entries.push({
        path: rel,
        action,
        beforeBytes: before.bytes,
        afterBytes: after.bytes,
        beforeSha256: beforeSha,
        afterSha256: afterSha,
        beforeExtensionsUsed: before.extensionsUsed,
        beforeExtensionsRequired: before.extensionsRequired,
        afterExtensionsUsed: after.extensionsUsed,
        afterExtensionsRequired: after.extensionsRequired,
        meshes: after.meshes,
        primitives: after.primitives,
        materials: after.materials,
        images: after.images,
        skinsBefore: before.skins,
        skinsAfter: after.skins,
        animationCountBefore: before.animationCount,
        animationCountAfter: after.animationCount,
        animations: after.animations,
        uvWarnings: after.uvWarnings,
        verified: true,
      });

      if ((i + 1) % 50 === 0 || i === relFiles.length - 1) {
        console.log(`[strip-meshopt] ${i + 1}/${relFiles.length} processed (converted=${converted}, passthrough=${passthrough}, errors=${errors})`);
      }
    } catch (err) {
      errors++;
      console.error(`[ERROR] ${rel}: ${err.message}`);
      entries.push({ path: rel, action: 'error', error: err.message, verified: false });
    }
  }

  const elapsedSec = ((Date.now() - t0) / 1000).toFixed(1);
  const summary = {
    generatedAt: new Date().toISOString(),
    elapsedSec: Number(elapsedSec),
    totalGlbs: relFiles.length,
    convertedCount: converted,
    passthroughCount: passthrough,
    errorCount: errors,
    totalInputBytes: totalInBytes,
    totalOutputBytes: totalOutBytes,
    totalSkins: entries.reduce((s, e) => s + (e.skinsAfter || 0), 0),
    totalAnimationClips: entries.reduce((s, e) => s + (e.animationCountAfter || 0), 0),
    remainingMeshoptCount: entries.filter((e) => (e.afterExtensionsUsed || []).includes('EXT_meshopt_compression') || (e.afterExtensionsRequired || []).includes('EXT_meshopt_compression')).length,
    remainingQuantizationCount: entries.filter((e) => (e.afterExtensionsUsed || []).includes('KHR_mesh_quantization') || (e.afterExtensionsRequired || []).includes('KHR_mesh_quantization')).length,
    uvWarningFiles: entries.filter((e) => (e.uvWarnings || []).length > 0).map((e) => ({ path: e.path, uvWarnings: e.uvWarnings })),
  };

  console.log('\n=== SUMMARY ===');
  console.log(JSON.stringify(summary, null, 2));

  if (args.manifest) {
    fs.mkdirSync(path.dirname(args.manifest), { recursive: true });
    fs.writeFileSync(args.manifest, JSON.stringify({ summary, glbs: entries }, null, 2));
    console.log(`Manifest written: ${args.manifest}`);
  }

  if (errors > 0) process.exit(2);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
