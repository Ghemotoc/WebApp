/**
 * Importing a manuscript in a real browser (story S1-E3-31; boards D24 to D27).
 *
 * Who runs it: `npm run test:e2e`, and CI on every pull request (Supabase started first).
 * What it proves:
 * - a Word file is read in the worker, its chapters are found, and the writer renames, joins,
 *   splits, leaves out and puts back before anything is saved;
 * - the chapters are saved as drafts in the order of the list, and the Chapters page says so;
 * - a save that stops in the middle says what is saved, and the second press saves the rest with no
 *   chapter twice, also when a chapter was saved but its answer got lost;
 * - a file that doesn't work gets a plain message and the focus goes back to the button;
 * - a chapter that the database doesn't accept is named, and leaving it out saves the others;
 * - an .odt, .rtf, .epub and .html file are read, and a locked EPUB says so;
 * - a file dropped on the page is read, and one dropped while reviewing changes nothing;
 * - "Create and import a file" makes the story without a first chapter and opens the import;
 * - a visitor is asked to log in, and a story of somebody else can't be found;
 * - every step passes axe, the look rules and "nothing scrolls sideways" at 390, 768 and 1440 px.
 * Test data: adult_writer's seed story "Stația meteo" (Romanian); its chapters are deleted after.
 */
import type { Browser, Page } from '@playwright/test';
import JSZip from 'jszip';

import { LANGUAGE_STORAGE_KEY, screenWidths } from './support/accessibility';
import { waitForAnimationsToFinish } from './support/animations';
import { runSql } from './support/database';
import { expectLookRules } from './support/lookCheck';
import { goToLastNewStoryStep, startNewStory } from './support/newStoryWizard';
import { expectNoDoodles } from './support/noDoodles';
import { expectNoOverlaps } from './support/noOverlap';
import { lockedPdf, pdfFile } from './support/pdfFiles';
import { signInPersona, useSessionInBrowser } from './support/personas';
import { AxeBuilder } from '@axe-core/playwright';
import { expect, test } from './support/test';

const storyId = '00000000-0000-4000-9000-000000000001';
const slug = 'statia-meteo-seed01';
const writerId = '00000000-0000-4000-8000-000000000001';
const address = `/write/s/${slug}/import`;
const newStoryTitle = 'The lamp on the import desk';

/** Removes what this spec made and puts the writer's language back. */
function cleanUp() {
  runSql(`delete from public.chapters where story_id = '${storyId}';`);
  runSql(`delete from public.stories where title = '${newStoryTitle}';`);
  runSql(`update public.profiles set locale = 'ro' where id = '${writerId}';`);
}

/** The story's chapters as "title: first words", in order. */
function savedChapters(): string {
  return runSql(
    `select string_agg(draft_title || ': ' || left(draft_body, 12), ' | ' order by position)
     from public.chapters where story_id = '${storyId}' and deleted_at is null;`,
  );
}

/** One Word paragraph, with a style if given. */
function wordParagraph(text: string, style = ''): string {
  const properties = style === '' ? '' : `<w:pPr><w:pStyle w:val="${style}"/></w:pPr>`;
  return `<w:p>${properties}<w:r><w:t xml:space="preserve">${text}</w:t></w:r></w:p>`;
}

/** A small Word file with the given paragraphs. */
async function wordFile(paragraphs: string[]) {
  const zip = new JSZip();
  zip.file(
    '[Content_Types].xml',
    '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>',
  );
  zip.file(
    '_rels/.rels',
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>',
  );
  zip.file(
    'word/document.xml',
    `<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>${paragraphs.join('')}</w:body></w:document>`,
  );
  return {
    name: 'Stația meteo.docx',
    mimeType: 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    buffer: await zip.generateAsync({ type: 'nodebuffer' }),
  };
}

