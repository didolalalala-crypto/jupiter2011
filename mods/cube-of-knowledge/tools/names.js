// Gives the shortest possible name to every local variable: the more it is used, the shorter. Reads Lua from stdin.
// Two variables may share a name if neither is used where the other one would hide it.
const parse = require(require('path').join(process.env.LUAMIN_DIR || '.', 'node_modules/luaparse')).parse
const src = require('fs').readFileSync(0, 'utf8')
const ast = parse(src, {ranges: true, comments: false})
const vars = [], globals = {}
const add = (id, from, to, scope) => { const v = {refs: [id.range[0]], from, to, len: id.name.length}; vars.push(v); scope[id.name] = v }
const use = (id, scope) => { const v = scope[id.name]; if (v) v.refs.push(id.range[0]); else (globals[id.name] = globals[id.name] || []).push(id.range[0]) }
function block(list, end, outer) {
  const scope = Object.create(outer)
  for (const s of list) stat(s, end, scope)
}
function func(f, scope) {
  const inner = Object.create(scope)
  for (const p of f.parameters) if (p.type === 'Identifier') add(p, f.range[0], f.range[1], inner)
  block(f.body, f.range[1], inner)
}
function stat(s, end, scope) {
  switch (s.type) {
    case 'LocalStatement': s.init.forEach(e => expr(e, scope)); s.variables.forEach(v => add(v, s.range[1], end, scope)); break
    case 'AssignmentStatement': s.init.forEach(e => expr(e, scope)); s.variables.forEach(e => expr(e, scope)); break
    case 'FunctionDeclaration':
      if (s.isLocal) add(s.identifier, s.range[0], end, scope); else if (s.identifier) expr(s.identifier, scope)
      func(s, scope); break
    case 'ForNumericStatement': case 'ForGenericStatement': {
      const heads = s.iterators || [s.start, s.end, s.step].filter(Boolean), inner = Object.create(scope)
      heads.forEach(e => expr(e, scope))
      const from = heads[heads.length - 1].range[1];
      (s.variables || [s.variable]).forEach(v => add(v, from, s.range[1], inner))
      block(s.body, s.range[1], inner); break
    }
    case 'IfStatement': for (const c of s.clauses) { if (c.condition) expr(c.condition, scope); block(c.body, c.range[1], scope) } break
    case 'WhileStatement': expr(s.condition, scope); block(s.body, s.range[1], scope); break
    case 'DoStatement': block(s.body, s.range[1], scope); break
    case 'RepeatStatement': throw new Error('repeat is not supported')
    case 'ReturnStatement': s.arguments.forEach(e => expr(e, scope)); break
    case 'CallStatement': expr(s.expression, scope); break
    case 'BreakStatement': break
    default: throw new Error(s.type)
  }
}
function expr(e, scope) {
  switch (e.type) {
    case 'Identifier': use(e, scope); break
    case 'FunctionDeclaration': func(e, scope); break
    case 'MemberExpression': expr(e.base, scope); break
    case 'IndexExpression': expr(e.base, scope); expr(e.index, scope); break
    case 'CallExpression': expr(e.base, scope); e.arguments.forEach(a => expr(a, scope)); break
    case 'StringCallExpression': expr(e.base, scope); break
    case 'TableCallExpression': expr(e.base, scope); expr(e.arguments, scope); break
    case 'BinaryExpression': case 'LogicalExpression': expr(e.left, scope); expr(e.right, scope); break
    case 'UnaryExpression': expr(e.argument, scope); break
    case 'TableConstructorExpression': for (const f of e.fields) { if (f.type === 'TableKey') expr(f.key, scope); expr(f.value, scope) } break
    case 'StringLiteral': case 'NumericLiteral': case 'BooleanLiteral': case 'NilLiteral': case 'VarargLiteral': break
    default: throw new Error(e.type)
  }
}
block(ast.body, src.length + 1, Object.create(null))
const letters = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_'
const names = [...letters]
for (const a of letters) for (const b of letters + '0123456789') if (!['do', 'if', 'in', 'or'].includes(a + b)) names.push(a + b)
const hit = (refs, v) => refs.some(r => r >= v.from && r < v.to)
const done = {}
vars.sort((a, b) => b.refs.length - a.refs.length || a.refs[0] - b.refs[0])
for (const v of vars) {
  for (const n of names) {
    if (globals[n] && hit(globals[n], v)) continue
    // same name: neither may be used inside the visible area of the other, unless that one starts later and hides it on purpose
    if ((done[n] || []).some(u => u.from < v.to && v.from < u.to && (u.from >= v.from ? hit(v.refs, u) : false || (v.from >= u.from ? hit(u.refs, v) : false)))) continue
    if ((done[n] || []).some(u => u.from === v.from && u.to === v.to)) continue
    v.name = n
    ;(done[n] = done[n] || []).push(v)
    break
  }
}
const edits = []
for (const v of vars) for (const r of v.refs) edits.push([r, v.len, v.name])
edits.sort((a, b) => a[0] - b[0])
let out = '', at = 0
for (const [r, l, n] of edits) { out += src.slice(at, r) + n; at = r + l }
process.stdout.write(out + src.slice(at))
