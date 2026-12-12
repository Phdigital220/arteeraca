/** Confere o balanceamento de tags estruturais no index.html. */
const fs = require('fs');
const html = fs.readFileSync(require('path').join(__dirname, '..', 'index.html'), 'utf8');

let erros = 0;
const tags = ['div', 'form', 'section', 'article', 'main', 'body', 'html'];
for (const tag of tags) {
  const abre = (html.match(new RegExp(`<${tag}\\b`, 'gi')) || []).length;
  const fecha = (html.match(new RegExp(`</${tag}>`, 'gi')) || []).length;
  const ok = abre === fecha;
  if (!ok) erros++;
  console.log(`${ok ? '  OK   ' : '  FALHA'} <${tag}>: ${abre} aberturas, ${fecha} fechamentos`);
}

// Modais convertidos
const modais = ['nucleo-form-panel', 'event-form-panel', 'product-form-panel', 'sponsors-form-panel'];
for (const id of modais) {
  const i = html.indexOf(`<div id="${id}"`);
  const trecho = html.slice(i, i + 400);
  const temRole = /role="dialog"/.test(trecho);
  const temScroll = html.slice(i, i + 3000).includes('modal-scroll');
  console.log(`${temRole && temScroll ? '  OK   ' : '  FALHA'} ${id}: role=dialog=${temRole}, área de scroll=${temScroll}`);
  if (!temRole || !temScroll) erros++;
}

const sticky = (html.match(/sticky bottom-0/g) || []).length;
console.log(`\nRodapés fixos (sticky bottom-0): ${sticky}`);

console.log(erros ? `\n${erros} problema(s).` : '\nEstrutura OK.');
process.exit(erros ? 1 : 0);