/** Four chapters: two titled, one only numbered, one a note the writer leaves out. */
const fourChapters = () =>
  wordFile([
    wordParagraph('Furtuna', 'Heading1'),
    wordParagraph('Vântul a venit miercuri.'),
    wordParagraph('* * *'),
    wordParagraph('Joi era liniște.'),
    wordParagraph('Radioul', 'Heading1'),
    wordParagraph('Radioul a tăcut.'),
    wordParagraph('Capitolul 3', 'Heading1'),
    wordParagraph('Bunica știa.'),
    wordParagraph('Note', 'Heading1'),
    wordParagraph('De verificat anul.'),
  ]);

/** A small EPUB book with two chapters; other parts can lock it. */
async function epubFile(otherParts: Record<string, string> = {}) {
  const zip = new JSZip();
  const page = (title: string, words: string) =>
    `<html><body><h1>${title}</h1><p>${words}</p></body></html>`;
  const parts = {
    mimetype: 'application/epub+zip',
    'META-INF/container.xml':
      '<container><rootfiles><rootfile full-path="book.opf"/></rootfiles></container>',
    'book.opf':
      '<package><manifest><item id="a" href="a.xhtml" media-type="application/xhtml+xml"/><item id="b" href="b.xhtml" media-type="application/xhtml+xml"/></manifest><spine><itemref idref="a"/><itemref idref="b"/></spine></package>',
    'a.xhtml': page('Ploaia', 'A plouat <b>tare</b>.'),
    'b.xhtml': page('Soarele', 'Apoi a ieșit soarele.'),
    ...otherParts,
  };
  for (const [name, text] of Object.entries(parts)) zip.file(name, text);
  return {
    name: 'carte.epub',
    mimeType: 'application/epub+zip',
    buffer: await zip.generateAsync({ type: 'nodebuffer' }),
  };
}

/** A small OpenDocument text with two chapters. */
async function odtFile() {
  const zip = new JSZip();
  zip.file('mimetype', 'application/vnd.oasis.opendocument.text');
  zip.file(
    'content.xml',
    '<office:document-content><office:body><office:text><text:h text:outline-level="1">Ploaia</text:h><text:p>A plouat tare.</text:p><text:h text:outline-level="1">Soarele</text:h><text:p>Apoi a ieșit soarele.</text:p></office:text></office:body></office:document-content>',
  );
  return {
    name: 'carte.odt',
    mimeType: 'application/vnd.oasis.opendocument.text',
    buffer: await zip.generateAsync({ type: 'nodebuffer' }),
  };
}

/** Two chapters as rich text and as a web page. */
const rtfFile = {
  name: 'carte.rtf',
  mimeType: 'application/rtf',
  buffer: Buffer.from(
    '{\\rtf1\\ansi{\\stylesheet{\\s1 heading 1;}}\\pard\\s1 Ploaia\\par\\pard\\plain A plouat tare.\\par\\pard\\s1 Soarele\\par\\pard\\plain Apoi a ie\\u537?it soarele.\\par}',
  ),
};
const htmlFile = {
  name: 'carte.html',
  mimeType: 'text/html',
  buffer: Buffer.from(
    '<!doctype html><h1>Ploaia</h1><p>A plouat tare.</p><img src="https://example.com/a.png"><script>document.title = "x"</script><h1>Soarele</h1><p>Apoi a ieșit soarele.</p>',
  ),
};

/** Two chapters of a PDF, each with lines that the program wrapped. */
const longLine = 'The grey water came over the old sea wall all night';
const storyPages = [
  [
    { text: 'The ferry', size: 18 },
    { text: longLine.replace('old ', '') },
    { text: 'and then it stopped.' },
    { text: 'Nobody on the island had seen such a thing before.' },
  ],
  [
    { text: 'The shop', size: 18 },
    { text: 'The shelves emptied slowly, first the oranges and' },
    { text: 'then the coffee.' },
  ],
];

/** Opens an address in English as adult_writer. */
async function openAsWriter(browser: Browser, path: string, width = 1440): Promise<Page> {
  runSql(`update public.profiles set locale = 'en' where id = '${writerId}';`);
  const context = await browser.newContext({ viewport: { width, height: 900 } });
  await useSessionInBrowser(context, (await signInPersona('adult_writer')).session);
  await context.addInitScript((key) => localStorage.setItem(key, 'en'), LANGUAGE_STORAGE_KEY);
  const page = await context.newPage();
  await page.goto(path);
  return page;
}

