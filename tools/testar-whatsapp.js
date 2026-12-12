/**
 * Verifica o link de WhatsApp gerado pelo card de núcleo.
 * Uso: node tools/testar-whatsapp.js
 */
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');
const i = html.indexOf('function buildWhatsAppUrl');
const j = html.indexOf('\n    }', i);
const codigo = html.slice(i, j + '\n    }'.length);

const sandbox = { console };
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(codigo, sandbox);

const url = sandbox.buildWhatsAppUrl(
  '(41) 96321-6322',
  'Olá! Vim pelo site da Associação de Capoeira Arte e Raça e gostaria de saber mais sobre as aulas e horários no núcleo Sede Sítio Cercado — Curitiba.'
);

const esperado = 'https://wa.me/5541963216322?text=';
const falhas = [];
const checar = (nome, ok, detalhe) => {
  console.log(`${ok ? '  OK   ' : '  FALHA'} ${nome}${detalhe ? ' -> ' + detalhe : ''}`);
  if (!ok) falhas.push(nome);
};

console.log('Link gerado:\n' + decodeURIComponent(url).replace('?text=', '\n  texto: ') + '\n');
checar('prefixo do wa.me', url.startsWith(esperado), url.slice(0, 40));
checar('mensagem tem o nome do núcleo', decodeURIComponent(url).includes('Sede Sítio Cercado'));
checar('acentos preservados', decodeURIComponent(url).includes('Olá'));
checar('telefone sem máscara', !url.includes('(') && !url.includes('-') && !url.includes(' '));
checar('número já com 55 não duplica', sandbox.buildWhatsAppUrl('5541963216322', 'oi') === 'https://wa.me/5541963216322?text=oi');
checar('sem telefone retorna vazio', sandbox.buildWhatsAppUrl('', 'oi') === '');

console.log(falhas.length ? `\n${falhas.length} falha(s).` : '\nTudo certo.');
process.exit(falhas.length ? 1 : 0);
