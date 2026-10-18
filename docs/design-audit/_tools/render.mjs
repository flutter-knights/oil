import { chromium } from 'playwright-core';
import { resolve, dirname, basename, join } from 'node:path';
import { mkdirSync } from 'node:fs';
import { pathToFileURL, fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

const args = process.argv.slice(2);
const valued = new Set(['--states', '--themes', '--scales', '--out']);
const opt = (name, fallback) => {
  const i = args.indexOf(`--${name}`);
  return i === -1 ? fallback : args[i + 1];
};
const files = args.filter((a, i) => !a.startsWith('--') && !valued.has(args[i - 1]));
const states = opt('states', 'populated,empty,loading').split(',');
const themes = opt('themes', 'light').split(',');
const scales = opt('scales', '1').split(',').map(Number);
const full = args.includes('--full');

if (!files.length) {
  console.error('usage: node render.mjs <variant.html>... [--states populated,empty,loading] [--themes light] [--scales 1,1.3] [--out dir] [--full]');
  process.exit(1);
}

const browser = await chromium.launch({ channel: 'chrome' });
const context = await browser.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 1, locale: 'ar-EG' });
const page = await context.newPage();
const problems = [];
page.on('console', (m) => m.type() === 'error' && problems.push(`console: ${m.text()}`));
page.on('pageerror', (e) => problems.push(`pageerror: ${e.message}`));
page.on('requestfailed', (r) => problems.push(`failed: ${r.url()}`));

for (const file of files) {
  const abs = resolve(file);
  const outDir = resolve(opt('out', join(dirname(abs), 'renders')));
  mkdirSync(outDir, { recursive: true });
  const stem = basename(abs, '.html');
  const written = [];
  for (const state of states) {
    for (const theme of themes) {
      for (const scale of scales) {
        const url = `${pathToFileURL(abs).href}?render=1&state=${state}&theme=${theme}${full ? '&full=1' : ''}`;
        await page.goto(url, { waitUntil: 'networkidle' });
        await page.evaluate((ts) => { document.documentElement.style.fontSize = `${16 * ts}px`; }, scale);
        await page.evaluate(() => document.fonts.ready);
        const present = await page.evaluate((s) => !!document.querySelector(`[data-state="${s}"]`), state);
        if (!present) { problems.push(`${stem}: no [data-state="${state}"]`); continue; }
        const tag = `${stem}/${state}/${theme}@${scale}`;
        const check = await page.evaluate(() => {
          const loaded = (fam) => [...document.fonts].some((f) => f.family.replace(/"/g, '') === fam && f.status === 'loaded');
          const overflowX = document.documentElement.scrollWidth > 390;
          const clipped = [...document.querySelectorAll('.is-active *')].filter((el) => {
            const cs = getComputedStyle(el);
            return el.children.length === 0 && el.textContent.trim() && el.scrollWidth > el.clientWidth + 1 && cs.overflow !== 'visible' && cs.textOverflow !== 'ellipsis';
          }).length;
          return { cairo: loaded('Cairo'), overflowX, clipped };
        });
        if (!check.cairo) problems.push(`${tag}: Cairo not loaded`);
        if (check.overflowX) problems.push(`${tag}: horizontal overflow`);
        if (check.clipped) problems.push(`${tag}: ${check.clipped} text nodes clipped without ellipsis`);
        const suffix = `${theme === 'light' ? '' : `--${theme}`}${scale === 1 ? '' : `--ts${scale}`}`;
        const out = join(outDir, `${stem}--${state}${suffix}.png`);
        await page.screenshot({ path: out, fullPage: full });
        written.push(out);
        console.log(out);
      }
    }
  }
  if (written.length > 1) {
    const sheet = join(outDir, `${stem}--sheet${full ? '-full' : ''}${scales.some((x) => x !== 1) ? '-ts' : ''}.png`);
    spawnSync('python3', [join(dirname(fileURLToPath(import.meta.url)), 'sheet.py'), '--w', '260', '--cols', '6', sheet, ...written], { stdio: 'ignore' });
    console.log(`sheet: ${sheet}`);
  }
}

await browser.close();
if (problems.length) {
  console.error('\nPROBLEMS:\n' + [...new Set(problems)].join('\n'));
  process.exitCode = 2;
}
