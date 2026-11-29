// EW's sky light in our light-mapped material (features/ew-lightmaps.md, 2026-11-29): UE3 never baked a sky light; it added
// it to every surface as it drew, light-mapped ones too, as the lower and upper sky colours blended by which way the surface
// faces (its world normal's height). XCOM 2's own sky light does not reach our material, so the material carries the term:
//   Emissive = (what it was: diffuse × light map × LMBrightness × Tint) + diffuse × lerp(SkyLower, SkyUpper, N.z × 0.5 + 0.5)
// with SkyUpper and SkyLower vector parameters (black by default: nothing changes where they are not set), N the vertex
// normal in world space (a Transform of tangent space's up). Written into the package by this script, since the SDK editor's
// paste does not reach it from a script; then opened in the editor once, which compiles the material, and saved there.
//   node tools/materials/add-sky.ts <LWX2Lightmap.upk in> <out>
import { readFileSync, writeFileSync } from 'node:fs'
import { openPackage, type Export, type Import, type NameEntry, type NameRef } from '@innonova/upkit/package'
import { Reader, Writer } from '@innonova/upkit/bytes'
import { readTags } from '@innonova/upkit/objects'
import { writePackage } from '@innonova/upkit/writer'

const MATERIAL = 'M_EWLightmappedLit'
const pkg: any = openPackage(new Uint8Array(readFileSync(process.argv[2]!)))
const names: NameEntry[] = []
const imports: Import[] = []
const added: { entry: Export; data: Uint8Array }[] = []
const data = new Map<number, Uint8Array>()
const nameFlags: bigint = pkg.names[pkg.names.findIndex((n: NameEntry) => n.name === 'None')].flags
const allNames = (): NameEntry[] => [...pkg.names, ...names]
const nameIndex = (s: string): number => {
  const i = allNames().findIndex((n) => n.name === s)
  if (i >= 0) return i
  names.push({ name: s, flags: nameFlags })
  return pkg.names.length + names.length - 1
}
const objName = (s: string): NameRef => {
  const m = /^(.*)_(\d+)$/.exec(s)
  return m && !m[2]!.startsWith('0') ? { index: nameIndex(m[1]!), number: Number(m[2]) + 1 } : { index: nameIndex(s), number: 0 }
}
const nm = (r: NameRef) => allNames()[r.index]!.name + (r.number ? '_' + (r.number - 1) : '')
const allImports = (): Import[] => [...pkg.imports, ...imports]
const importPath = (ref: number): string => {
  const i = allImports()[-ref - 1]!
  return (i.outer ? importPath(i.outer) + '.' : '') + nm(i.objectName)
}
const importRef = (path: string, className: string, classPackage = 'Engine'): number => {
  for (let k = 1; k <= allImports().length; k++) if (importPath(-k).toLowerCase() === path.toLowerCase()) return -k
  const parts = path.split('.')
  const outer = parts.length > 1 ? importRef(parts.slice(0, -1).join('.'), 'Package', 'Core') : 0
  imports.push({ classPackage: objName(classPackage), className: objName(className), outer, objectName: objName(parts.at(-1)!) })
  return -(pkg.imports.length + imports.length)
}
const exportName = (k: number) => nm(pkg.exports[k - 1].objectName)
const material = pkg.exports.findIndex((e: Export) => nm(e.objectName) === MATERIAL) + 1
if (material <= 0) throw new Error(`no ${MATERIAL}`)
const inMaterial = (k: number) => pkg.exports[k - 1].outer === material
const find = (name: string) => {
  for (let k = 1; k <= pkg.exports.length; k++) if (inMaterial(k) && exportName(k) === name) return k
  throw new Error(`no ${name} in ${MATERIAL}`)
}
if (pkg.exports.some((e: Export, k: number) => inMaterial(k + 1) && /_Sky/.test(nm(e.objectName)))) throw new Error('the sky term is there already')

