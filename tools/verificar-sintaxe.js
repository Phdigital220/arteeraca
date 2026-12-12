const fs = require('fs');
const path = require('path');
const vm = require('vm');

const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');
const blocks = [...html.matchAll(/<script(?![^>]*\bsrc=)[^>]*>([\s\S]*?)<\/script>/g)].map((m) => m[1]);

let erros = 0;
blocks.forEach((code, i) => {
  if (!code.trim()) return;
  try {
    new vm.Script(code, { filename: `inline-script-${i + 1}.js` });
    console.log(`bloco ${i + 1}: OK (${code.split('\n').length} linhas)`);
  } catch (e) {
    erros++;
    console.log(`bloco ${i + 1}: ERRO -> ${e.message}`);
  }
});

console.log(erros ? `\n${erros} bloco(s) com erro de sintaxe.` : '\nSintaxe OK em todos os blocos.');
process.exit(erros ? 1 : 0);
