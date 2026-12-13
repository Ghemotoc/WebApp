/**
 * Tests for the drawn cover (story S1-E3-01; bundle CALM-4, the three looks; DoD design rules,
 * covers).
 */
import { render, screen } from '@testing-library/react';
import { describe, expect, it } from 'vitest';

import { coverDesigns, defaultChoiceFor, type DrawnCoverStyle } from './coverDesigns';
import { DrawnCover } from './DrawnCover';

const longTitle =
  'O poveste foarte lungă despre un oraș de munte și despre toți oamenii care au plecat din el';

const styles: DrawnCoverStyle[] = ['label', 'big_title', 'initial'];

describe('DrawnCover', () => {
  it('shows the full title as real text, never clipped, in every look', () => {
    for (const style of styles) {
      const { unmount } = render(
        <DrawnCover
          title={longTitle}
          choice={{ ...defaultChoiceFor('starry'), style }}
          size="card"
        />,
      );
      const title = screen.getByText(longTitle);
      // No ellipsis or line clamp anywhere on the way to the title.
      expect(title.className).not.toMatch(/truncate|line-clamp/);
      expect(title).toHaveClass('cover-words-title');
      unmount();
    }
  });

  it('keeps a title of short words at one size whatever its length, through --fit', () => {
    // Robert, DESIGN card, 26 Nov 2026, 21:07 UTC: titles no longer change size with length.
    const { container: short } = render(
      <DrawnCover title="Zori" choice={defaultChoiceFor('plum')} size="card" />,
    );
    const { container: longer } = render(
      <DrawnCover
        title="Ghemul de ață și pisica bunicii"
        choice={defaultChoiceFor('plum')}
        size="card"
      />,
    );
    const fitOf = (element: Element) =>
      (element.firstElementChild as HTMLElement).style.getPropertyValue('--fit');
    expect(fitOf(short)).toBe('1');
    expect(fitOf(longer)).toBe('1');
  });

  it('draws the label look by default, so covers saved before CALM-4 keep a label', () => {
    const { container } = render(
      <DrawnCover title="Titlu" choice={defaultChoiceFor('dots')} size="shelf" />,
    );
    expect(container.firstElementChild).toHaveAttribute('data-cover-style', 'label');
    expect(container.querySelector('.cover-label')).not.toBeNull();
  });

  it('draws the title font the writer picked, Literata when there is none', () => {
    const { container } = render(
      <DrawnCover
        title="Titlu"
        choice={{ ...defaultChoiceFor('ink'), titleFont: 'hand' }}
        size="card"
      />,
    );
    expect(container.firstElementChild).toHaveAttribute('data-title-font', 'hand');
  });

  it('on the initial look draws the first letter whole, marks included', () => {
    const { container } = render(
      <DrawnCover
        title="Șapte nopți"
        choice={{ ...defaultChoiceFor('violet'), style: 'initial' }}
        size="card"
      />,
    );
    expect(container.querySelector('.cover-glyph')).toHaveTextContent('Ș');
  });

  it('draws the initial faint, as on board Q01: 32% on a dark cover, 14% on a light one', () => {
    const dark = render(
      <DrawnCover
        title="Moth Summer"
        choice={{ ...defaultChoiceFor('blue'), style: 'initial' }}
        size="card"
      />,
    );
    const darkCover = dark.container.querySelector<HTMLElement>('[style*="--cover-glyph-opacity"]');
    expect(darkCover?.style.getPropertyValue('--cover-glyph-opacity')).toBe('0.32');
    dark.unmount();
    const light = render(
      <DrawnCover
        title="Moth Summer"
        choice={{ ...defaultChoiceFor('pink'), style: 'initial' }}
        size="card"
      />,
    );
    const lightCover = light.container.querySelector<HTMLElement>(
      '[style*="--cover-glyph-opacity"]',
    );
    expect(lightCover?.style.getPropertyValue('--cover-glyph-opacity')).toBe('0.14');
  });

  it('draws every design in every look and hides the artwork from screen readers', () => {
    for (const design of coverDesigns) {
      for (const style of styles) {
        const { container, unmount } = render(
          <DrawnCover
            title="Titlu"
            penName="lia.scrie"
            choice={{ ...defaultChoiceFor(design.key), style }}
            size="preview"
          />,
        );
        for (const svg of container.querySelectorAll('svg')) {
          expect(svg).toHaveAttribute('aria-hidden', 'true');
        }
        expect(screen.getByText('lia.scrie')).toBeInTheDocument();
        unmount();
      }
    }
  });

  it('keeps a one-word name on one line and gives every name its size step', () => {
    // Robert, 13 Dec 2026: names always fit and never split inside a word ("Shakespear / e").
    const { container, rerender } = render(
      <DrawnCover
        title="Black Beauty"
        penName="@lia.writes"
        choice={defaultChoiceFor('ink')}
        size="card"
      />,
    );
    const username = container.querySelector<HTMLElement>('.cover-words-by');
    expect(username).toHaveAttribute('data-one-word', 'true');
    expect(username?.style.getPropertyValue('--writer-fit')).toBe('1');
    rerender(
      <DrawnCover
        title="Timon of Athens"
        penName="William Shakespeare"
        choice={defaultChoiceFor('ink')}
        size="card"
      />,
    );
    const penName = container.querySelector<HTMLElement>('.cover-words-by');
    expect(penName).not.toHaveAttribute('data-one-word');
    expect(penName).toHaveTextContent('William Shakespeare');
  });

  it('draws a painted classic saved before the move as a plain cover, with no picture', () => {
    // Robert, 4 Dec 2026, 21:13 UTC: the three painted classics lose their artwork (NEWLOOK-1b).
    const { container } = render(
      <DrawnCover
        title="The Raven"
        penName="Edgar Allan Poe"
        choice={defaultChoiceFor('classic_the_raven')}
        size="card"
      />,
    );
    expect(container.querySelector('img')).toBeNull();
    expect(container.querySelector('.cover-label')).toHaveTextContent('The Raven');
  });

  it('paints an Ink cover through the night-aware token and the other colours as they are', () => {
    // Board Q01n: Ink turns #3A1547 at night; the token does it, so the cover reads it.
    const { container, rerender } = render(
      <DrawnCover title="Moth Summer" choice={defaultChoiceFor('ink')} size="card" />,
    );
    const cover = container.querySelector<HTMLElement>('[data-cover-design]');
    expect(cover?.style.backgroundColor).toBe('var(--cover-ink, #2A0E33)');
    rerender(<DrawnCover title="Moth Summer" choice={defaultChoiceFor('coral')} size="card" />);
    expect(container.querySelector<HTMLElement>('[data-cover-design]')?.style.backgroundColor).toBe(
      'rgb(255, 107, 74)',
    );
  });

  it('draws a cover saved in a retired colour in its old colour until the migration moves it', () => {
    // NEWLOOK-1b, done when 3: seaglass stays #0F766E until the map is applied.
    const { container } = render(
      <DrawnCover title="Ion" choice={defaultChoiceFor('seaglass')} size="card" />,
    );
    expect(container.querySelector('img')).toBeNull();
    expect(container.firstElementChild).toHaveStyle({ backgroundColor: '#0F766E' });
  });

  it('can be hidden entirely when the title is repeated as text beside it', () => {
    const { container } = render(
      <DrawnCover title="Titlu" choice={defaultChoiceFor('sky')} size="shelf" isDecorative />,
    );
    expect(container.firstElementChild).toHaveAttribute('aria-hidden', 'true');
  });
});
