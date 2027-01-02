/**
 * ChapterText shows the allowed formatting and nothing that could run (story S1-E3-03; rule 8).
 */
import { fireEvent, render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import { ChapterText } from './ChapterText';

const pictureId = '0b9c2f4e-3a52-4c36-9b0e-2f7d1d0e5a11';

describe('ChapterText', () => {
  it('draws headings, bold, italic, quotes, lists and the scene break', () => {
    const { container } = render(
      <ChapterText
        language="ro"
        markdown={'## Marți\n\n**Bunica** *notează*.\n\n> Citat\n\n- unu\n\n* * *'}
      />,
    );
    expect(screen.getByRole('heading', { level: 2, name: 'Marți' })).toBeInTheDocument();
    expect(container.querySelector('strong')?.textContent).toBe('Bunica');
    expect(container.querySelector('em')?.textContent).toBe('notează');
    expect(container.querySelector('blockquote')).not.toBeNull();
    expect(container.querySelector('li')?.textContent).toBe('unu');
    expect(container.querySelector('hr')).not.toBeNull();
    expect(container.firstElementChild).toHaveAttribute('lang', 'ro');
  });

  it('gives links rel="nofollow ugc noopener" and drops javascript: links', () => {
    render(
      <ChapterText
        language="ro"
        markdown={'[aici](https://example.org) și [acolo](javascript:alert(1))'}
      />,
    );
    const link = screen.getByRole('link', { name: 'aici' });
    expect(link).toHaveAttribute('rel', 'nofollow ugc noopener');
    expect(link).toHaveAttribute('target', '_blank');
    expect(screen.queryByRole('link', { name: 'acolo' })).toBeNull();
    expect(screen.getByText(/acolo/)).toBeInTheDocument();
  });

  it('never renders raw HTML or pictures', () => {
    const { container } = render(
      <ChapterText
        language="ro"
        markdown={
          'Salut <script>alert(1)</script> <img src=x onerror=alert(2)> ![p](https://x/y.png)'
        }
      />,
    );
    expect(container.querySelector('script')).toBeNull();
    expect(container.querySelector('img')).toBeNull();
  });

  it('draws a checked chapter picture with its alt text and a Report button (S1-E3-09)', () => {
    render(
      <ChapterText
        language="ro"
        markdown={`Text\n\n![Harta dealurilor](picture:${pictureId})`}
        pictures={{ [pictureId]: { state: 'visible', url: 'https://storage.test/signed' } }}
        canReportMedia
      />,
    );
    expect(screen.getByRole('img', { name: 'Harta dealurilor' })).toHaveAttribute(
      'src',
      'https://storage.test/signed',
    );
    expect(screen.getByRole('button', { name: 'actions.reportItem' })).toBeInTheDocument();
  });

  it('shows "Picture being checked" for a picture that isn\'t visible, and the marker for a removed one', () => {
    const { container } = render(
      <ChapterText
        language="ro"
        markdown={`![Unu](picture:${pictureId})\n\n![Doi](picture:1b9c2f4e-3a52-4c36-9b0e-2f7d1d0e5a11)`}
        pictures={{ [pictureId]: { state: 'removed', url: null } }}
      />,
    );
    expect(container.querySelector('img')).toBeNull();
    expect(screen.getByText('pictures.chapter.removed')).toBeInTheDocument();
    expect(screen.getByText('pictures.chapter.beingChecked')).toBeInTheDocument();
    expect(container.querySelector('p figure')).toBeNull();
  });
  it('puts the paragraph addon beside each top-level paragraph only, with its number (S1-E6-06)', () => {
    /** A stand-in for the comment marker, saying which paragraph it is beside. */
    function Marker({ block }: { block: number }) {
      return <button type="button">{`marker ${block}`}</button>;
    }
    const { container } = render(
      <ChapterText
        language="ro"
        markdown={'Primul.\n\n## Un titlu\n\nAl doilea.\n\n> Un citat'}
        paragraphAddon={Marker}
      />,
    );
    // The paragraphs are blocks 1 and 3; the heading and the quoted paragraph get no marker.
    const markers = screen.getAllByRole('button').map((button) => button.textContent);
    expect(markers).toEqual(['marker 1', 'marker 3']);
    // The block marks stay on the paragraph itself, where the share bar looks for them.
    expect(container.querySelector('.tmc-paragraph-row > p')).toHaveAttribute('data-block', '1');
  });

  it('draws paragraphs on their own without an addon', () => {
    const { container } = render(<ChapterText language="ro" markdown={'Primul.\n\nAl doilea.'} />);
    expect(container.querySelector('.tmc-paragraph-row')).toBeNull();
  });

  it('draws a poem as stanzas and lines, keeping indents (MUST-2)', () => {
    const nbsp = '\u00a0';
    const { container } = render(
      <I18nextProvider i18n={createI18n('en')}>
        <ChapterText
          language="ro"
          isPoem
          markdown={`Plouă pe acoperiș,  \n${nbsp}${nbsp}încet.  \n  \nApoi\ntace.\n\nA doua strofă.`}
        />
      </I18nextProvider>,
    );
    // Criterion 3: each stanza is a group a screen reader announces, each line a line of its own.
    const stanzas = screen.getAllByRole('group');
    expect(stanzas).toHaveLength(3);
    expect(stanzas[0]).toHaveAccessibleName('Stanza 1');
    const lines = [...(stanzas[0]?.querySelectorAll('.tmc-poem-line') ?? [])].map(
      (line) => line.textContent,
    );
    // The blank line in a stanza ends it ("  \n  \n" is a paragraph break in Markdown), so
    // the first stanza is two lines; a plain new line still starts a line in the next one.
    // LAYOUTS-4: the spaces become the line's indent step, so a wrapped line hangs under it.
    expect(lines).toEqual(['Plouă pe acoperiș,', 'încet.']);
    expect(stanzas[0]?.querySelectorAll('.tmc-poem-line')[1]).toHaveClass('tmc-poem-indent-1');
    const secondLines = [...(stanzas[1]?.querySelectorAll('.tmc-poem-line') ?? [])].map(
      (line) => line.textContent,
    );
    expect(secondLines).toEqual(['Apoi', 'tace.']);
    expect(container.querySelector('.tmc-poem')).not.toBeNull();
  });

  it('numbers every fifth line of a poem, across stanzas, and starts again after a title', () => {
    const { container } = render(
      <I18nextProvider i18n={createI18n('en')}>
        <ChapterText
          language="en"
          isPoem
          hasLineNumbers
          markdown={'One\nTwo\nThree\nFour\n\nFive\nSix\n\n### Next\n\nA\nB\nC\nD\nE'}
        />
      </I18nextProvider>,
    );
    // Board B17: the fifth line carries its number for the margin; the others carry none.
    const numbered = [...container.querySelectorAll('.tmc-poem-line[data-line-number]')];
    expect(
      numbered.map((line) => [line.textContent, line.getAttribute('data-line-number')]),
    ).toEqual([
      ['Five', '5'],
      ['E', '5'],
    ]);
  });

  it('leaves the line numbers out unless the writer switched them on (board D15)', () => {
    const { container } = render(
      <I18nextProvider i18n={createI18n('en')}>
        <ChapterText language="en" isPoem markdown={'One\nTwo\nThree\nFour\nFive'} />
      </I18nextProvider>,
    );
    expect(container.querySelectorAll('.tmc-poem-line')).toHaveLength(5);
    expect(container.querySelector('[data-line-number]')).toBeNull();
  });

  it('centres a centred poem and leaves its indents out (LAYOUTS-4)', () => {
    const nbsp = '\u00a0';
    const { container } = render(
      <I18nextProvider i18n={createI18n('en')}>
        <ChapterText
          language="en"
          isPoem
          isCentredPoem
          markdown={`### Rain\n\nThe rain  \n${nbsp.repeat(8)}came down`}
        />
      </I18nextProvider>,
    );
    expect(container.querySelector('.tmc-poem.tmc-poem--centre')).not.toBeNull();
    const lines = [...container.querySelectorAll('.tmc-poem-line')];
    expect(lines.map((line) => line.textContent)).toEqual(['The rain', 'came down']);
    expect(container.querySelector('[class*="tmc-poem-indent"]')).toBeNull();
    expect(screen.getByRole('heading', { level: 3, name: 'Rain' })).toBeInTheDocument();
  });

  it('draws a play with each name in its column and each stage direction in italics', () => {
    const { container } = render(
      <ChapterText
        language="ro"
        isPlay
        markdown={
          '## Act one\n\n### Scene 2\n\n*The lift cage, going down.*\n\n' +
          '*The cage shudders.*\n\n**MARA:** Eleven. *Twelve.*\n\n**Teo**: You count.\n\n' +
          'Not a speech, **only** bold.'
        }
      />,
    );
    // LAYOUTS-3 criterion: a speech is the name, then the line; the colon is still read aloud.
    const speeches = container.querySelectorAll('p.tmc-play-say');
    expect(speeches).toHaveLength(2);
    expect(speeches[0]?.querySelector('.tmc-play-who')?.textContent).toBe('MARA:');
    expect(speeches[0]?.querySelector('.tmc-play-line')?.textContent).toBe('Eleven. Twelve.');
    expect(speeches[1]?.querySelector('.tmc-play-who')?.textContent).toBe('Teo:');
    expect(speeches[1]?.querySelector('.tmc-play-line')?.textContent).toBe('You count.');
    // The direction straight after the scene heading sets the scene and is centred; the next isn't.
    const directions = container.querySelectorAll('p.tmc-play-direction');
    expect(directions).toHaveLength(2);
    expect(directions[0]).toHaveClass('tmc-play-setting');
    expect(directions[1]).not.toHaveClass('tmc-play-setting');
    expect(directions[1]?.querySelector('em')).toBeNull();
    // Other paragraphs stay plain, and the block numbers stay on every paragraph.
    expect(screen.getByText(/Not a speech/).tagName).toBe('P');
    expect(speeches[0]).toHaveAttribute('data-block');
    expect(container.querySelector('.tmc-play')).not.toBeNull();
  });

  it('draws prose as before, with no stanzas', () => {
    render(<ChapterText language="ro" markdown={'Un rând  \nAltul'} />);
    expect(screen.queryByRole('group')).toBeNull();
  });
});

describe('song lyrics and audio drama (S1-E3-27, S1-E3-26)', () => {
  it('a song shows each part’s name without brackets, and the name names the stanza', () => {
    const { container } = render(
      <ChapterText
        language="en"
        isPoem
        hasLineNumbers
        markdown={
          '**\\[Verse 1\\]**\\\nOne,\\\ntwo,\\\nthree,\\\nfour,\\\nfive.\n\n**\\[Chorus\\]**\\\nAgain.\n\nNo name.'
        }
      />,
    );
    const names = [...container.querySelectorAll('.tmc-song-part')].map((name) => name.textContent);
    expect(names).toEqual(['Verse 1', 'Chorus']);
    expect(screen.getByRole('group', { name: 'Chorus' })).toHaveTextContent('Again.');
    // The name is no line of the poem, so the fifth line is still "five."
    expect(container.querySelectorAll('.tmc-poem-line')).toHaveLength(7);
    expect(container.querySelector('[data-line-number]')).toHaveTextContent('five.');
  });

  it('a bold line without brackets stays a line of the poem', () => {
    const { container } = render(
      <ChapterText language="en" isPoem markdown={'**Chorus**\\\nAgain.'} />,
    );
    expect(container.querySelector('.tmc-song-part')).toBeNull();
    expect(container.querySelectorAll('.tmc-poem-line')).toHaveLength(2);
  });

  it('an audio drama puts each sound in a box, with its word before what is heard', () => {
    const { container } = render(
      <ChapterText
        language="en"
        isPlay
        markdown={'**\\[Sound\\]** Wind.\n\n**INES:** Hm.\n\n**\\[Music\\]** One *low* note.'}
      />,
    );
    const lines = [...container.querySelectorAll<HTMLElement>('p.tmc-play-sound')];
    expect(lines.map((line) => line.dataset.playSound)).toEqual(['sound', 'music']);
    // A screen reader says "Sound: Wind."
    expect(lines[0]?.querySelector('.tmc-play-sound-word')?.textContent).toBe('Sound:');
    expect(lines[1]?.querySelector('.tmc-play-sound-text')?.textContent).toBe('One low note.');
    expect(container.querySelectorAll('.tmc-play-say')).toHaveLength(1);
  });
});

describe('ChapterText footnotes (BOOKS-D05b, board B15)', () => {
  const markdown =
    'Liftul e vopsit[Se vopsește în fiecare primăvară.](footnote:) din nou.\n\nȘi scara[A doua notă.](footnote:).';

  /** Makes the window as wide as a desktop, so a note opens under its number. */
  function asWideWindow() {
    vi.spyOn(window, 'matchMedia').mockImplementation(
      (query: string) =>
        ({
          matches: true,
          media: query,
          addEventListener: () => undefined,
          removeEventListener: () => undefined,
        }) as unknown as MediaQueryList,
    );
  }

  afterEach(() => vi.restoreAllMocks());

  it('draws each footnote as a numbered button, keeping its words out of the sentence', async () => {
    render(
      <I18nextProvider i18n={createI18n('en')}>
        <ChapterText language="ro" markdown={markdown} />
      </I18nextProvider>,
    );
    const first = await screen.findByRole('button', { name: 'Footnote 1' });
    expect(first).toHaveTextContent('1');
    expect(first).toHaveAttribute('aria-expanded', 'false');
    expect(screen.getByRole('button', { name: 'Footnote 2' })).toBeInTheDocument();
    // The notes are listed under the text, in the same order.
    const notes = await screen.findByRole('region', { name: 'Notes' });
    expect(notes).toHaveTextContent('Se vopsește în fiecare primăvară.');
    expect(notes.querySelectorAll('li')).toHaveLength(2);
  });

  it('opens the note under its number from 768 px, and Escape closes it back to the number', async () => {
    asWideWindow();
    render(
      <I18nextProvider i18n={createI18n('en')}>
        <ChapterText language="ro" markdown={markdown} />
      </I18nextProvider>,
    );
    const marker = await screen.findByRole('button', { name: 'Footnote 1' });
    fireEvent.click(marker);
    const note = screen.getByRole('dialog', { name: 'Note 1' });
    expect(note).toHaveTextContent('Se vopsește în fiecare primăvară.');
    expect(marker).toHaveAttribute('aria-expanded', 'true');
    expect(marker).toHaveAttribute('aria-controls', note.id);
    fireEvent.keyDown(document, { key: 'Escape' });
    expect(screen.queryByRole('dialog')).toBeNull();
    expect(marker).toHaveFocus();
  });

  it('goes back from a note in the list to its number in the text', async () => {
    render(
      <I18nextProvider i18n={createI18n('en')}>
        <ChapterText language="ro" markdown={markdown} />
      </I18nextProvider>,
    );
    Element.prototype.scrollIntoView = vi.fn();
    const back = await screen.findByRole('link', { name: 'Back to the text, note 2' });
    const marker = await screen.findByRole('button', { name: 'Footnote 2' });
    expect(back).toHaveAttribute('href', `#${marker.id}`);
    fireEvent.click(back);
    expect(marker).toHaveFocus();
  });

  it('lists no notes for a chapter without footnotes', () => {
    render(<ChapterText language="ro" markdown={'Doar text.'} />);
    expect(screen.queryByRole('region')).toBeNull();
  });
});
