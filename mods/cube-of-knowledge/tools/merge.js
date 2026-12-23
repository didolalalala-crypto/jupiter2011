// "local a = 1 local b = 2" -> "local a, b = 1, 2" where nothing changes by it. Reads Lua from stdin.
const parse = require(require('path').join(process.env.LUAMIN_DIR || '.', 'node_modules/luaparse')).parse
const src = require('fs').readFileSync(0, 'utf8')
const words = t => new Set(t.replace(/"(?:\\.|[^"\\])*"/g, '').match(/[A-Za-z_]\w*/g) || [])
const edits = []
const text = n => { // luaparse leaves the brackets around (a or b) out of the range
  let [a, b] = n.range
  while (/\(\s*$/.test(src.slice(0, a)) && /^\s*\)/.test(src.slice(b)) && n.inParens) { a = src.lastIndexOf('(', a - 1); b = src.indexOf(')', b) + 1 }
  return src.slice(a, b)
}
function run(list) {
  let k = 0
  while (k < list.length) {
    const group = [], names = new Set()
    while (k < list.length && list[k].type === 'LocalStatement' && list[k].init.length) {
      const s = list[k], full = src.slice(s.range[0], s.range[1]), eq = full.indexOf('=')
      const used = words(full.slice(eq + 1))
      if (group.some(g => g.open) || s.variables.some(v => names.has(v.name)) || [...names].some(n => used.has(n))) break
      group.push({s, vars: full.slice(0, eq).replace(/^local\s+/, '').trim(), init: full.slice(eq + 1).trim(), open: s.variables.length !== s.init.length})
      s.variables.forEach(v => names.add(v.name))
      k++
    }
    if (group.length > 1) edits.push([group[0].s.range[0], group[group.length - 1].s.range[1], 'local ' + group.map(g => g.vars).join(',') + '=' + group.map(g => g.init).join(',')])
    if (!group.length) k++
  }
}
const seen = n => {
  if (!n || typeof n !== 'object') return
  if (Array.isArray(n)) return n.forEach(seen)
  if (Array.isArray(n.body)) run(n.body)
  for (const key in n) if (key !== 'range') seen(n[key])
}
seen(parse(src, {ranges: true, comments: false}))
// inner groups first, so do one level at a time: only edits that contain no other edit
const flat = edits.filter(e => !edits.some(o => o !== e && o[0] >= e[0] && o[1] <= e[1])).sort((a, b) => a[0] - b[0])
let out = '', at = 0
for (const [a, b, t] of flat) { out += src.slice(at, a) + t; at = b }
process.stdout.write(out + src.slice(at))
