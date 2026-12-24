/**
 * Titles fit their covers in every language (story S1-E3-21).
 *
 * What it proves (Robert, 24 Dec 2026, 18:07 UTC: "there's a limit up to which it can go, and then
 * the text size just becomes smaller", after "Yttrandefrihe / t" on the Swedish home page): at
 * every width a cover is drawn at, in every look and title font, no word breaks and neither the
 * title nor the writer runs off the cover. The titles are the longest words and the longest titles
 * of the classics in the site's ten languages, German first, and one in Cyrillic and in Chinese.
 * The last tests check the covers on the real home page with these titles on a phone.
 * What it calls: e2e/support/coverWords.ts.
 */
import type { CoverTitleFontKey, CoverTitleLook } from '../src/lib/cover-title';

import { coverWordFaults, drawCovers } from './support/coverWords';
import { expect, test } from './support/test';

/** Titles and writers that are hard to fit, by language. */
const hardTitles: Record<string, [title: string, writer: string][]> = {
  de: [
    ['Schulmädelgeschichten', 'Marie Beeg'],
    ['Mädchenfreundschaft, oder der türkische Gesandte', 'August von Kotzebue'],
    ['Idisa: eine thüringisch-fränkische Sage für unsere Jugend', 'Heinrich Langbein'],
  ],
  sv: [
    ['Yttrandefrihet', 'Viktor Rydberg'],
    [
      'Om arternas uppkomst genom naturligt urval eller de bäst utrustade rasernas bestånd i kampen för tillvaron',
      'Charles Darwin',
    ],
    ['Tre pepparkaksgubbar', 'Traditional (Swedish)'],
  ],
  nb: [
    ['Norske folkeeventyr', 'Peter Christen Asbjørnsen and Jørgen Moe'],
    ['Baron von Münchhausens vidunderlige historier og eventyr', 'Rudolf Erich Raspe'],
  ],
  da: [
    ['Hyrdinden og Skorstensfejeren', 'Hans Christian Andersen'],
    ['Med Luftskib til Mars: Fantastisk Fremtidsfortælling', 'Niels Meyn'],
  ],
  fr: [
    ['Robur-le-conquérant', 'Jules Verne'],
    ["La naissance et l'évanouissement de la matière", 'Gustave Le Bon'],
  ],
  es: [
    ['Caminos de la sierra. El Escorial-Robledondo-Santa María de la Alameda', 'Javier Bueno'],
    ['Cuentos de Andersen/Andersen y sus cuentos', 'José Roca y Roca'],
  ],
  it: [
    ["La famiglia dell'antiquario", 'Carlo Goldoni'],
    [
      "Discorso intorno alle cose che stanno in su l'acqua o che in quella si muovono",
      'Galileo Galilei',
    ],
  ],
  pt: [
    ['Hino do sesquicentenário do município de Mar de Espanha', 'Enio Tardiello'],
    [
      'Hino do município de Varzedo',
      'Luis Antonio Santos Souza, Nailton Santos Santana e Antonio Jorge Souza Amorim',
    ],
  ],
  ro: [
    ['Omul-de-flori-cu-barba-de-mătasă sau povestea lui Făt-Frumos', 'Nicolae Filimon'],
    ['Hronicul vechimei a romano-moldo-vlahilor', 'Dimitrie Cantemir'],
  ],
  en: [
    ["The Nuns' Code (Bhikkhunīpātimokkha)", 'Buddhist scripture (Pali Canon)'],
    [
      'What is Property? An Inquiry into the Principle of Right and of Government',
      'P. J. Proudhon',
    ],
  ],
  'other alphabets': [
    ['Байда, князь Вишневецький', 'Пантелеймон Куліш'],
    ['唐故河南府河陽縣丞陳府君墓誌銘并序', '韓愈'],
  ],
};

/** The widths covers are drawn at, and both sides of each step in index.css. */
const widths = [64, 79, 80, 99, 100, 110, 120, 149, 150, 200, 320];

/** The looks of a cover that share the title with the writer, and the four title fonts. */
const looks: CoverTitleLook[] = ['label', 'big_title'];
const fonts: CoverTitleFontKey[] = ['reading', 'display', 'sans', 'hand'];

/**
 * A list as browse_stories() answers it, with these titles over and over.
 *
 * @param titles - the titles and their writers
 * @returns the answer, six stories long
 */
function listOf(titles: [title: string, writer: string][]) {
  const stories = Array.from({ length: 6 }, (_, index) => {
    const [title, writer] = titles[index % titles.length] ?? ['', ''];
    return {
      id: `00000000-0000-4000-8000-00000000000${String(index)}`,
      slug: `hard-title-${String(index)}`,
      title,
      blurb: '',
      writer: { handle: 'hard_titles', display_name: writer },
      category_slug: 'fiction',
      language_code: 'ro',
      completion_status: 'completed',
      rating: 'all_ages',
      cover: { kind: 'automatic', design: null, background: null, accent: null },
      chapter_count: 1,
      last_chapter_published_at: '2026-12-24T12:00:00Z',
    };
  });
  return { total: stories.length, stories, popular_in: null };
}

test.describe('titles on covers', () => {
  for (const [language, titles] of Object.entries(hardTitles)) {
    test(`fit at every width, look and font: ${language}`, async ({ page }) => {
      await page.goto('/help');
      await page.waitForLoadState('networkidle');
      const covers = titles.flatMap(([title, writer]) =>
        looks.flatMap((look) =>
          fonts.flatMap((font) => widths.map((width) => ({ title, writer, look, font, width }))),
        ),
      );
      await drawCovers(page, covers);
      // The other title fonts only load once a cover uses them.
      await page.evaluate(() => document.fonts.ready);
      expect(await coverWordFaults(page)).toEqual([]);
    });
  }

  for (const language of ['de', 'sv']) {
    for (const width of [320, 390]) {
      test(`fit on the home page at ${String(width)} px with titles in ${language}`, async ({
        page,
      }) => {
        // Six stories with the hard titles in place of each list, so the seed's own don't matter.
        await page.route('**/rest/v1/rpc/browse_stories', (route) =>
          route.fulfill({ json: listOf(hardTitles[language] ?? []) }),
        );
        await page.setViewportSize({ width, height: 844 });
        // The covers are the same on every language's home page; the seed opens English and Romanian.
        await page.goto('/ro');
        // The Read tab shows three of them.
        await page.getByRole('tab', { name: 'Citește' }).click();
        await expect(page.locator('main .cover-words-title')).toHaveCount(3);
        expect(await coverWordFaults(page)).toEqual([]);
      });
    }
  }
});
