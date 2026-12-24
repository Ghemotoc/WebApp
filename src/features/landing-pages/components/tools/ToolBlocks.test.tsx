/**
 * Tests for the product pages' blocks (S1-E11-92): the hero with its try box, the rename box, the
 * picture cards, the shared steps and the closing band.
 * Calls: LandingPageView through renderWithProviders, so the lazy chunk and the hero's partner
 * are tested as a visitor gets them.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it } from 'vitest';

import type { LandingContent } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingPageView } from '../LandingPageView';

/** The same words in both languages, for the fields a test doesn't compare. */
function bothLanguages(words: Record<string, string>) {
  return { en: words, ro: words };
}

const steps = ['Join free', 'Pick Plays', 'Write scene one'].map((title) => ({
  title,
  body: `${title}, in words`,
}));

/** A short product page. Each test page has its own ids, because typed text stays in the tab. */
function pageWith(id: string): LandingContent {
  return {
    theme: 'plum',
    blocks: [
      {
        id: `${id}-hero`,
        kind: 'hero',
        showcase: 'tool',
        tint: 'lilac',
        link: '/write/new',
        ...bothLanguages({ title: 'Write a play online.', button_label: 'Join free' }),
      },
      {
        id: `${id}-try`,
        kind: 'try_play',
        en: {
          heading: 'Try the play layout',
          typed_label: 'Typed or pasted',
          readers_label: 'What readers see',
          scene: 'MARA: Was that you?',
        },
        ro: {
          heading: 'Încearcă',
          typed_label: 'Scrii sau lipești',
          readers_label: 'Ce văd cititorii',
          scene: 'MARA: Tu ai fost?',
        },
      },
      {
        id: `${id}-rename`,
        kind: 'rename_cast',
        tint: 'sky',
        ...bothLanguages({
          heading: 'Change a name once',
          field_label: 'Name in the cast',
          name: 'Mara',
          scene: 'Mara: One.\nTeo: Two.\nMara: Three.',
        }),
      },
      {
        id: `${id}-cards`,
        kind: 'picture_cards',
        ...bothLanguages({
          heading: 'Made for the stage',
          cards:
            'A cast list | Up to 60. | list | Counts ; Whispers\nBrackets | Italics. | direction | (Dark.)',
        }),
      },
      {
        id: `${id}-steps`,
        kind: 'steps',
        en: { heading: 'Start in 3 steps', entries: steps },
        ro: { heading: 'Începe', entries: steps },
      },
      {
        id: `${id}-more`,
        kind: 'more_links',
        ...bothLanguages({
          heading: 'More to try',
          links: 'Write | Every layout in one editor | /c/write',
        }),
      },
      {
        id: `${id}-end`,
        kind: 'closing',
        link: '/discover/all/classics?category=plays',
        tint: 'pink',
        ...bothLanguages({ heading: 'Write the ending', second_label: 'Read a classic play' }),
      },
    ],
  };
}

/** Draws a page as a visitor sees it. */
function drawPage(id: string, language: 'en' | 'ro' = 'en') {
  return renderWithProviders(
    <MemoryRouter>
      <LandingPageView
        content={pageWith(id)}
        language={language}
        hasEnded={false}
        pageType="information"
        extras={{ pictures: {}, featured: null, reminder: null }}
      />
    </MemoryRouter>,
    language,
  );
}

describe('a product page', () => {
  it('shows a typed name, Enter and a line in the play layout beside the box', async () => {
    drawPage('typing');
    const typed = await screen.findByRole('textbox', { name: 'Typed or pasted' });
    fireEvent.change(typed, { target: { value: 'ILINCA\nGood night.\n(She le' } });
    const readers = screen.getByRole('group', { name: 'What readers see' });
    expect(within(readers).getByText('ILINCA')).toHaveClass('tmc-play-who');
    expect(within(readers).getByText('Good night.')).toHaveClass('tmc-play-line');
    expect(within(readers).getByText('(She le')).toHaveClass('tmc-play-direction');
  });

  it('keeps a typed scene when the language changes, and translates an untouched one', async () => {
    const first = drawPage('language');
    const typed = await screen.findByRole('textbox', { name: 'Typed or pasted' });
    fireEvent.change(typed, { target: { value: 'TEO: Mine.' } });
    first.unmount();
    const second = drawPage('language', 'ro');
    expect(await screen.findByRole('textbox', { name: 'Scrii sau lipești' })).toHaveValue(
      'TEO: Mine.',
    );
    second.unmount();
    drawPage('untouched', 'ro');
    expect(await screen.findByRole('textbox', { name: 'Scrii sau lipești' })).toHaveValue(
      'MARA: Tu ai fost?',
    );
  });

  it('renames a character in every line of the scene', async () => {
    drawPage('renaming');
    const name = await screen.findByLabelText('Name in the cast');
    fireEvent.change(name, { target: { value: 'Ilinca' } });
    const band = screen.getByRole('region', { name: 'Change a name once' });
    expect(within(band).getAllByText('Ilinca')).toHaveLength(2);
    expect(within(band).queryByText('Mara')).not.toBeInTheDocument();
  });

  it('draws the cards, the steps on the thread and a closing band with both links', async () => {
    drawPage('rest');
    expect(await screen.findByRole('heading', { name: 'A cast list' })).toBeVisible();
    expect(screen.getByText('(Dark.)')).toHaveClass('italic');
    const stepsBand = screen.getByRole('region', { name: 'Start in 3 steps' });
    expect(within(stepsBand).getAllByRole('listitem')).toHaveLength(3);
    const closing = screen.getByRole('region', { name: 'Write the ending' });
    expect(within(closing).getByRole('link', { name: 'Join free' })).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fwrite%2Fnew',
    );
    expect(within(closing).getByRole('link', { name: 'Read a classic play' })).toHaveAttribute(
      'href',
      '/discover/all/classics?category=plays',
    );
  });

  it('links to another page with the words that say what waits there', async () => {
    drawPage('more');
    const box = await screen.findByRole('region', { name: 'More to try' });
    expect(
      within(box).getByRole('link', { name: 'Write Every layout in one editor' }),
    ).toHaveAttribute('href', '/c/write');
  });
});
