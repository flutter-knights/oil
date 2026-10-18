export const meta = {
  name: 'feature-design',
  description: 'Phases 3-6 for one oil feature group: audit, 3 variant families, 3 variants per screen with render loop, judged decision, consistency',
  phases: [
    { title: 'Audit', detail: 'one auditor per screen' },
    { title: 'Directions', detail: 'three cross-screen variant families' },
    { title: 'Variants', detail: '3 builders per screen, render loop' },
    { title: 'Judge', detail: 'UX + Flutter judges, decision.md' },
    { title: 'Consistency', detail: 'cross-screen coherence + components' },
  ],
}

const DA = '/Users/sameh/Documents/flutter_projects/oil-design-audit/docs/design-audit'
const APP = '/Users/sameh/Documents/flutter_projects/oil-design-audit'
const BRIEF = `${DA}/_shared/brief.md`
const GROUP = args.group
const SCREENS = args.screens
const GROUP_DIR = args.groupDir || `${DA}/${GROUP}`
const CONS_SCREENS = args.consistencyScreens || SCREENS.map(s => s.id)
const PRIOR = args.priorNote || ''
const retry = async (make, tries) => { for (let i = 0; i < tries; i++) { try { const r = await make(i); if (r) return r } catch (e) { log(`retry ${i + 1}/${tries}: ${String(e).slice(0, 120)}`) } } return null }

const ISSUES = {
  type: 'object',
  properties: {
    screen: { type: 'string' },
    top_issues: { type: 'array', items: { type: 'object', properties: { priority: { type: 'string', enum: ['P0', 'P1', 'P2'] }, area: { type: 'string' }, issue: { type: 'string' }, evidence: { type: 'string' } }, required: ['priority', 'area', 'issue', 'evidence'] } },
    what_works: { type: 'array', items: { type: 'string' } },
    skills_used: { type: 'array', items: { type: 'string' } },
  },
  required: ['screen', 'top_issues', 'what_works', 'skills_used'],
}

phase('Audit')
const audits = await parallel(SCREENS.map(s => () => agent(
  `Phase 3 — audit the oil Flutter surface \`${s.id}\`. Read ${BRIEF} first and follow it (Autonomy, Image budget, Arabic voice, Skills). If ${DA}/${s.id}/audit.md already exists and is complete, don't redo it: read it and return its structured summary.
${s.notes ? `Scope notes: ${s.notes}` : ''}
Inputs: inventory row(s) ${JSON.stringify(s.rows || [s.id])} in ${DA}/_inventory.json; before images in ${DA}/${s.id}/before/ — Read before/_sheet.png first, then at most 4 single PNGs; if the folder is missing or thin, say so and audit from code; the widget code (files in the inventory rows, plus the lib/core/widgets they compose); ${DA}/tokens.md.

Invoke skills with the Skill tool: design:design-critique, design:accessibility-review, design:ux-copy. Read ${APP}/.claude/rules/widgets.md and theming.md for the real kit and tokens.

Audit axes: visual hierarchy, spacing rhythm, density, alignment · RTL (mirroring, icon direction, Latin digits, mixed AR/Latin bidi for brand names & amounts) · accessibility (WCAG contrast of the real colour pairs — remember 600 fills fail as text on the grey page, use 700 inks; touch targets ≥48dp from widget sizes; text scaling) · Egyptian Arabic microcopy (consistent terms; quote ARB strings from ${APP}/lib/l10n/arb/app_ar.arb) · consistency with sibling screens and tokens. **Light theme only — there is no dark.** Cite evidence as before-image filename or file:line.

Write ${DA}/${s.id}/audit.md: prioritized (P0 blocks the task / P1 costly friction / P2 polish), tables and bullets, ≤ 80 lines; end with "What works" and "Skills used". Return the structured summary.`,
  { label: `audit:${s.id}`, phase: 'Audit', schema: ISSUES, effort: 'high' },
)))
const auditOk = audits.filter(Boolean)
log(`${GROUP}: ${auditOk.length}/${SCREENS.length} audits`)