interface T { name: string; type: string; struct?: string; enumName?: string; bool?: number; arrayIndex: number; value: Uint8Array }
const bin = (f: (w: Writer) => void) => {
  const w = new Writer()
  f(w)
  return w.done()
}
const parse = (bytes: Uint8Array, start: number) => {
  const r = new Reader(bytes.subarray(start))
  const tags = readTags(r, pkg)
  return {
    head: bytes.subarray(0, start),
    tags: tags.map((t: any): T => ({ name: t.name, type: t.type, struct: t.structName, enumName: t.enumName, bool: t.boolValue, arrayIndex: t.arrayIndex, value: t.value })),
    tail: bytes.subarray(start + r.o),
  }
}
const tagBytes = (tags: T[]) => bin((w) => {
  const nr = (s: string) => {
    const r = objName(s)
    w.i32(r.index).i32(r.number)
  }
  for (const t of tags) {
    nr(t.name)
    nr(t.type)
    w.i32(t.value.length).i32(t.arrayIndex)
    if (t.type === 'StructProperty') nr(t.struct!)
    else if (t.type === 'ByteProperty') nr(t.enumName ?? 'None')
    else if (t.type === 'BoolProperty') w.u8(t.bool ?? 0)
    w.bytes(t.value)
  }
  nr('None')
})
const exportData = (k: number) => pkg.data(k) as Uint8Array
const tObj = (name: string, ref: number): T => ({ name, type: 'ObjectProperty', arrayIndex: 0, value: bin((w) => w.i32(ref)) })
const tFloat = (name: string, f: number): T => ({ name, type: 'FloatProperty', arrayIndex: 0, value: bin((w) => w.f32(f)) })
const tInt = (name: string, n: number): T => ({ name, type: 'IntProperty', arrayIndex: 0, value: bin((w) => w.i32(n)) })
const tBool = (name: string, b: boolean): T => ({ name, type: 'BoolProperty', arrayIndex: 0, bool: b ? 1 : 0, value: new Uint8Array(0) })
const tName = (name: string, value: string): T => ({ name, type: 'NameProperty', arrayIndex: 0, value: bin((w) => { const r = objName(value); w.i32(r.index).i32(r.number) }) })
const tGuid = (name: string): T => ({ name, type: 'StructProperty', struct: 'Guid', arrayIndex: 0, value: crypto.getRandomValues(new Uint8Array(16)) })
const tColor = (name: string, c: number[]): T => ({ name, type: 'StructProperty', struct: 'LinearColor', arrayIndex: 0, value: bin((w) => c.forEach((x) => w.f32(x))) })
/** An expression input: its Expression, the whole output (no mask). */
const tInput = (name: string, ref: number): T => ({ name, type: 'StructProperty', struct: 'ExpressionInput', arrayIndex: 0, value: tagBytes([tObj('Expression', ref)]) })
/** An input of only the colour of a four-component output (a vector parameter's, a texture's): as the editor masks it. */
const tRGB = (name: string, ref: number): T => ({ name, type: 'StructProperty', struct: 'ExpressionInput', arrayIndex: 0, value: tagBytes([tObj('Expression', ref), tInt('Mask', 1), tInt('MaskR', 1), tInt('MaskG', 1), tInt('MaskB', 1)]) })

const NEXT = pkg.exports.length
const ref = (k: number) => NEXT + k + 1
/** The new expressions, in order (each refers to the others by its place: ref(k)). */
const nodes: { name: string; cls: string; tags: T[] }[] = []
const add = (name: string, cls: string, tags: T[], x: number, y: number) => {
  nodes.push({ name, cls, tags: [...tags, tObj('Material', material), tInt('MaterialExpressionEditorX', x), tInt('MaterialExpressionEditorY', y)] })
  return ref(nodes.length - 1)
}
const upper = add('MaterialExpressionVectorParameter_SkyUpper', 'MaterialExpressionVectorParameter', [tColor('DefaultValue', [0, 0, 0, 0]), tName('ParameterName', 'SkyUpper'), tGuid('ExpressionGUID')], 700, 850)
const lower = add('MaterialExpressionVectorParameter_SkyLower', 'MaterialExpressionVectorParameter', [tColor('DefaultValue', [0, 0, 0, 0]), tName('ParameterName', 'SkyLower'), tGuid('ExpressionGUID')], 700, 1000)
const up = add('MaterialExpressionConstant3Vector_SkyUp', 'MaterialExpressionConstant3Vector', [tFloat('B', 1)], 1000, 1150)
const normal = add('MaterialExpressionTransform_SkyNormal', 'MaterialExpressionTransform', [tInput('Input', up)], 850, 1150)
const height = add('MaterialExpressionComponentMask_SkyZ', 'MaterialExpressionComponentMask', [tInput('Input', normal), tBool('B', true)], 700, 1150)
const alpha = add('MaterialExpressionConstantBiasScale_Sky', 'MaterialExpressionConstantBiasScale', [tInput('Input', height), tFloat('Bias', 1), tFloat('Scale', 0.5)], 550, 1150)
const sky = add('MaterialExpressionLinearInterpolate_Sky', 'MaterialExpressionLinearInterpolate', [tRGB('A', lower), tRGB('B', upper), tInput('Alpha', alpha)], 450, 950)
const lit = add('MaterialExpressionMultiply_Sky', 'MaterialExpressionMultiply', [tInput('A', sky), tRGB('B', find('MaterialExpressionTextureSampleParameter2D_0'))], 300, 900)
const emissive = add('MaterialExpressionAdd_Sky', 'MaterialExpressionAdd', [tInput('A', find('MaterialExpressionMultiply_3')), tInput('B', lit)], 150, 800)

