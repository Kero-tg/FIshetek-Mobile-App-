import fs from 'node:fs';
import fsp from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import PDFDocument from 'pdfkit';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const EXPORTS_DIR = path.resolve(__dirname, '../../../storage/exports');

/**
 * Writes a JSON or PDF clinical summary file under storage/exports/.
 */
export async function generateExportFile({ token, patientName, report }) {
  await fsp.mkdir(EXPORTS_DIR, { recursive: true });
  const ext = report.format === 'pdf' ? 'pdf' : 'json';
  const filePath = path.join(EXPORTS_DIR, `${token}.${ext}`);

  if (ext === 'json') {
    await fsp.writeFile(
      filePath,
      JSON.stringify({ patient_name: patientName, generated_at: new Date().toISOString(), ...report }, null, 2),
      'utf8'
    );
    return filePath;
  }

  await new Promise((resolve, reject) => {
    const doc = new PDFDocument({ margin: 40 });
    const stream = fs.createWriteStream(filePath);
    doc.pipe(stream);

    doc.fontSize(18).text('FiS7etk Health Report', { align: 'left' });
    doc.moveDown(0.5);
    doc.fontSize(11).text(`Patient: ${patientName}`);
    doc.text(`Range: ${report.range}`);
    doc.text(`Generated: ${new Date().toISOString()}`);
    doc.moveDown();

    doc.fontSize(13).text('Summary Statistics');
    doc.fontSize(11).text(`Average: ${report.average ?? 'N/A'}`);
    doc.text(`Highest: ${report.highest ?? 'N/A'}`);
    doc.text(`Lowest: ${report.lowest ?? 'N/A'}`);
    doc.text(`Time In Range (${report.tir_target_range.low}-${report.tir_target_range.high}): ${report.tir_percent ?? 'N/A'}%`);
    doc.text(`Time Below 70 mg/dL: ${report.time_below_70_percent ?? 'N/A'}%`);
    doc.text(`Time Below 54 mg/dL: ${report.time_below_54_percent ?? 'N/A'}%`);
    doc.text(`Medication Adherence: ${report.adherence_percent}%`);

    doc.end();
    stream.on('finish', resolve);
    stream.on('error', reject);
  });

  return filePath;
}