phase('Directions')
const DIRS = {
  type: 'object',
  properties: {
    families: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          letter: { type: 'string', enum: ['a', 'b', 'c'] },
          name: { type: 'string' },
          thesis: { type: 'string' },
          component_vocabulary: { type: 'array', items: { type: 'string' } },
          per_screen: { type: 'object', additionalProperties: { type: 'string' } },
        },
        required: ['letter', 'name', 'thesis', 'component_vocabulary', 'per_screen'],
      },
    },
  },
  required: ['families'],
}
const dirs = args.directions || (args.directionsFile && await retry(() => agent(`Read ${args.directionsFile} (JSON) and return its families array exactly as stored — no edits.`, { label: `directions-load:${GROUP}`, phase: 'Directions', schema: DIRS, effort: 'low' }), 2)) || await retry(() => agent(
  `Define three variant FAMILIES (a, b, c) for the oil "${GROUP}" redesign. Read ${BRIEF} first (Autonomy applies). Invoke frontend-design:frontend-design with the Skill tool; read ${APP}/.claude/rules/widgets.md.
${PRIOR}
Surfaces: ${SCREENS.map(s => s.id).join(', ')}. Read each ${DA}/<id>/audit.md and look at ${DA}/<id>/before/_sheet.png where it exists (≤ 4 image Reads total — the audits carry the detail). Audit summaries:
${JSON.stringify(auditOk)}

The brand is fixed and light-only, so families differ by information architecture and interaction — density, grouping, what the primary object is, where actions live (inline, swipe, sticky bar, FAB, menu), header/app-bar anatomy, form structure (single scroll vs sectioned vs stepped vs progressive disclosure), sheet vs full screen — NOT by colour or font. All Flutter/Material-3-implementable; keep oil's IA (the 5 tabs, routes, sheets). Each family: a thesis, a named component vocabulary, and a one-to-two-line adaptation per surface id. Genuinely distinct: one dense/power-user (fastest for a busy counter), one the most conservative evolution of today's app, one bolder rethink.

Write ${GROUP_DIR}/_directions.md (mkdir -p first; terse; a section per family with thesis, vocabulary, per-surface table). Return the structured families.`,
  { label: `directions:${GROUP}`, phase: 'Directions', schema: DIRS, effort: 'high' },
), 3)
if (!dirs) throw new Error('directions agent failed')
const fam = Object.fromEntries(dirs.families.map(f => [f.letter, f]))

const BUILT = {
  type: 'object',
  properties: {
    file: { type: 'string' },
    states: { type: 'array', items: { type: 'string' } },
    iterations: { type: 'integer' },
    problems_left: { type: 'array', items: { type: 'string' } },
    proposals_used: { type: 'array', items: { type: 'string' } },
    skills_used: { type: 'array', items: { type: 'string' } },
    summary: { type: 'string' },
  },
  required: ['file', 'states', 'iterations', 'problems_left', 'proposals_used', 'skills_used', 'summary'],
}
const SCORES = {
  type: 'object',
  properties: {
    scores: {
      type: 'array',
      items: {
        type: 'object',
        properties: {
          variant: { type: 'string', enum: ['a', 'b', 'c'] },
          hierarchy: { type: 'integer' }, brand: { type: 'integer' }, rtl: { type: 'integer' }, a11y: { type: 'integer' },
          density: { type: 'integer' }, flutter_cost: { type: 'integer' }, perf: { type: 'integer' },
          notes: { type: 'string' },
        },
        required: ['variant', 'hierarchy', 'brand', 'rtl', 'a11y', 'density', 'flutter_cost', 'perf', 'notes'],
      },
    },
    recommend: { type: 'string', enum: ['a', 'b', 'c'] },
    rationale: { type: 'string' },
    flutter_mapping: { type: 'string' },
  },
  required: ['scores', 'recommend', 'rationale', 'flutter_mapping'],
}

