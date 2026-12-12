/**
 * Teste da lógica de compressão de imagens extraída do index.html.
 * Usa stubs de canvas/Image para validar o fluxo sem navegador.
 *
 * Uso: node tools/testar-compressao.js
 */
const fs = require('fs');
const path = require('path');
const vm = require('vm');

const html = fs.readFileSync(path.join(__dirname, '..', 'index.html'), 'utf8');

/** Extrai um trecho entre dois marcadores exatos. */
function trecho(inicio, fim) {
  const i = html.indexOf(inicio);
  if (i < 0) throw new Error('Marcador inicial não encontrado: ' + inicio);
  const j = html.indexOf(fim, i);
  if (j < 0) throw new Error('Marcador final não encontrado: ' + fim);
  return html.slice(i, j + fim.length);
}

const codigo =
  [
    trecho('const IMAGE_PRESETS = {', '};'),
    trecho('const MAX_UPLOAD_INPUT_BYTES =', ';'),
    trecho('function formatBytes(bytes) {', '\n    }'),
    trecho('const WEBP_SUPPORT = (function () {', '})();'),
    trecho('function loadImageFromFile(file) {', '\n    }'),
    trecho('function canvasToOptimizedBlob(canvas, quality, forceJpeg) {', '\n    }'),
    trecho('async function optimizeImageBlob(file, opts = {}) {', '\n    }'),
    'globalThis.__teste = { IMAGE_PRESETS, formatBytes, optimizeImageBlob };',
  ].join('\n');

const BYTES_POR_PIXEL_POR_QUALIDADE = 0.6;

function criarContexto(suportaWebp) {
  const canvas = () => ({
    width: 0,
    height: 0,
    getContext: () => ({
      fillStyle: '',
      fillRect() {},
      imageSmoothingEnabled: true,
      imageSmoothingQuality: 'high',
      drawImage() {},
    }),
    toDataURL(type) {
      if (type === 'image/webp' && suportaWebp) return 'data:image/webp;base64,AAAA';
      return 'data:image/png;base64,AAAA';
    },
    toBlob(cb, type, quality) {
      const bytes = Math.round(
        this.width * this.height * (quality || 0.9) * BYTES_POR_PIXEL_POR_QUALIDADE
      );
      const tipoUsado = type === 'image/webp' && suportaWebp ? 'image/webp' : 'image/jpeg';
      cb({ size: bytes, type: tipoUsado });
    },
  });

  function FakeImage() {
    this.naturalWidth = 4000;
    this.naturalHeight = 3000;
    const self = this;
    Object.defineProperty(this, 'src', {
      set() {
        setTimeout(() => self.onload && self.onload(), 0);
      },
    });
  }

  const sandbox = {
    document: { createElement: () => canvas() },
    URL: { createObjectURL: () => 'blob:fake', revokeObjectURL: () => {} },
    Image: FakeImage,
    console,
  };
  sandbox.globalThis = sandbox;
  vm.createContext(sandbox);
  vm.runInContext(codigo, sandbox, { filename: 'compressao.js' });
  return sandbox.__teste;
}

const falhas = [];
function checar(nome, condicao, detalhe) {
  const sufixo = detalhe ? ' -> ' + detalhe : '';
  if (condicao) {
    console.log(`  OK    ${nome}${sufixo}`);
  } else {
    falhas.push(nome);
    console.log(`  FALHA ${nome}${sufixo}`);
  }
}

(async () => {
  const arquivoFake = { size: 4 * 1024 * 1024, type: 'image/jpeg', name: 'foto.jpg' };

  console.log('Cenário 1: navegador com suporte a WebP');
  const comWebp = criarContexto(true);
  const preset = comWebp.IMAGE_PRESETS.produtos;
  const r1 = await comWebp.optimizeImageBlob(arquivoFake, {
    maxWidth: preset.maxWidth,
    maxHeight: preset.maxHeight,
    quality: preset.quality,
    maxBytes: preset.maxBytes,
  });
  checar('formato WebP', r1.type === 'image/webp' && r1.ext === 'webp', r1.type);
  checar('largura <= 900', r1.width <= 900, r1.width + 'x' + r1.height);
  checar('altura <= 900', r1.height <= 900);
  checar(
    'cabe no limite',
    r1.finalSize <= preset.maxBytes,
    Math.round(r1.finalSize / 1024) + ' KB <= ' + Math.round(preset.maxBytes / 1024) + ' KB'
  );
  checar(
    'reduziu em relação ao original',
    r1.finalSize < r1.originalSize,
    Math.round(100 * (1 - r1.finalSize / r1.originalSize)) + '% menor'
  );

  console.log('\nCenário 2: navegador sem suporte a WebP (deve cair para JPEG)');
  const semWebp = criarContexto(false);
  const r2 = await semWebp.optimizeImageBlob(arquivoFake, {
    maxWidth: preset.maxWidth,
    maxHeight: preset.maxHeight,
    quality: preset.quality,
    maxBytes: preset.maxBytes,
  });
  checar('formato JPEG', r2.type === 'image/jpeg' && r2.ext === 'jpg', r2.type);
  checar('respeita o limite', r2.finalSize <= preset.maxBytes, Math.round(r2.finalSize / 1024) + ' KB');

  console.log('\nCenário 3: presets e formatação');
  checar('presets de produtos', comWebp.IMAGE_PRESETS.produtos.maxWidth === 900);
  checar('preset de comprovante preserva legibilidade', comWebp.IMAGE_PRESETS.comprovante.maxWidth >= 1200);
  checar('formatBytes KB', comWebp.formatBytes(1536) === '2 KB', comWebp.formatBytes(1536));
  checar(
    'formatBytes MB',
    comWebp.formatBytes(3 * 1024 * 1024) === '3,0 MB',
    comWebp.formatBytes(3 * 1024 * 1024)
  );

  console.log(
    falhas.length ? `\n${falhas.length} verificação(ões) falharam.` : '\nTodos os testes passaram.'
  );
  process.exit(falhas.length ? 1 : 0);
})();
