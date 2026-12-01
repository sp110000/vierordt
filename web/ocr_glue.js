// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// web/ocr_glue.js — OCR de PDFs escaneados en el navegador.
//
// Expone `globalThis.vierordtOcr`, que usan `pdf_rasterizer_web.dart` y
// `ocr_service_web.dart`:
//   · pdf.js (ya vendorizado en web/pdfjs/) pinta cada página en un canvas;
//   · tesseract.js 5.1.1 (vendorizado en web/tesseract/, Apache-2.0) reconoce
//     el texto, en español e inglés (datos `4.0.0_best_int`).
//
// Todo se sirve desde este origen: nada de CDN (rompería COEP y el uso sin
// conexión). tesseract se carga PEREZOSAMENTE, solo la primera vez que un PDF
// trae páginas sin texto: ~13 MB que el resto de usuarios no descarga.

const BASE = new URL('tesseract/', document.baseURI).href;
const docs = new Map();
let nextId = 1;
let workerPromise = null;

function loadScript(src) {
  return new Promise((resolve, reject) => {
    const s = document.createElement('script');
    s.src = src;
    s.onload = resolve;
    s.onerror = () => reject(new Error(`no se pudo cargar ${src}`));
    document.head.appendChild(s);
  });
}

async function worker() {
  if (!workerPromise) {
    workerPromise = (async () => {
      if (!globalThis.Tesseract) await loadScript(BASE + 'tesseract.min.js');
      return globalThis.Tesseract.createWorker(['spa', 'eng'], 1 /* LSTM */, {
        workerPath: BASE + 'worker.min.js',
        corePath: BASE + 'core/',
        langPath: BASE + 'lang/',
        gzip: true,
        // Worker desde URL del propio origen (no blob:), compatible con COEP.
        workerBlobURL: false,
        // Los datos de idioma se guardan en IndexedDB: sin conexión después.
        cacheMethod: 'write',
      });
    })();
    workerPromise.catch(() => {
      workerPromise = null;
    });
  }
  return workerPromise;
}

/// Abre un PDF (bytes). Resuelve a `{ id, pages }`.
async function pdfOpen(bytes) {
  const pdfjs = globalThis.pdfjsLib;
  if (!pdfjs) throw new Error('pdf.js no está cargado');
  const doc = await pdfjs.getDocument({ data: bytes.slice() }).promise;
  const id = nextId++;
  docs.set(id, doc);
  return { id, pages: doc.numPages };
}

/// Página [index] (desde 0) como PNG. Escala 2 ≈ 150 ppp en A4: suficiente
/// para tesseract sin disparar la memoria.
async function pdfRenderPng(id, index) {
  const doc = docs.get(id);
  if (!doc) throw new Error(`PDF ${id} no abierto`);
  const page = await doc.getPage(index + 1);
  const viewport = page.getViewport({ scale: 2 });
  const canvas = document.createElement('canvas');
  canvas.width = Math.ceil(viewport.width);
  canvas.height = Math.ceil(viewport.height);
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = '#fff';
  ctx.fillRect(0, 0, canvas.width, canvas.height);
  await page.render({ canvasContext: ctx, viewport }).promise;
  page.cleanup();
  const blob = await new Promise((r) => canvas.toBlob(r, 'image/png'));
  canvas.width = canvas.height = 0; // liberar memoria del canvas
  return new Uint8Array(await blob.arrayBuffer());
}

/// Texto embebido de la página [index] (desde 0), con saltos de línea donde
/// pdf.js los marca. Lo usa la importación en web: pdf.js trabaja en su
/// worker, así que la interfaz no se congela con PDFs grandes.
async function pdfPageText(id, index) {
  const doc = docs.get(id);
  if (!doc) throw new Error(`PDF ${id} no abierto`);
  const page = await doc.getPage(index + 1);
  const content = await page.getTextContent();
  page.cleanup();
  let texto = '';
  for (const item of content.items) {
    if (typeof item.str !== 'string') continue;
    texto += item.str;
    texto += item.hasEOL ? '\n' : (item.str.endsWith(' ') ? '' : ' ');
  }
  return texto;
}

async function pdfClose(id) {
  const doc = docs.get(id);
  docs.delete(id);
  if (doc) await doc.destroy();
}

/// Texto reconocido en una imagen PNG.
async function recognize(pngBytes) {
  const w = await worker();
  const blob = new Blob([pngBytes], { type: 'image/png' });
  const { data } = await w.recognize(blob);
  return data?.text ?? '';
}

globalThis.vierordtOcr = { pdfOpen, pdfRenderPng, pdfPageText, pdfClose, recognize };