const results = await pipeline(
  SCREENS,
  (s) => parallel(['a', 'b', 'c'].map(L => () => agent(
    `Phase 4+5 — build variant ${L.toUpperCase()} of \`${s.id}\` for the oil redesign. Read ${BRIEF} fully first and obey every hard rule (template, --c/--p variables only, rem text / px else, ≥48px targets, RTL + bdi, ج.م + Latin digits, Flutter-implementable, realistic Egyptian oil-shop data from the real models, light only, Image budget, Write in chunks).
${PRIOR}
${s.notes ? `Scope notes: ${s.notes}` : ''}
Your family (${L}): "${fam[L].name}" — ${fam[L].thesis}
Component vocabulary: ${fam[L].component_vocabulary.join('; ')}
Adaptation for this surface: ${fam[L].per_screen[s.id] || 'derive from the thesis'}
Full directions: ${GROUP_DIR}/_directions.md (don't copy the other families).
Audit to answer: ${DA}/${s.id}/audit.md — fix its P0/P1 issues, keep its "What works".
Before images: ${DA}/${s.id}/before/_sheet.png. Code + models: inventory row(s) ${JSON.stringify(s.rows || [s.id])} in ${DA}/_inventory.json (read the model files for real field names and value shapes). Icons: ${DA}/_shared/icons.md.
Required states (one <section data-state> each): ${s.states}. Use the exact state keys before any parenthesis. A bottom sheet or dialog is drawn over its dimmed host screen inside the device frame.

Invoke with the Skill tool: frontend-design:frontend-design (mandatory — do its plan → review-against-brief step briefly in iter-${L}.md before coding), design:ux-copy.

If ${DA}/${s.id}/variant-${L}.html and iter-${L}.md already exist (an earlier attempt was cut off), continue from them instead of starting over. Write ${DA}/${s.id}/variant-${L}.html in chunks per the brief's "Write in chunks" rule (cp ${DA}/_shared/template.html first, set <title>${s.id} — variant ${L.toUpperCase()}). Then the loop from the brief: render all states (light), populated at 1.3×, --full for long screens; Read the --sheet PNGs; critique against audit + rubric; fix; re-render. Max 3 iterations. Log in ${DA}/${s.id}/iter-${L}.md. Do not touch other variants' files.
Return the structured result.`,
    { label: `build:${s.id}:${L}`, phase: 'Variants', schema: BUILT, effort: 'high' },
  ))),
  (built, s) => parallel([
    ['ux', `UX/visual judge. Score hierarchy & scannability, brand consistency, RTL correctness, accessibility, density fit for a busy shopkeeper (and best-estimate flutter_cost/perf). Look at light + the 1.3× text-scale render + every state. Invoke design:design-critique and design:accessibility-review with the Skill tool. flutter_mapping: "n/a".`],
    ['flutter', `Flutter-implementation judge. Score flutter_cost (5 = cheapest) and perf risk (5 = safest) rigorously by mapping every element to Material 3 widgets; check ${APP}/lib/core/widgets and lib/app/widgets for reuse — name real files. Best-estimate the other axes. Invoke design:design-handoff and flutter-build-responsive-layout with the Skill tool. flutter_mapping: for EACH variant a widget-tree outline, reused kit widgets (paths), new shared components needed, effort S/M/L.`],
  ].map(([lens, task]) => () => agent(
    `Phase 6 judge for \`${s.id}\` (oil redesign). Read ${BRIEF} (rubric + rules; Autonomy + Image budget apply). ${task}
${PRIOR}
Variants: ${DA}/${s.id}/variant-{a,b,c}.html with renders in ${DA}/${s.id}/renders/ — Read each variant's newest plain --sheet.png only (not --sheet-full / --sheet-ts; those are tall) plus at most 1 single render per variant; ≤6 image Reads total. Audit: ${DA}/${s.id}/audit.md. Builder reports: ${JSON.stringify((built || []).filter(Boolean).map(b => ({ file: b.file, states: b.states, problems_left: b.problems_left, proposals_used: b.proposals_used, summary: b.summary })))}
Penalize hard-rule violations (raw hex, px text, <48px targets, web-only effects, invented features, broken RTL/bidi, missing required state, inconsistency with prior shared components, a dark theme). Integer scores 1-5. Recommend one winner. Be adversarial.`,
    { label: `judge:${lens}:${s.id}`, phase: 'Judge', schema: SCORES, effort: 'high' },
  ))).then(judges => ({ built, judges })),
  ({ built, judges }, s) => agent(
    `Write the Phase 6 decision for \`${s.id}\`. Read ${BRIEF}.
Judges (UX first, then Flutter): ${JSON.stringify(judges)}
Builders: ${JSON.stringify(built)}

1. Write ${DA}/${s.id}/decision.md:
   - Rubric table (rows = variants a/b/c, columns = 7 axes + total). UX judge for hierarchy/brand/rtl/a11y/density; Flutter judge for flutter_cost/perf.
   - A line exactly: **Winner:** variant-x  (lowercase; highest total unless the judges give a stronger reason — say why if you deviate). Then a 3–5 line justification and the best idea to graft from a runner-up.
   - Flutter mapping for the winner: widget tree outline, existing kit widgets to reuse (paths under ${APP}/lib/core/widgets), new shared components needed, --p-* proposals relied on.
   - Estimated effort: S / M / L.
2. Merge ${DA}/${s.id}/iter-a.md, iter-b.md, iter-c.md into ${DA}/${s.id}/iterations.md ("## Variant A/B/C"), then delete the iter files.
3. Append exactly one line to ${DA}/progress.md with a shell append (>>): "- ${s.id}: winner <x>, effort <S/M/L>".
Return one line: "<id>: winner <x> (<total>/35), effort <S/M/L>".`,
    { label: `decide:${s.id}`, phase: 'Judge', effort: 'medium' },
  ),
)
const decided = results.filter(Boolean)
log(`${GROUP}: ${decided.length}/${SCREENS.length} decisions`)

phase('Consistency')
const summary = await retry(() => agent(
  `Consistency pass for the oil "${GROUP}" redesign. Read ${BRIEF} and ${GROUP_DIR}/_directions.md. Invoke design:design-system and design:design-critique with the Skill tool.
${PRIOR}
Decisions: ${JSON.stringify(decided)}. Read every decision.md of: ${CONS_SCREENS.join(', ')}; look at the winners' variant-x--populated.png (≤ 6 image Reads).

1. Check the winners compose into one coherent group AND with any prior group's winners/components: list-row/tile anatomy, chips, section headers, form fields + footer, sheets, empty/error/loading, app bar, segmented control, FAB. List conflicts and the resolution (which pattern wins, or a graft). Do not edit variant files.
2. Write ${GROUP_DIR}/_summary.md: winners table (surface | winner | family | score | effort), conflicts + resolutions, open questions for the owner (≤5).
3. Write ${GROUP_DIR}/_components.md: components that emerged across these winners — name, purpose, anatomy, states, tokens, which existing lib/core/widgets file it replaces/extends (path), used by which surfaces; mark "same as <prior group> <name>" where it reuses one.
Return a 5-line summary.`,
  { label: `consistency:${GROUP}`, phase: 'Consistency', effort: 'high' },
), 2)

return { group: GROUP, decided, summary }
