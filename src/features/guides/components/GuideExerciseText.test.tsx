/**
 * Tests for the words of a guide's exercise (S1-E11-130): the "Try it" box at the end of the guide
 * and the note above a new draft both draw lists, paragraphs, links and italics, as the guide's
 * steps do, and show no Markdown signs.
 */
import { screen, within } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { renderWithProviders } from '@/test/renderWithProviders';

import { GuideExerciseNote } from './GuideExerciseNote';
import { GuideTryIt } from './GuideTryIt';

vi.mock('@/features/auth/hooks/useSession', () => ({
  useSession: () => ({ userId: null, isKnown: true }),
}));

/** An exercise with everything the guides use: two paragraphs, a list, a link and italics. */
const tryIt = vi.hoisted(() => ({
  title: 'Read the terms',
  text: 'Open the [terms](/legal/terms).\n\nWrite down:\n\n- who owns the *story*\n- who may print it',
  minutes: 10,
}));

// The note asks for the guide by its address; this one is live, in Romanian.
vi.mock('../hooks/useGuide', () => ({
  useGuide: () => ({
    guide: { entryKey: 'terms', languageCode: 'ro', content: { title: 'Drepturi', tryIt } },
  }),
}));

/** The two places that show the exercise. */
const places = [
  ['the box at the end of a guide', <GuideTryIt tryIt={tryIt} guideKey="terms" language="ro" />],
  ['the note above a new draft', <GuideExerciseNote />],
] as const;

describe('the words of a guide’s exercise', () => {
  it.each(places)('%s shows lists, paragraphs, links and italics', (_name, place) => {
    const { container } = renderWithProviders(
      <MemoryRouter initialEntries={['/write/new?guide=terms']}>{place}</MemoryRouter>,
      'en',
    );
    // Step 1: each piece of the text is a real element.
    expect(screen.getByRole('link', { name: 'terms' })).toHaveAttribute('href', '/legal/terms');
    expect(within(screen.getByRole('list')).getAllByRole('listitem')).toHaveLength(2);
    expect(screen.getByText('story').tagName).toBe('EM');
    expect(screen.getByText('Write down:').tagName).toBe('P');
    // Step 2: no signs are left, and a screen reader hears the guide's language.
    expect(container.textContent).not.toMatch(/\]\(|\*|- who/);
    expect(screen.getByRole('list').closest('[lang]')).toHaveAttribute('lang', 'ro');
  });
});
