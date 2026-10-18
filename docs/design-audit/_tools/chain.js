export const meta = {
  name: 'design-chain',
  description: 'Run oil feature-design groups one after another (one lane of the design queue)',
  phases: [{ title: 'Groups', detail: 'feature-design per group, sequential' }],
}

const SCRIPT = '/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit/_tools/feature-design.js'
phase('Groups')
const out = []
for (const g of args.groups) {
  log(`start ${g.group} (${g.screens.length} surfaces)`)
  try {
    const r = await workflow({ scriptPath: SCRIPT }, g)
    out.push({ group: g.group, decided: r && r.decided, summary: r && r.summary })
    log(`done ${g.group}: ${(r && r.decided || []).length}/${g.screens.length}`)
  } catch (e) {
    out.push({ group: g.group, error: String(e).slice(0, 300) })
    log(`FAILED ${g.group}: ${String(e).slice(0, 160)}`)
  }
}
return out
