/**
 * Testa o filtro por período dos pedidos.
 * Uso: node tools/testar-periodo.js
 */
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');

function trecho(inicio, fim) {
  const i = html.indexOf(inicio);
  if (i < 0) throw new Error('marcador inicial não encontrado: ' + inicio);
  const j = html.indexOf(fim, i);
  if (j < 0) throw new Error('marcador final não encontrado: ' + fim);
  return html.slice(i, j + fim.length);
}

const codigo = [
  trecho('function parseOrderTimestamp(valor) {', '\n    }'),
  trecho('function periodoPedidoRange() {', '\n    }'),
  '\tglobalThis.__t = { parseOrderTimestamp, periodoPedidoRange };',
].join('\n');

// ---------- Stubs ----------
const valores = { 'filter-order-periodo': 'mes_atual', 'filter-order-de': '', 'filter-order-ate': '' };
const sandbox = {
  console,
  document: {
    getElementById: (id) => (id in valores ? { value: valores[id] } : null),
  },
};
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(codigo, sandbox, { filename: 'periodo.js' });

const { parseOrderTimestamp, periodoPedidoRange } = sandbox.__t;

const falhas = [];
const checar = (nome, ok, detalhe) => {
  console.log(`${ok ? '  OK   ' : '  FALHA'} ${nome}${detalhe ? ' -> ' + detalhe : ''}`);
  if (!ok) falhas.push(nome);
};

const fmt = (d) => (d ? d.toISOString().slice(0, 10) : 'null');

// 1) Leitura do timestamp no formato do site (dd/mm/aaaa hh:mm)
const t = parseOrderTimestamp('11/12/2026 14:30');
checar(
  'lê dd/mm/aaaa hh:mm',
  t && t.getFullYear() === 2026 && t.getMonth() === 11 && t.getDate() === 11 && t.getHours() === 14,
  t ? t.toString() : 'null'
);
checar('texto inválido vira null', parseOrderTimestamp('Exemplo') === null);
checar('vazio vira null', parseOrderTimestamp('') === null);

const hoje = new Date();

// 2) Mês atual (padrão)
valores['filter-order-periodo'] = 'mes_atual';
let r = periodoPedidoRange();
checar('mês atual começa no dia 1', r.de && r.de.getDate() === 1);
checar('mês atual no mês correto', r.de.getMonth() === hoje.getMonth());
checar('mês atual termina no último dia', r.ate && r.ate.getDate() === new Date(hoje.getFullYear(), hoje.getMonth() + 1, 0).getDate());
checar('mês atual não é "todo"', r.todo === false);

// 3) Mês passado
valores['filter-order-periodo'] = 'mes_passado';
r = periodoPedidoRange();
const mesPassado = new Date(hoje.getFullYear(), hoje.getMonth() - 1, 1);
checar('mês passado começa no dia 1', r.de && r.de.getDate() === 1);
checar('mês passado no mês anterior', r.de.getMonth() === mesPassado.getMonth());

// 4) Últimos N dias
['ultimos_7', 'ultimos_30', 'ultimos_90'].forEach((valor) => {
  valores['filter-order-periodo'] = valor;
  const rr = periodoPedidoRange();
  const dias = valor === 'ultimos_7' ? 7 : valor === 'ultimos_30' ? 30 : 90;
  const diff = Math.round((rr.ate - rr.de) / 86400000);
  checar(`${valor} cobre ${dias} dias`, diff === dias, `diferença ${diff} dias`);
});

// 5) Todo o período
valores['filter-order-periodo'] = 'todo';
r = periodoPedidoRange();
checar('todo o período sem limites', r.todo === true && r.de === null && r.ate === null);

// 6) Personalizado
valores['filter-order-periodo'] = 'personalizado';
valores['filter-order-de'] = '2026-01-05';
valores['filter-order-ate'] = '2026-02-20';
r = periodoPedidoRange();
checar('personalizado usa a data inicial', r.de.getFullYear() === 2026 && r.de.getMonth() === 0 && r.de.getDate() === 5, r.de.toString());
checar('personalizado usa a data final', r.ate.getFullYear() === 2026 && r.ate.getMonth() === 1 && r.ate.getDate() === 20, r.ate.toString());

valores['filter-order-de'] = '';
valores['filter-order-ate'] = '';
r = periodoPedidoRange();
checar('personalizado vazio não limita', r.de === null && r.ate === null);

console.log(falhas.length ? `\n${falhas.length} falha(s).` : '\nTudo certo.');
process.exit(falhas.length ? 1 : 0);
