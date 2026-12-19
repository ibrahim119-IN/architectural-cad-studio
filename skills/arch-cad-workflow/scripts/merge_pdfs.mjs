import fs from 'fs';
import path from 'path';
import { pathToFileURL } from 'url';
import { createRequire } from 'module';

// Usage:
//   node merge_pdfs.mjs <output.pdf> <in1.pdf> [in2.pdf ...]
// Optional environment variables for clean client-facing metadata:
//   PDF_TITLE="Project Architectural Proposal"
//   PDF_AUTHOR="Architectural Engineering Team"
//   ARCH_PDFLIB_DIR="<path to folder containing node_modules/pdf-lib>"

async function loadPdfLib() {
  const require = createRequire(import.meta.url);
  const candidates = [];
  if (process.env.ARCH_PDFLIB_DIR) {
    candidates.push(path.join(process.env.ARCH_PDFLIB_DIR, 'node_modules', 'pdf-lib', 'cjs', 'index.js'));
    candidates.push(path.join(process.env.ARCH_PDFLIB_DIR, 'node_modules', 'pdf-lib', 'dist', 'pdf-lib.esm.js'));
  }
  const localAppData = process.env.LOCALAPPDATA || process.env.HOME || '';
  if (localAppData) {
    candidates.push(path.join(localAppData, 'arch-cad-studio', 'pdfmerge', 'node_modules', 'pdf-lib', 'cjs', 'index.js'));
  }
  for (const cand of candidates) {
    if (fs.existsSync(cand)) {
      if (cand.endsWith('.js') && cand.includes(`${path.sep}cjs${path.sep}`)) {
        return require(cand);
      }
      return await import(pathToFileURL(cand).href);
    }
  }
  return await import('pdf-lib');
}

const outPath = process.argv[2];
const inPaths = process.argv.slice(3);

if (!outPath || inPaths.length === 0) {
  console.error('Usage: node merge_pdfs.mjs <output.pdf> <in1.pdf> [in2.pdf ...]');
  process.exit(1);
}

const { PDFDocument } = await loadPdfLib();
const merged = await PDFDocument.create();
merged.setTitle(process.env.PDF_TITLE || 'Architectural Design Proposal');
merged.setAuthor(process.env.PDF_AUTHOR || 'Architectural Engineering Team');

for (const p of inPaths) {
  const bytes = fs.readFileSync(p);
  const src = await PDFDocument.load(bytes);
  const pages = await merged.copyPages(src, src.getPageIndices());
  for (const pg of pages) merged.addPage(pg);
}
const outBytes = await merged.save();
fs.writeFileSync(outPath, outBytes);
console.log(`MERGED_OK | Pages=${merged.getPageCount()} | Bytes=${outBytes.length} | Path=${outPath}`);
