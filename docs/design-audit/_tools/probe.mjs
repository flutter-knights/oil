import { chromium } from 'playwright-core';
import { resolve } from 'node:path';
import { readFileSync, readdirSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { homedir } from 'node:os';

const args = process.argv.slice(2);
const opt = (name, fallback) => {
  const i = args.indexOf(`--${name}`);
  return i === -1 ? fallback : args[i + 1];
};
const file = args[0];
const states = opt('states', 'populated').split(',');
const themes = opt('themes', 'light').split(',');
const probes = opt('probes', 'rtl,core,heuristics,perception').split(',');

if (!file || file.startsWith('--')) {
  console.error('usage: node probe.mjs <variant.html> [--states a,b] [--themes light,dark] [--probes rtl,core,heuristics,perception]');
  process.exit(1);
}

const base = resolve(homedir(), '.claude/plugins/cache/anthropic-plugin-directory/ux-ui-audit');
const version = readdirSync(base).filter((d) => !d.startsWith('.')).sort().pop();
const scriptDir = resolve(base, version, 'scripts');

const browser = await chromium.launch({ channel: 'chrome' });
const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, locale: 'ar-EG' });
const page = await context.newPage();
const out = {};
for (const state of states) {
  for (const theme of themes) {
    const url = `${pathToFileURL(resolve(file)).href}?render&state=${state}&theme=${theme}`;
    await page.goto(url);
    await page.evaluate(() => document.fonts.ready);
    const key = `${state}--${theme}`;
    out[key] = {};
    for (const p of probes) {
      const src = readFileSync(resolve(scriptDir, `probe-${p}.js`), 'utf8');
      try {
        const raw = await page.evaluate(src);
        out[key][p] = typeof raw === 'string' ? JSON.parse(raw) : raw;
      } catch (e) {
        out[key][p] = { error: String(e).slice(0, 300) };
      }
    }
  }
}
await browser.close();
process.stdout.write(JSON.stringify(out, null, 1));
