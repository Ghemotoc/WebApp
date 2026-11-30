/**
 * The Story stats CSV file, made in the browser (story PREMIUM-4; board D22, "Download CSV").
 *
 * The file holds the same totals as the page, no more: every number is a total, "fewer than 5"
 * stays words, and there is no user ID or reader in it (the AC: "the CSV has the same totals and
 * no user IDs"). Nothing is uploaded or stored.
 * Who calls it: ../components/StatsDownloadButton.tsx. What it calls: nothing; statsCsvText() is
 * pure, so it is tested alone (statsCsv.test.ts).
 */
import type { ComparedTotal, StoryStats } from '../api/storyStats';

/** The words the file needs, already translated. */
export interface StatsCsvWords {
  /** The column headings: section, item, value. */
  headings: [string, string, string];
  /** "fewer than 5". */
  fewerThanFive: string;
  /** A name for each section and item key ("Totals", "Reads", "Chapter 3"). */
  label: (key: string) => string;
}

/** One row of the file. */
type CsvRow = [string, string, string];

/** A value as the file writes it: the number, or the "fewer than 5" words. */
function valueText(value: number | null, fewerThanFive: string): string {
  return value === null ? fewerThanFive : String(value);
}

/** Quotes a cell when it holds a comma, a quote or a line break (RFC 4180). */
function csvCell(cell: string): string {
  return /[",\r\n]/.test(cell) ? `"${cell.replaceAll('"', '""')}"` : cell;
}

/** The totals' rows. */
function totalRows(stats: StoryStats, words: StatsCsvWords): CsvRow[] {
  const section = words.label('section.totals');
  const totals: [string, ComparedTotal][] = [
    ['reads', stats.totals.reads],
    ['finished', stats.totals.finished],
    ['likes', stats.totals.likes],
    ['comments', stats.totals.comments],
    ['followers', stats.totals.followers],
    ['shares', stats.totals.shares],
  ];
  return totals.map(([key, total]) => [
    section,
    words.label(`total.${key}`),
    valueText(total.now, words.fewerThanFive),
  ]);
}

/** The chapters' rows: reads, likes and comments of each. */
function chapterRows(stats: StoryStats, words: StatsCsvWords): CsvRow[] {
  const section = words.label('section.chapters');
  return stats.chapters.flatMap((chapter) => {
    const name = `${chapter.storyTitle} · ${words.label(`chapter.${chapter.position}`)}`;
    return (['reads', 'likes', 'comments'] as const).map((key): CsvRow => [
      section,
      `${name} · ${words.label(`total.${key}`)}`,
      valueText(chapter[key], words.fewerThanFive),
    ]);
  });
}

/** The premium lists' rows (countries, editions, where reads come from), when the writer has them. */
function listRows(stats: StoryStats, words: StatsCsvWords): CsvRow[] {
  const rows: CsvRow[] = [];
  for (const country of stats.countries ?? []) {
    rows.push([
      words.label('section.countries'),
      words.label(`country.${country.country}`),
      valueText(country.reads, words.fewerThanFive),
    ]);
  }
  for (const edition of stats.editions ?? []) {
    rows.push([
      words.label('section.editions'),
      words.label(`language.${edition.language}`),
      valueText(edition.reads, words.fewerThanFive),
    ]);
  }
  for (const source of stats.sources ?? []) {
    rows.push([
      words.label('section.sources'),
      words.label(`source.${source.source}`),
      valueText(source.reads, words.fewerThanFive),
    ]);
  }
  for (const [key, value] of Object.entries(stats.saves ?? {})) {
    rows.push([
      words.label('section.saves'),
      words.label(`save.${key}`),
      valueText(value, words.fewerThanFive),
    ]);
  }
  return rows;
}

/**
 * The file's text.
 *
 * @param stats - the numbers on the page
 * @param words - the translated words
 * @returns the CSV text, one header line then one line per total
 */
export function statsCsvText(stats: StoryStats, words: StatsCsvWords): string {
  const rows: CsvRow[] = [
    words.headings,
    ...totalRows(stats, words),
    ...chapterRows(stats, words),
    ...listRows(stats, words),
  ];
  return rows.map((row) => row.map(csvCell).join(',')).join('\r\n');
}

/**
 * Hands the file to the browser as a download; nothing leaves the device.
 *
 * @param text - the CSV text
 * @param fileName - the file's name
 */
export function saveCsvOnDevice(text: string, fileName: string): void {
  // A byte-order mark first, so a spreadsheet opens ș and ț correctly.
  const url = URL.createObjectURL(new Blob(['﻿', text], { type: 'text/csv;charset=utf-8' }));
  const link = document.createElement('a');
  link.href = url;
  link.download = fileName;
  // The link joins the page for its click, as the Atlas PDF's does (makeAtlasPdf.ts).
  document.body.append(link);
  link.click();
  link.remove();
  window.setTimeout(() => URL.revokeObjectURL(url), 30_000);
}
