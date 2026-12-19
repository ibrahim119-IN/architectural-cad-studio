import fs from 'fs';
import { PDFDocument } from 'pdf-lib';

// Usage:
//   node merge_pdfs.mjs <output.pdf> <in1.pdf> [in2.pdf ...]
// Optional environment variables for clean client-facing metadata:
//   PDF_TITLE="Project Architectural Proposal"
//   PDF_AUTHOR="Architectural Engineering Team"
const outPath = process.argv[2];
const inPaths = process.argv.slice(3);

if (!outPath || inPaths.length === 0) {
  console.error('Usage: node merge_pdfs.mjs <output.pdf> <in1.pdf> [in2.pdf ...]');
  process.exit(1);
}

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
