// Lua checker for the addon. WoW can't be run outside the game, so this catches
// typos before loading. It does three things for every .lua file:
//   1. syntax check (Lua 5.1, what WoW uses)
//   2. lists accidental global writes (a missing "local" leaks a global)
//   3. lists locals used before they are declared (reads as a nil global)
//
// One-time setup (needs Node.js):   cd tools && npm install luaparse
// Run from the repo root:           node tools/check-lua.js JackiesForeverSuite
const fs = require('fs'), path = require('path');
const luaparse = require('luaparse');

const root = process.argv[2] || 'JackiesForeverSuite';
const ALLOWED_GLOBAL_WRITES = new Set(['JackiesForeverSuiteDB', 'SLASH_JACKIESFOREVERSUITE1', 'SLASH_JACKIESFOREVERSUITE2', 'SLASH_JFSSEAL1', 'SLASH_JFSDOT1']);

function walk(dir, out) {
  for (const f of fs.readdirSync(dir)) {
    const p = path.join(dir, f);
    if (fs.statSync(p).isDirectory()) walk(p, out);
    else if (p.endsWith('.lua')) out.push(p);
  }
  return out;
}

let problems = 0;
for (const file of walk(root, [])) {
  const rel = path.relative(root, file);
  let ast;
  try {
    ast = luaparse.parse(fs.readFileSync(file, 'utf8'), { luaVersion: '5.1', scope: true });
  } catch (e) {
    problems++;
    console.log('SYNTAX  ' + rel + ': ' + e.message);
    continue;
  }
  const declared = new Set(), globalReads = new Set(), globalWrites = new Set();
  (function visit(n) {
    if (!n || typeof n !== 'object') return;
    if (Array.isArray(n)) return n.forEach(visit);
    if (n.type === 'LocalStatement') n.variables.forEach(v => declared.add(v.name));
    if (n.type === 'FunctionDeclaration' && n.isLocal && n.identifier) declared.add(n.identifier.name);
    if (n.type === 'AssignmentStatement') {
      for (const v of n.variables) if (v.type === 'Identifier' && v.isLocal === false) globalWrites.add(v.name);
    }
    if (n.type === 'Identifier' && n.isLocal === false) globalReads.add(n.name);
    for (const k of Object.keys(n)) if (k !== 'globals' && k !== 'scope') visit(n[k]);
  })(ast);
  for (const w of globalWrites) {
    if (!ALLOWED_GLOBAL_WRITES.has(w)) { problems++; console.log('GLOBAL  ' + rel + ': writes global "' + w + '" (missing local?)'); }
  }
  for (const r of globalReads) {
    if (declared.has(r)) { problems++; console.log('ORDER   ' + rel + ': "' + r + '" is used before its local is declared'); }
  }
}
console.log(problems ? problems + ' problem(s)' : 'all files OK');
process.exitCode = problems ? 1 : 0;
