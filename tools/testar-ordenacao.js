/**
 * Verifica a ordenação manual dos núcleos.
 * Uso: node tools/testar-ordenacao.js
 */
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');
const i = html.indexOf('function ordenarNucleos');
const j = html.indexOf('\n    }', i);
const codigo = html.slice(i, j + '\n    }'.length) + '\nglobalThis.__t = ordenarNucleos;';

const sandbox = { console };
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(codigo, sandbox);

const ordenar = sandbox.__t;
const falhas = [];
const checar = (nome, ok, detalhe) => {
  console.log(`${ok ? '  OK   ' : '  FALHA'} ${nome}${detalhe ? ' -> ' + detalhe : ''}`);
  if (!ok) falhas.push(nome);
};

const lista = [
  { id: 'c', name: 'Cidade Nova', sortOrder: 30 },
  { id: 'a', name: 'Sede', sortOrder: 10 },
  { id: 'b', name: 'Boqueirão', sortOrder: 20 },
];

const ordenada = ordenar(lista);
checar('ordena por sort_order', ordenada.map((n) => n.id).join('') === 'abc', ordenada.map((n) => n.name).join(' | '));
checar('não altera o array original', lista[0].id === 'c');
checar('não muta os objetos', ordenada[0].sortOrder === 10);

const empate = [
  { id: 'z', name: 'Vila', sortOrder: 0 },
  { id: 'y', name: 'Água Verde', sortOrder: 0 },
  { id: 'x', name: 'Boqueirão', sortOrder: 0 },
];
checar(
  'empate cai para alfabética (pt-BR)',
  ordenar(empate).map((n) => n.name).join('|') === 'Água Verde|Boqueirão|Vila',
  ordenar(empate).map((n) => n.name).join(' | ')
);

checar('lista vazia não quebra', ordenar([]).length === 0);
checar('preserva todos os itens', ordenar(lista).length === 3);

console.log(falhas.length ? `\n${falhas.length} falha(s).` : '\nTudo certo.');
process.exit(falhas.length ? 1 : 0);
