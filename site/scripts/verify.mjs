import assert from 'node:assert/strict';
import { readFile, stat } from 'node:fs/promises';
import { resolve } from 'node:path';

const html = await readFile('dist/index.html', 'utf8');
const base = '/4d-demo-venueops-ai/';
assert.match(html, /<html lang="en-GB">/);
assert.match(html, /<link rel="canonical" href="https:\/\/miyako\.github\.io\/4d-demo-venueops-ai\/"/);
assert.match(html, /href="#main"/);
assert.equal((html.match(/<h1\b/g) ?? []).length, 1);
assert.equal((html.match(/<img [^>]*\balt=/g) ?? []).length, 6);
const paths = [...new Set([...html.matchAll(/(?:src|href)="([^"]+)"/g)].map(([, url]) => url))];
for (const url of paths) {
  if (url.startsWith('#')) assert.ok(html.includes(`id="${url.slice(1)}"`), url);
  if (url.startsWith(base) && url !== base) {
    const file = resolve('dist', url.slice(base.length));
    assert.ok((await stat(file)).size > 0, url);
    if (file.endsWith('.pdf')) assert.equal((await readFile(file)).subarray(0, 5).toString(), '%PDF-', url);
  } else {
    assert.ok(!url.startsWith('/') || url === base, `Missing Pages base: ${url}`);
  }
}
console.log('Showcase paths, downloadable PDFs, canonical URL and page landmarks verified.');
