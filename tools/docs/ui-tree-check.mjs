// Checks docs/ui-tree.md, the map of the port's screens, against the code and the click journeys, so it cannot drift:
// - every UI class of the mod (Classes/UI*.uc, the screen listeners aside) is in it: a screen as a node (### `Class`) or a
//   part in the list of parts (`Class` in the "Parts" section);
// - every place the code opens one of the tree's screens from another (class'X'.static.Open…( or Spawn(class'X' in class
//   A) is an arrow in A's node (→ `X`), unless A is a part;
// - each node's Journeys line is what the journeys check: a journey covers a screen when one of its `expect` steps names it
//   (see coverOf). With --fix the Journeys lines are written from that instead of checked.
// - with --walk <index.tsv> (tools/test/nav-walk.sh's, the port's): each room entry the walk clicked opened the screen the
//   tree says (the hub's line for that entry, matched by its words as OCR read them: its arrow, or one step on from it),
//   and the walk came back.
//   node tools/docs/ui-tree-check.mjs [--fix] [--walk logs/nav/port/index.tsv]
// Exit code 1 on any difference, each printed.
import { readFileSync, readdirSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

const root = join(import.meta.dirname, '..', '..')
const docPath = join(root, 'docs', 'ui-tree.md')
const classesDir = join(root, 'LongWarX2', 'Src', 'LongWarX2', 'Classes')
const journeysDir = join(root, 'tools', 'test', 'e2e')
const fix = process.argv.includes('--fix')

let doc = readFileSync(docPath, 'utf8')
const problems = []

// --- The tree: its nodes, their kinds, arrows and Journeys lines; the parts ----------------------------------------
const nodes = new Map()
let current = null
let inParts = false
for (const line of doc.split('\n')) {
  const h = /^### `(\w+)`/.exec(line)
  if (h) {
    current = { name: h[1], kind: '', arrows: new Set(), journeys: null }
    if (nodes.has(h[1])) problems.push(`${h[1]}: two nodes`)
    nodes.set(h[1], current)
    inParts = false
    continue
  }
  if (/^## /.test(line)) {
    current = null
    inParts = /^## Parts/.test(line)
    continue
  }
  if (!current) continue
  const k = /^- \*\*Kind:\*\* (\S+)/.exec(line)
  if (k) current.kind = k[1].replace(/[.,;:]$/, '')
  for (const m of line.matchAll(/→ `(\w+)`/g)) current.arrows.add(m[1])
  const j = /^- \*\*Journeys:\*\* (.*)$/.exec(line)
  if (j) current.journeys = j[1].trim()
}
const parts = new Set()
{
  const m = /^## Parts[\s\S]*?(?=^## |(?![\s\S]))/m.exec(doc)
  if (m) for (const p of m[0].matchAll(/^- `(\w+)`/gm)) parts.add(p[1])
}

// --- The code: the mod's UI classes and where each opens another -----------------------------------------------------
const classes = readdirSync(classesDir).filter((f) => /^UI.*\.uc$/.test(f) && !f.startsWith('UIScreenListener_')).map((f) => f.slice(0, -3))
for (const c of classes)
  if (!nodes.has(c) && !parts.has(c)) problems.push(`${c}: in the code, not in the tree (a node, or a line under Parts)`)
for (const n of nodes.keys())
  if (/^UI(LW|Personnel_LW|Armory_LW)/.test(n) && !classes.includes(n)) problems.push(`${n}: a node, but no such class in the mod`)
for (const c of classes) {
  if (parts.has(c) || !nodes.has(c)) continue
  const src = readFileSync(join(classesDir, c + '.uc'), 'utf8').replace(/\/\/.*$/gm, '').replace(/\/\*[\s\S]*?\*\//g, '')
  const opened = new Set()
  for (const m of src.matchAll(/class'(UI\w+)'\.static\.(Open\w*)\(/g)) opened.add(m[1])
  for (const m of src.matchAll(/Spawn\(class'(UI\w+)'/g)) opened.add(m[1])
  for (const o of opened)
    if (o !== c && nodes.has(o) && !nodes.get(c).arrows.has(o)) problems.push(`${c}: opens ${o} in the code, no arrow to it in its node`)
}

// --- The journeys: which screens each checks --------------------------------------------------------------------------
// A journey's `expect T` (T|U: either) names the screen whose class holds T; where several of the tree's screens hold T
// (fallbacks and parts not counted), the one whose name less its prefix is T; still several or none: a problem (the
// journey's word to be made exact, or the screen added to the tree).
const strip = (n) => n.replace(/^(UIArmory_LW|UIArmory_|UIPersonnel_LW|UILWEW|UILW|UI)/, '')
const screens = [...nodes.values()].filter((n) => n.kind !== 'fallback')
function coverOf(t) {
  const hits = screens.filter((n) => n.name.includes(t))
  if (hits.length === 1) return hits[0].name
  const exact = hits.filter((n) => strip(n.name) === t || n.name === t)
  if (exact.length === 1) return exact[0].name
  return hits.length ? `?ambiguous: ${hits.map((h) => h.name).join(' ')}` : '?none'
}
const covered = new Map()
for (const f of readdirSync(journeysDir).filter((f) => f.endsWith('.txt')).sort()) {
  const j = f.slice(0, -4)
  // (expect <screen>; and waitfor <screen> <s>, which waits for the state line to name it: a screen name, not phase=…)
  const text = readFileSync(join(journeysDir, f), 'utf8')
  const words = [...text.matchAll(/^expect (\S+)/gm), ...text.matchAll(/^waitfor ([A-Z][A-Za-z_]+) \d+/gm)].map((m) => m[1])
  for (const w of words)
    for (const t of w.split('|')) {
      const c = coverOf(t)
      if (c.startsWith('?')) {
        problems.push(`journey ${j}: 'expect ${t}' names ${c.slice(1)} of the tree's screens`)
        continue
      }
      if (!covered.has(c)) covered.set(c, new Set())
      covered.get(c).add(j)
    }
}
const journeysLine = (n) => (covered.has(n) ? [...covered.get(n)].sort().join(', ') : 'none')
for (const n of nodes.values()) {
  if (n.kind === 'fallback') continue
  const want = journeysLine(n.name)
  if (fix) {
    const re = new RegExp('(### `' + n.name + '`[\\s\\S]*?^- \\*\\*Journeys:\\*\\* ).*$', 'm')
    if (re.test(doc)) doc = doc.replace(re, `$1${want}`)
    else problems.push(`${n.name}: no Journeys line to write`)
  } else if (n.journeys === null) problems.push(`${n.name}: no Journeys line`)
  else if (n.journeys !== want) problems.push(`${n.name}: Journeys says "${n.journeys}", the journeys check "${want}"`)
}
if (fix) writeFileSync(docPath, doc)

// --- The walk: what the room entries opened, against the hub's lines --------------------------------------------------
const walkAt = process.argv.indexOf('--walk')
let walked = 0
if (walkAt > 0) {
  const norm = (t) => t.toUpperCase().replace(/[^A-Z]/g, '')
  const hubLines = []
  let inHub = false
  for (const line of doc.split('\n')) {
    if (/^### `/.test(line)) inHub = line.startsWith('### `UILWEWHub`')
    if (inHub && line.includes('→ `')) {
      const label = /^\s*- (.*?) ?(\(.*?\))? ?→/.exec(line)?.[1] ?? ''
      hubLines.push({ label: norm(label), raw: label, greyed: /greyed/.test(line), to: [...line.matchAll(/→ `(\w+)`/g)].map((m) => m[1]) })
    }
  }
  const oneStep = (n) => [n, ...(nodes.get(n)?.arrows ?? [])]
  for (const row of readFileSync(process.argv[walkAt + 1], 'utf8').trim().split('\n').slice(1)) {
    const [room, entry, screen, back] = row.split('\t')
    if (!entry) {
      if (screen !== 'UILWEWHub') problems.push(`walk: ${room}'s tab opened ${screen}, not the hub's room menu`)
      continue
    }
    walked++
    // (The entry's words as read, against each line's label: the longest label whose first eight letters it starts with.)
    const e = norm(entry)
    const line = hubLines.filter((l) => l.label.length >= 4 && (e.startsWith(l.label.slice(0, 8)) || l.label.startsWith(e.slice(0, 8)))).sort((a, b) => b.label.length - a.label.length)[0]
    if (!line) {
      problems.push(`walk: ${room} → ${entry}: no such entry in the hub's node`)
      continue
    }
    // (EW's screens on a 3D panel are under the hub on XCOM 2's 2D stack: the control port reads the hub there.)
    const reach = line.to.flatMap(oneStep)
    // (An entry the line says is greyed for now opens nothing: the hub stays.)
    if (!reach.includes(screen) && !(screen === 'UILWEWHub' && line.greyed) && !(screen === 'UILWEWHub' && line.to.some((t) => /3D panel/.test(doc.split('### `' + t + '`')[1]?.split('\n### ')[0] ?? ''))))
      problems.push(`walk: ${room} → ${entry} opened ${screen}; the tree has ${line.to.join(', ')} for "${line.raw}"`)
    if (back !== 'back') problems.push(`walk: ${room} → ${entry}: not back to the room (${back || 'nothing'})`)
  }
}

const shown = [...nodes.values()].filter((n) => n.kind !== 'fallback')
console.log(`ui-tree: ${walked ? walked + ' walked entries, ' : ''}${nodes.size} screens (${shown.length} on the player's path, ${nodes.size - shown.length} fallbacks), ${parts.size} parts; ${shown.filter((n) => covered.has(n.name)).length} screens checked by journeys`)
for (const p of problems) console.log('  ' + p)
process.exit(problems.length ? 1 : 0)
