/**
 * Testa a colagem de imagens (Ctrl+V) sem navegador.
 * Uso: node tools/testar-colagem.js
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
  trecho('const CAMPOS_COLA = [', '];'),
  trecho('function arquivosColados(evento, aceitaPdf) {', '\n    }'),
  trecho('function aplicarColagemNoCampo(campo, arquivos) {', '\n    }'),
].join('\n\tglobalThis.__t = { CAMPOS_COLA, arquivosColados, aplicarColagemNoCampo };');

// ---------- Stubs ----------
const toasts = [];
const inputs = {};

function fakeInput(id, multiple) {
  const el = {
    id,
    multiple,
    files: [],
    value: '',
    handlers: [],
    addEventListener(tipo, fn) {
      if (tipo === 'change') this.handlers.push(fn);
    },
    dispatchEvent() {
      this.handlers.forEach((h) => h({ type: 'change' }));
      return true;
    },
    insertAdjacentElement() {
      return null;
    },
  };
  inputs[id] = el;
  return el;
}

class FakeDataTransfer {
  constructor() {
    this.files = [];
    this.items = { add: (file) => this.files.push(file) };
  }
}

const sandbox = {
  console,
  document: { getElementById: (id) => inputs[id] || null },
  DataTransfer: FakeDataTransfer,
  Event: class {
    constructor(tipo) {
      this.type = tipo;
    }
  },
  URL: { createObjectURL: () => 'blob:x', revokeObjectURL: () => {} },
  showToast: (msg) => toasts.push(msg),
  garantirPreviewCola: () => ({ classList: { remove() {} }, querySelector: () => null }),
};
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(codigo, sandbox, { filename: 'colagem.js' });

const { CAMPOS_COLA, arquivosColados, aplicarColagemNoCampo } = sandbox.__t;

const falhas = [];
const checar = (nome, ok, detalhe) => {
  console.log(`${ok ? '  OK   ' : '  FALHA'} ${nome}${detalhe ? ' -> ' + detalhe : ''}`);
  if (!ok) falhas.push(nome);
};

function item(tipo, nome) {
  return {
    kind: 'file',
    type: tipo,
    getAsFile: () => ({ name: nome, type: tipo, size: 1000 }),
  };
}

const eventoImagem = { clipboardData: { items: [item('image/png', 'print.png')] } };
const eventoTexto = { clipboardData: { items: [{ kind: 'string', type: 'text/plain' }] } };
const eventoPdf = { clipboardData: { items: [item('application/pdf', 'nota.pdf')] } };

checar('extrai imagem do clipboard', arquivosColados(eventoImagem, false).length === 1);
checar('ignora texto puro', arquivosColados(eventoTexto, false).length === 0);
checar('ignora PDF fora do comprovante', arquivosColados(eventoPdf, false).length === 0);
checar('aceita PDF no comprovante', arquivosColados(eventoPdf, true).length === 1);

fakeInput('ev-foto', false);
let disparos = 0;
inputs['ev-foto'].addEventListener('change', () => {
  disparos++;
});
const campoUnico = CAMPOS_COLA.find((c) => c.id === 'ev-foto');
checar('colagem simples aplica arquivo', aplicarColagemNoCampo(campoUnico, [item('image/png', 'a.png').getAsFile()]));
checar('input recebeu 1 arquivo', inputs['ev-foto'].files.length === 1);
checar('disparou change', disparos === 1, String(disparos));

fakeInput('nuc-fotos', true);
const campoMulti = CAMPOS_COLA.find((c) => c.id === 'nuc-fotos');
aplicarColagemNoCampo(campoMulti, [item('image/jpeg', '1.jpg').getAsFile()]);
checar('primeira colagem em campo múltiplo', inputs['nuc-fotos'].files.length === 1);
aplicarColagemNoCampo(campoMulti, [
  item('image/jpeg', '2.jpg').getAsFile(),
  item('image/jpeg', '3.jpg').getAsFile(),
  item('image/jpeg', '4.jpg').getAsFile(),
]);
checar('respeita o limite de 3 fotos', inputs['nuc-fotos'].files.length === 3, String(inputs['nuc-fotos'].files.length));

checar('campo inexistente não quebra', aplicarColagemNoCampo({ id: 'nao-existe' }, []) === false);
checar('avisou o usuário', toasts.length > 0, toasts[0]);

console.log(falhas.length ? `\n${falhas.length} falha(s).` : '\nTudo certo.');
process.exit(falhas.length ? 1 : 0);
