/**
 * The names of the styles every PDF the builder makes uses (bundle ADMIN-2, part d; moved out of
 * chapterTextToPdf.ts in bundle LAYOUTS-5 so inlineToPdf.ts and layoutsToPdf.ts can share them).
 * storyToPdf() defines what each looks like (pdfStyles in storyToPdf.ts).
 * Who uses it: the files in src/lib/pdf/. What it calls: nothing.
 */
export const PDF_STYLES = {
  title: 'title',
  heading1: 'heading1',
  heading2: 'heading2',
  heading3: 'heading3',
  quote: 'quote',
  details: 'details',
  link: 'link',
} as const;