// Each as an export of its class (an import where the package has none), its archetype the class's default object.
const classOf = (e: Export) => (e.classIndex < 0 ? nm(allImports()[-e.classIndex - 1]!.objectName) : e.classIndex > 0 ? exportName(e.classIndex) : 'Class')
const sampleOf = (cls: string) => pkg.exports.findIndex((e: Export) => classOf(e) === cls) + 1
const anyExpression = sampleOf('MaterialExpressionMultiply')
for (const n of nodes) {
  const sample = sampleOf(n.cls)
  const over: Partial<Export> = sample > 0 ? {} : {
    classIndex: importRef(`Engine.${n.cls}`, 'Class', 'Core'),
    archetype: importRef(`Engine.Default__${n.cls}`, n.cls),
  }
  const e = pkg.exports[(sample > 0 ? sample : anyExpression) - 1]
  added.push({
    entry: { ...e, outer: material, objectName: objName(n.name), serialSize: 0, serialOffset: 0, exportFlags: 0, netObjects: [], ...over },
    data: bin((w) => { w.i32(-1); w.bytes(tagBytes(n.tags)) }),
  })
}

// The material: its expressions listed, its Emissive through the sum.
const m = parse(exportData(material), 4)
for (const t of m.tags) {
  if (t.name === 'Expressions') {
    const v = new DataView(t.value.buffer, t.value.byteOffset, t.value.byteLength)
    const old = Array.from({ length: v.getInt32(0, true) }, (_, k) => v.getInt32(4 + 4 * k, true))
    t.value = bin((w) => { const all = [...old, ...nodes.map((_, k) => ref(k))]; w.i32(all.length); all.forEach((r) => w.i32(r)) })
  }
  if (t.name === 'EmissiveColor') {
    const inner = parse(t.value, 0)
    const k = inner.tags.findIndex((x) => x.name === 'Expression')
    inner.tags[k] = tObj('Expression', emissive)
    t.value = Uint8Array.from([...tagBytes(inner.tags), ...inner.tail])
  }
}
data.set(material, Uint8Array.from([...m.head, ...tagBytes(m.tags), ...m.tail]))
const out = writePackage(pkg, { data, names, imports, exports: added })
// The editor's thumbnails (an uncooked package's table of them and their data, inside the header): upkit's writer moves the
// header's tail but not the table's offset in the summary nor the offsets in it, and the editor crashed reading them.
const before = pkg.summary
const after: any = openPackage(out).summary
const shift = after.extra[0] - before.extra[0]
if (before.extra[3] && shift) {
  const v = new DataView(out.buffer, out.byteOffset, out.byteLength)
  const at = [...Array(Math.max(0, before.nameOffset - 3)).keys()].filter((o) => v.getInt32(o, true) === before.extra[3])
  if (at.length !== 1) throw new Error(`the thumbnail table's offset found ${at.length} times in the summary`)
  const table = before.extra[3] + shift
  v.setInt32(at[0]!, table, true)
  let o = table
  const count = v.getInt32(o, true)
  o += 4
  const skipString = () => {
    const n = v.getInt32(o, true)
    o += 4 + (n < 0 ? -2 * n : n)
  }
  for (let k = 0; k < count; k++) {
    skipString()
    skipString()
    const off = v.getInt32(o, true)
    if (off > 0) v.setInt32(o, off + shift, true)
    o += 4
  }
  console.log(`${count} thumbnails moved by ${shift}`)
}
writeFileSync(process.argv[3]!, out)
console.log(`${MATERIAL}: ${nodes.length} expressions added, Emissive through ${nodes.at(-1)!.name}`)