/** Chooses a file through the hidden field the button opens. */
async function chooseFile(page: Page, file: Awaited<ReturnType<typeof wordFile>>) {
  const chooser = page.waitForEvent('filechooser');
  await page.getByRole('button', { name: 'Choose a file' }).click();
  await (await chooser).setFiles(file);
}

/** The list's rows, in the review and while saving. */
const rows = (page: Page) => page.locator('li[data-chapter]');

/** Opens a row's "…" menu and presses one of its entries. */
async function pressInMenu(page: Page, title: string, entry: string) {
  await page.getByRole('button', { name: `More for ${title}` }).click();
  await page.getByRole('menuitem', { name: entry }).click();
}

/** Axe, the look rules, doodles, overlaps and sideways scrolling, at the three widths. */
async function checkStep(page: Page, where: string) {
  for (const width of screenWidths) {
    await page.setViewportSize({ width, height: 900 });
    await waitForAnimationsToFinish(page);
    const { violations } = await new AxeBuilder({ page }).analyze();
    const serious = violations.filter(
      ({ impact }) => impact === 'serious' || impact === 'critical',
    );
    expect(
      serious.map(({ id, nodes }) => `${id}: ${nodes[0]?.html ?? ''}`),
      `${where} at ${width} px`,
    ).toEqual([]);
    const overflow = await page.evaluate(
      () => document.documentElement.scrollWidth - document.documentElement.clientWidth,
    );
    expect(overflow, `${where} scrolls sideways at ${width} px`).toBeLessThanOrEqual(0);
    await expectNoOverlaps(page, `${where} at ${width} px`);
    await expectNoDoodles(page);
  }
  await expectLookRules(page);
}

