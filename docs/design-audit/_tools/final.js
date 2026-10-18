export const meta = {
  name: 'design-final',
  description: 'Merge per-group components into components.md, cross-feature consistency, adversarial check of the merge',
  phases: [
    { title: 'Merge', detail: 'components.md + global summary' },
    { title: 'Verify', detail: 'independent checks of paths, winners, duplicates' },
    { title: 'Fix', detail: 'apply verified corrections' },
  ],
}

const DA = '/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit'
const APP = '/Users/sameh/Documents/flutter_projects/oil-design-audit'
const BRIEF = `${DA}/_shared/brief.md`
const SOURCES = `every ${DA}/*/_summary.md, ${DA}/*/_components.md, and ${DA}/_groups/*/_summary.md, ${DA}/_groups/*/_components.md`

phase('Merge')
const merged = await agent(
  `Final design-system merge for the oil mobile redesign. Read ${BRIEF} (Autonomy applies — no questions). Invoke design:design-system and design:design-handoff with the Skill tool. Do not Read any images.
Sources: ${SOURCES}; ${DA}/tokens.md; and the "**Winner:**" line + Flutter mapping of every ${DA}/*/*/decision.md (use grep/sed, don't read all in full).

1. Rewrite ${DA}/components.md as the single source of truth for shared components across ALL feature groups: one section per component (deduplicated — later groups often say "same as <group> X" or record amendments; apply the amendments, keep the latest ruling). For each: name, purpose, anatomy, variants, states, tokens (--c-*/--p-*), the existing lib/core/widgets (or lib/app/widgets) file under ${APP} it replaces/extends (real path, or "new: <path>"), and "Used by" (surface ids). Order by build priority: primitives → list/tile/form kits → sheets → feedback states → feature-specific. Start with a short index table (component | kind | replaces | used-by count | effort).
2. Write ${DA}/_global-summary.md: winners roll-up (count per family per group), effort roll-up (S/M/L counts), cross-feature conflicts still open with the recommended resolution, --p-* proposals and which winners rely on each, and ONE consolidated deduplicated list of open questions for the shop owner (≤ 12, each tagged with the surfaces it blocks).
3. Keep it terse: tables and bullets. Light theme only — never reference a dark theme.
Return a short structured report of what you wrote and any conflicts you could not resolve.`,
  { label: 'merge:components', phase: 'Merge' },
)

phase('Verify')
const LENSES = [
  ['paths', `Every lib/... path cited in ${DA}/components.md must exist under ${APP}/ unless marked "new:". Check each with ls. List every broken path with the correct existing file if there is one.`],
  ['winners', `Every surface id in ${DA}/components.md "Used by" lists and in ${DA}/_global-summary.md must exist as ${DA}/<id>/decision.md, and the winner/family stated in _global-summary.md must match that decision.md's "**Winner:**" line. List every mismatch.`],
  ['duplicates', `Find components in ${DA}/components.md that are the same thing under two names, or that contradict each other (radius, height, colour role, label copy), or that contradict ${DA}/tokens.md (only --c-* and --p-* allowed; no raw hex; no dark theme; 700 inks for text on the grey page). List each with the resolution.`],
]
const checks = await parallel(LENSES.map(([lens, task]) => () => agent(
  `Adversarial check (${lens}) of the oil design-system merge. Read-only: do not edit files. ${task} Be skeptical; report only verified problems with evidence. Return a bullet list, or "none".`,
  { label: `verify:${lens}`, phase: 'Verify', effort: 'medium' },
)))

phase('Fix')
const fixed = await agent(
  `Apply these verified corrections to ${DA}/components.md and ${DA}/_global-summary.md (re-check each against the files before editing; skip any that don't hold up):
${checks.filter(Boolean).map((c, i) => `### ${LENSES[i][0]}\n${c}`).join('\n\n')}
Return a 5-line report: what you fixed, what you skipped and why.`,
  { label: 'fix:merge', phase: 'Fix', effort: 'medium' },
)

return { merged, checks, fixed }
