/**
 * Tests for the page "Guess the title" of a story (S1-E11-114, board D24): picking up to three
 * paragraphs, the yes, a refused yes, and the plain message when there is nothing to pick.
 */
import { fireEvent, screen } from '@testing-library/react';
import { MemoryRouter, Route, Routes } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import type { GuessGameParagraph, GuessGameStory } from '../api/guessGame';

import { GuessGamePage } from './GuessGamePage';

const save = vi.fn();
let story: GuessGameStory | null = null;
let refusal: string | undefined;

/** Four paragraphs of one chapter. */
const paragraphs: GuessGameParagraph[] = ['One', 'Two', 'Three', 'Four'].map((word) => ({
  chapterCode: 'lift0001',
  paragraphKey: word,
  passage: `${word} paragraph of the story.`,
}));

vi.mock('../hooks/useGuessGame', () => ({
  useGuessGame: () => ({
    story,
    isSignedIn: true,
    isKnown: true,
    loadFailed: false,
    save: { mutate: save, isPending: false, isError: false, data: refusal },
  }),
  useGuessGameParagraphs: () => ({ paragraphs, isLoading: false, loadFailed: false }),
}));
vi.mock('@/features/writing/hooks/useMyStories', () => ({
  useMyStories: () => ({
    isKnown: true,
    stories: [{ slug: 'under-the-lift', title: 'Under the Lift', languageCode: 'en' }],
  }),
}));

/** Shows the page for the story. */
function show() {
  renderWithProviders(
    <MemoryRouter initialEntries={['/write/s/under-the-lift/settings/guess-the-title']}>
      <Routes>
        <Route path="/write/s/:storySlug/settings/guess-the-title" element={<GuessGamePage />} />
      </Routes>
    </MemoryRouter>,
    'en',
  );
}

/** The button that says yes. */
const yes = () => screen.getByRole('button', { name: 'Show in the game' });

describe('the page where a writer picks paragraphs', () => {
  beforeEach(() => {
    vi.clearAllMocks();
    refusal = undefined;
    story = {
      state: 'ready',
      picked: 0,
      since: null,
      left: 0,
      chapters: [{ code: 'lift0001', title: 'Between floors', position: 1 }],
      picks: [],
    };
  });

  it('sends nothing until the writer picks and says yes', () => {
    show();
    expect(yes()).toBeDisabled();
    fireEvent.click(screen.getByRole('checkbox', { name: /Two paragraph/ }));
    expect(save).not.toHaveBeenCalled();
    fireEvent.click(yes());
    expect(save.mock.calls[0]?.[0]).toEqual([paragraphs[1]]);
  });

  it('takes three paragraphs and no fourth, until one is cleared', () => {
    show();
    const boxes = screen.getAllByRole('checkbox');
    boxes.slice(0, 3).forEach((box) => fireEvent.click(box));
    expect(screen.getByText('Three are picked. Clear one to pick another.')).toBeVisible();
    expect(boxes[3]).toBeDisabled();
    fireEvent.click(boxes[0] as HTMLElement);
    expect(boxes[3]).toBeEnabled();
  });

  it('says why a yes was not saved', () => {
    refusal = 'paragraph_changed';
    show();
    expect(screen.getByRole('alert')).not.toBeEmptyDOMElement();
  });

  it('says that there is nothing to pick when the choice is not there', () => {
    story = null;
    show();
    expect(screen.getByText('There’s nothing to pick for this story.')).toBeVisible();
    expect(screen.queryByRole('checkbox')).toBeNull();
  });
});