test.describe('import a manuscript (S1-E3-31)', () => {
  test.describe.configure({ mode: 'serial' });
  test.beforeEach(cleanUp);
  test.afterAll(cleanUp);

  test('a writer reviews the chapters of a Word file and saves them as drafts', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, `/write/s/${slug}/chapters`);
    await page.getByRole('link', { name: 'Import', exact: true }).click();
    await expect(page.getByRole('heading', { name: 'Import a manuscript' })).toBeVisible();
    await checkStep(page, 'step 1');

    // Step 1 → 2: the chapters, with the numbered one under its number.
    await chooseFile(page, await fourChapters());
    await expect(page.getByRole('heading', { name: 'Review the chapters' })).toBeFocused();
    await expect(rows(page)).toHaveCount(4);
    await expect(page.getByText('4 chapters · 15 words · Nothing is saved yet.')).toBeVisible();
    await checkStep(page, 'step 2');

    // Rename: Enter keeps the title, and the focus goes back to the row's button.
    await pressInMenu(page, 'Furtuna', 'Rename');
    await page.getByRole('textbox', { name: 'Rename: Furtuna' }).fill('Furtuna de miercuri');
    await page.keyboard.press('Enter');
    await expect(page.getByRole('button', { name: 'More for Furtuna de miercuri' })).toBeFocused();
    // Rename: Escape keeps the old one.
    await pressInMenu(page, 'Radioul', 'Rename');
    await page.getByRole('textbox', { name: 'Rename: Radioul' }).fill('Altceva');
    await page.keyboard.press('Escape');
    await expect(rows(page).nth(1)).toContainText('Radioul');

    // Split at the scene break, which the dialog offers by itself.
    await pressInMenu(page, 'Furtuna de miercuri', 'Split in two');
    const dialog = page.getByRole('dialog', { name: 'Split “Furtuna de miercuri”' });
    await expect(dialog.getByRole('radio', { name: 'Joi era liniște.' })).toBeChecked();
    await checkStep(page, 'the split dialog');
    await page.setViewportSize({ width: 1440, height: 900 });
    await dialog.getByLabel('Title of the second part').fill('Joi');
    await dialog.getByRole('button', { name: 'Split here' }).click();
    await expect(rows(page)).toHaveCount(5);

    // Join "Radioul" with "Joi"; leave the notes out, put them back and leave them out again.
    await pressInMenu(page, 'Radioul', 'Join with the chapter above');
    await expect(rows(page)).toHaveCount(4);
    await pressInMenu(page, 'Note', 'Leave out');
    await rows(page).nth(3).getByRole('button', { name: 'Put back' }).click();
    await expect(page.getByRole('button', { name: 'Save 4 drafts' })).toBeVisible();
    await pressInMenu(page, 'Note', 'Leave out');

    // Step 2 → 3: the drafts, in order, and the Chapters page says so.
    await page.getByRole('button', { name: 'Save 3 drafts' }).click();
    await expect(page).toHaveURL(new RegExp(`/write/s/${slug}/chapters$`));
    await expect(page.getByText('3 chapters saved as drafts.')).toBeVisible();
    expect(savedChapters()).toBe(
      'Furtuna de miercuri: Vântul a ven | Joi: Joi era lini | : Bunica știa.',
    );
    await page.context().close();
  });

  test('a save that stops goes on later and makes no chapter twice', async ({ browser }) => {
    const page = await openAsWriter(browser, address);
    await chooseFile(page, await fourChapters());
    // The second chapter reaches the database, but its answer gets lost; then the way is closed.
    let calls = 0;
    await page.route('**/rest/v1/rpc/import_chapter', async (route) => {
      calls += 1;
      if (calls === 2) {
        await route.fetch();
        await route.abort();
      } else await route.continue();
    });
    await page.getByRole('button', { name: 'Save 4 drafts' }).click();
    await expect(
      page.getByText('Saving stopped. 1 chapter is saved. Keep this page open to save the rest.'),
    ).toBeVisible();
    await expect(rows(page).nth(0)).toContainText('Saved');
    await expect(rows(page).nth(1)).toContainText('Not saved yet');
    await checkStep(page, 'step 3, stopped');

    await page.getByRole('button', { name: 'Save the other 3' }).click();
    await expect(page.getByText('4 chapters saved as drafts.')).toBeVisible();
    expect(savedChapters().split(' | ')).toHaveLength(4);
    await page.context().close();
  });

  test('a chapter the database does not accept is named, and leaving it out saves the rest', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, address);
    await chooseFile(page, await fourChapters());
    // The answer the database gives for a text that it doesn't accept.
    await page.route('**/rest/v1/rpc/import_chapter', async (route) => {
      const { title } = route.request().postDataJSON() as { title: string };
      if (title !== 'Radioul') return route.continue();
      return route.fulfill({
        status: 400,
        json: { code: '23514', message: 'Not accepted.', details: null, hint: null },
      });
    });
    await page.getByRole('button', { name: 'Save 4 drafts' }).click();
    await expect(page.getByRole('alert')).toHaveText(
      '“Radioul” couldn’t be saved. Leave it out to save the rest.',
    );
    await checkStep(page, 'step 3, one chapter refused');
    await page.getByRole('button', { name: 'Leave out' }).click();
    await expect(page.getByText('3 chapters saved as drafts.')).toBeVisible();
    expect(savedChapters()).not.toContain('Radioul');
    await page.context().close();
  });

  test('a file that does not work says why, and the next one is a press away', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, address);
    const button = page.getByRole('button', { name: 'Choose a file' });
    await chooseFile(page, {
      name: 'book.pages',
      mimeType: 'application/octet-stream',
      buffer: Buffer.from([0x00, 0x01, 0x02]),
    });
    await expect(page.getByRole('alert')).toHaveText(
      'We can’t read .pages files. Save it as .docx, .txt or .md and choose the new file.',
    );
    await expect(button).toBeFocused();
    await checkStep(page, 'step 1 with a problem');
    await chooseFile(page, {
      name: 'book.docx',
      mimeType: 'application/msword',
      buffer: Buffer.from('not a Word file'),
    });
    await expect(page.getByRole('alert')).toContainText('We can’t read this file.');
    await chooseFile(page, { name: 'a.txt', mimeType: 'text/plain', buffer: Buffer.from('  \n') });
    await expect(page.getByRole('alert')).toContainText('There’s no text in this file.');
    await page.context().close();
  });

  test('an EPUB, OpenDocument, rich text or web page file is read, and a locked EPUB is not', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, address);
    // Whatever a file points at, the page never asks for it.
    const asked: string[] = [];
    page.on('request', (request) => {
      if (request.url().includes('example.com')) asked.push(request.url());
    });
    for (const file of [await epubFile(), await odtFile(), rtfFile, htmlFile]) {
      await chooseFile(page, file);
      await expect(rows(page), file.name).toHaveCount(2);
      await expect(rows(page).nth(0), file.name).toContainText('Ploaia');
      await expect(rows(page).nth(0), file.name).toContainText('A plouat tare.');
      await expect(rows(page).nth(1), file.name).toContainText('Apoi a ieșit soarele.');
      await page.getByRole('button', { name: 'Choose another file' }).click();
    }
    expect(asked).toEqual([]);
    await chooseFile(page, await epubFile({ 'META-INF/rights.xml': '<rights/>' }));
    await expect(page.getByRole('alert')).toHaveText(
      'This book is locked against copying, so we can’t open it. Choose another file.',
    );
    await page.context().close();
  });

  test('a Markdown file is read, and one that takes very long can be stopped', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, address);
    /** Chooses a Markdown file with this text. */
    const chooseMarkdown = (text: string) =>
      chooseFile(page, {
        name: 'book.md',
        mimeType: 'text/markdown',
        buffer: Buffer.from(text),
      });
    // The Markdown reader needs a minute or more for this one; the page stays usable meanwhile.
    await chooseMarkdown('*a_ '.repeat(250_000));
    await page.getByRole('button', { name: 'Cancel' }).click();
    await expect(page.getByRole('button', { name: 'Choose a file' })).toBeFocused();
    await chooseMarkdown('# Ploaia\n\nCaf&eacute; *cald*.\n\n# Soarele\n\nDoi.');
    await expect(rows(page)).toHaveCount(2);
    await expect(rows(page).first()).toContainText('Café cald.');
    await page.context().close();
  });

  test('a chapter that is too long has to be split first', async ({ browser }) => {
    const page = await openAsWriter(browser, address);
    const text = Array.from({ length: 300 }, () => `${'Ploua încet. '.repeat(40)}`).join('\n\n');
    await chooseFile(page, {
      name: 'long.txt',
      mimeType: 'text/plain',
      buffer: Buffer.from(text),
    });
    await expect(page.getByText('No chapter headings found')).toBeVisible();
    await expect(rows(page)).toContainText('Too long');
    await page.getByRole('button', { name: 'Save 1 draft' }).click();
    await expect(page.getByRole('alert')).toHaveText('Split this chapter first.');
    await expect(rows(page).getByRole('button', { name: 'Split in two' })).toBeFocused();
    await page.keyboard.press('Enter');
    await page.getByRole('button', { name: 'Split here' }).click();
    await expect(rows(page)).toHaveCount(2);
    await expect(page.getByText('Too long')).toHaveCount(0);
    await expect(page.getByText('No chapter headings found')).toHaveCount(0);
    await page.context().close();
  });

  test('a dropped file is read, and one dropped on the review changes nothing', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, address);
    await expect(page.getByRole('button', { name: 'Choose a file' })).toBeVisible();
    /** Drops a small text file on the page. */
    const drop = (text: string) =>
      page.evaluate((words) => {
        const transfer = new DataTransfer();
        transfer.items.add(new File([words], 'dropped.txt', { type: 'text/plain' }));
        const event = { dataTransfer: transfer, bubbles: true, cancelable: true };
        document.body.dispatchEvent(new DragEvent('dragover', event));
        const dropped = new DragEvent('drop', event);
        document.body.dispatchEvent(dropped);
        return dropped.defaultPrevented;
      }, text);
    expect(await drop('Capitolul 1\n\nUnu.\n\nCapitolul 2\n\nDoi.')).toBe(true);
    await expect(rows(page)).toHaveCount(2);
    expect(await drop('Altceva.')).toBe(true);
    await expect(rows(page)).toHaveCount(2);
    await expect(rows(page).first()).toContainText('Unu.');
    await page.context().close();
  });

  test('a new story can start with an import', async ({ browser }) => {
    const page = await openAsWriter(browser, '/write/new');
    await startNewStory(page, { title: newStoryTitle, language: 'English (en)' });
    await goToLastNewStoryStep(page);
    await page.getByRole('radio', { name: 'Everyone', exact: true }).click();
    await page.getByRole('combobox', { name: /Did you use AI\?/ }).selectOption('no_ai');
    await page.getByRole('button', { name: 'Create and import a file' }).click();
    await expect(page.getByRole('heading', { name: 'Import a manuscript' })).toBeVisible();
    await expect(page).toHaveURL(/\/write\/s\/the-lamp-on-the-import-desk-[^/]+\/import$/);
    expect(
      runSql(
        `select count(*) from public.chapters join public.stories on stories.id = chapters.story_id
         where stories.title = '${newStoryTitle}';`,
      ),
    ).toBe('0');
    await page.context().close();
  });

  test('a visitor logs in first, and somebody else’s story is not found', async ({ browser }) => {
    const visitor = await (await browser.newContext()).newPage();
    await visitor.goto(address);
    await expect(visitor).toHaveURL(/\/sign-in/);
    await visitor.context().close();
    const page = await openAsWriter(browser, '/write/s/scrisori-din-cutia-postala-seed03/import');
    await expect(page.getByRole('alert')).toBeVisible();
    await expect(page.getByRole('button', { name: 'Choose a file' })).toHaveCount(0);
    await page.context().close();
  });

  test('a PDF gives its chapters and whole paragraphs, and one press keeps every line', async ({
    browser,
  }) => {
    const page = await openAsWriter(browser, address);
    const asked: string[] = [];
    page.on('request', (request) => {
      if (request.url().includes('example.com')) asked.push(request.url());
    });
    // The file carries a script and a link to another site; neither is ever used.
    await chooseFile(page, pdfFile('story.pdf', storyPages, { script: true }));
    await expect(rows(page)).toHaveCount(2);
    await expect(rows(page).nth(0)).toContainText('The ferry');
    await expect(rows(page).nth(0)).toContainText('all night and then it stopped.');
    await expect(rows(page).nth(1)).toContainText('The shop');
    await expect(page.getByText('Some lines of a PDF can break in the wrong place')).toBeVisible();
    const keepLines = page.getByRole('button', { name: 'Keep every line' });
    await expect(keepLines).toHaveAttribute('aria-pressed', 'false');
    await checkStep(page, 'the review of a PDF');
    await keepLines.click();
    await expect(keepLines).toHaveAttribute('aria-pressed', 'true');
    await expect(rows(page)).toHaveCount(2);
    expect(asked).toEqual([]);
    await page.context().close();
  });

  test('a PDF that can’t be read says why', async ({ browser }) => {
    const page = await openAsWriter(browser, address);
    const alert = page.getByRole('alert');
    await chooseFile(page, lockedPdf('locked.pdf'));
    await expect(alert).toContainText('password');
    await chooseFile(
      page,
      pdfFile(
        'long.pdf',
        Array.from({ length: 2001 }, () => []),
      ),
    );
    await expect(alert).toContainText('long');
    await chooseFile(page, pdfFile('scan.pdf', [[]]));
    await expect(alert).toContainText('This PDF is a picture of the pages');
    await chooseFile(page, {
      name: 'broken.pdf',
      mimeType: 'application/pdf',
      buffer: Buffer.from('%PDF-1.7 and nothing else'),
    });
    await expect(alert).toContainText('We couldn’t read this file.');
    await page.context().close();
  });
});
