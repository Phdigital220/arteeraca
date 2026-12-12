/**
 * Verifica o escopo de acesso do professor logado (por professor e por núcleo).
 * Uso: node tools/testar-escopo.js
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
  trecho('function escopoDoAdminLogado() {', '\n    }'),
  trecho('function nucleosDoAdminLogado() {', '\n    }'),
  trecho('function normalizarNomeProfessor(valor) {', '\n    }'),
  trecho('function alunoNoEscopoDoAdmin(aluno) {', '\n    }'),
  '\tglobalThis.__t = { escopoDoAdminLogado, nucleosDoAdminLogado, normalizarNomeProfessor, alunoNoEscopoDoAdmin };',
].join('\n');

const admin = { current: null };
const sandbox = {
  console,
  state: {
    teachers: [
      { id: 'prof-a', name: 'Mestre Emílio' },
      { id: 'prof-b', name: 'Professor Chorão' },
    ],
  },
  getCurrentAdminObj: () => admin.current,
};
sandbox.globalThis = sandbox;
vm.createContext(sandbox);
vm.runInContext(codigo, sandbox, { filename: 'escopo.js' });

const { escopoDoAdminLogado, nucleosDoAdminLogado, normalizarNomeProfessor, alunoNoEscopoDoAdmin } = sandbox.__t;

const falhas = [];
const checar = (nome, ok, detalhe) => {
  console.log(`${ok ? '  OK   ' : '  FALHA'} ${nome}${detalhe ? ' -> ' + detalhe : ''}`);
  if (!ok) falhas.push(nome);
};

const doEmilio = { id: '1', name: 'Aluno A', teacher: 'Mestre Emílio', nucleo: 'Sede Sítio Cercado' };
const doChorao = { id: '2', name: 'Aluno B', teacher: 'Professor Chorão', nucleo: 'Associação do Saquarema' };

admin.current = { email: 'mestre@x.com', isPrimary: true, teacherId: '', nucleos: [] };
checar('principal vê tudo', alunoNoEscopoDoAdmin(doChorao) === true);
checar('principal sem escopo', escopoDoAdminLogado().tipo === 'tudo');

admin.current = { email: 'emilio@x.com', isPrimary: false, teacherId: 'prof-a', nucleos: [] };
checar('vínculo identificado', escopoDoAdminLogado().tipo === 'professor');
checar('nome do professor resolvido', escopoDoAdminLogado().professor === 'Mestre Emílio');
checar('vê aluno do próprio professor', alunoNoEscopoDoAdmin(doEmilio) === true);
checar('não vê aluno de outro professor', alunoNoEscopoDoAdmin(doChorao) === false);

const outroProfessor = { id: 'prof-b', name: 'Professor Chorão', teacher: '', isTeacher: true, nucleo: 'Associação do Saquarema' };
const proprioCadastro = { id: 'prof-a', name: 'Mestre Emílio', teacher: '', isTeacher: true, nucleo: 'Sede Sítio Cercado' };
checar('não vê cadastro de outro professor', alunoNoEscopoDoAdmin(outroProfessor) === false);
checar('vê o próprio cadastro', alunoNoEscopoDoAdmin(proprioCadastro) === true);
checar('escopo expõe o teacherId', escopoDoAdminLogado().teacherId === 'prof-a');

// Formato antigo: o formulário gravava "Nome (Graduação)" em students.teacher
const legado = { id: '3', name: 'Nelson', teacher: 'Mestre Emílio (Mestre)', nucleo: 'Sede Sítio Cercado' };
checar('normaliza "Nome (Graduação)"', normalizarNomeProfessor('Mestre Emílio (Mestre)') === 'Mestre Emílio');
checar('encontra aluno gravado no formato antigo', alunoNoEscopoDoAdmin(legado) === true);

admin.current = { email: 'x@x.com', isPrimary: false, teacherId: 'prof-inexistente', nucleos: [] };
checar('vínculo quebrado não libera acesso', alunoNoEscopoDoAdmin(doEmilio) === false);
checar('vínculo quebrado bloqueia todos', alunoNoEscopoDoAdmin(doChorao) === false);

admin.current = { email: 'coord@x.com', isPrimary: false, teacherId: '', nucleos: ['Sede Sítio Cercado'] };
checar('sem professor usa núcleo', alumnoRapido() === true, nucleosDoAdminLogado().join('|'));
function alumnoRapido() {
  return alunoNoEscopoDoAdmin(doEmilio);
}
checar('escopo por núcleo bloqueia outro', alunoNoEscopoDoAdmin(doChorao) === false);

admin.current = { email: 'sem@x.com', isPrimary: false, teacherId: '', nucleos: [] };
checar('sem vínculo e sem núcleo vê tudo', alunoNoEscopoDoAdmin(doChorao) === true);

admin.current = null;
checar('sem admin logado não restringe', alunoNoEscopoDoAdmin(doChorao) === true);

console.log(falhas.length ? `\n${falhas.length} falha(s).` : '\nTudo certo.');
process.exit(falhas.length ? 1 : 0);
