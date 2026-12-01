/**
 * Tests for one guide's page (story GUIDES-2; boards A13 and A14): a visitor sees the guide with
 * its byline, steps, Try it, Next and the sign-up band, and "Join to try it" keeps the exercise
 * for after sign-up; a member gets "Start a draft" and no band; a guide asked for under another
 * area says it isn't here.
 */
import { screen } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { useSession } from '@/features/auth/hooks/useSession';
import { renderWithProviders } from '@/test/renderWithProviders';

import { GuidePage } from './GuidePage';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));
vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({
  useFeatureFlags: () => ({ isOn: (_key: string, safeDefault: boolean) => safeDefault }),
}));

/** The live entries each kind gives. */
const live: Record<string, unknown[]> = {
  guide: [
    {
      entryKey: 'how-to-start-a-story',
      languageCode: 'en',
      showFrom: '2026-11-28',
      content: {
        title: 'How to start a story',
        summary: 'Start when something changes.',
        subtitle: 'Start late, give readers one person to follow.',
        area: 'start',
        level: 'first_steps',
        order: 1,
        minutes: 5,
        intro: 'A good opening makes one promise.',
        steps: [
          { heading: 'Start when something changes.', body: 'Begin on the day that is different.' },
          {
            heading: 'End the first scene with a question.',
            body: 'That question turns the page.',
          },
        ],
        example: {
          title: 'The Metamorphosis',
          author: 'Franz Kafka',
          text: 'The change is in the first sentence.',
          link: '/s/the-metamorphosis',
        },
        tryIt: { title: 'Your first 150 words', text: 'Write the first 150 words.', minutes: 10 },
        related: ['finding-an-idea'],
        author: 'robert',
        picks: [],
      },
    },
    {
      entryKey: 'finding-an-idea',
      languageCode: 'en',
      showFrom: '2026-11-28',
      content: {
        title: 'Finding a story idea',
        summary: 'Ideas come from a what if.',
        subtitle: '',
        area: 'start',
        level: 'first_steps',
        order: 2,
        minutes: 4,
        intro: 'Ideas.',
        steps: [{ heading: 'Notice.', body: 'Look.' }],
        tryIt: { title: 'Five what ifs', text: 'Write five.', minutes: 10 },
        related: [],
        author: 'robert',
        picks: [],
      },
    },
  ],
  guide_area: [
    {
      entryKey: 'start',
      languageCode: 'en',
      showFrom: '2026-11-28',
      content: { title: 'Start', summary: 'Begin.', order: 1 },
    },
  ],
  guide_author: [
    {
      entryKey: 'robert',
      languageCode: 'en',
      showFrom: '2026-11-28',
      content: { name: 'Robert', role: 'Founder', bio: 'Wrote them.' },
    },
  ],
};

vi.mock('@/features/website/hooks/useWebsiteContent', () => ({
  useWebsiteContent: (kind: string) => ({
    entries: live[kind] ?? [],
    isLoaded: true,
    readFailed: false,
  }),
}));

/** Opens a guide's address. */
function openGuide(path: string) {
  const router = createMemoryRouter(
    [{ path: '/:country/:language/guides/:areaKey/:guideKey', element: <GuidePage /> }],
    { initialEntries: [path] },
  );
  renderWithProviders(<RouterProvider router={router} />, 'en');
}

describe('GuidePage', () => {
  it('shows a visitor the guide, its byline, steps, Try it, Next and the sign-up band', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/ro/en/guides/start/how-to-start-a-story');
    expect(
      await screen.findByRole('heading', { level: 1, name: 'How to start a story' }),
    ).toBeTruthy();
    expect(screen.getByText('Start late, give readers one person to follow.')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Robert' })).toHaveAttribute(
      'href',
      '/ro/en/guides/authors/robert',
    );
    expect(
      screen.getByRole('heading', { level: 2, name: 'Start when something changes.' }),
    ).toBeTruthy();
    expect(screen.getByRole('complementary', { name: 'Classic example' })).toBeTruthy();
    // "Join to try it" keeps the exercise for after sign-up.
    expect(screen.getByRole('link', { name: 'Join to try it' })).toHaveAttribute(
      'href',
      `/sign-up?next=${encodeURIComponent('/write/new?guide=how-to-start-a-story')}`,
    );
    expect(screen.getByRole('link', { name: 'Finding a story idea' })).toHaveAttribute(
      'href',
      '/ro/en/guides/start/finding-an-idea',
    );
    expect(screen.getByRole('heading', { name: 'Write the next chapter here' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Join' })).toHaveAttribute('href', '/sign-up');
  });

  it('gives a member "Start a draft" and no sign-up band', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    openGuide('/ro/en/guides/start/how-to-start-a-story');
    expect(await screen.findByRole('link', { name: 'Start a draft' })).toHaveAttribute(
      'href',
      '/write/new?guide=how-to-start-a-story',
    );
    expect(screen.queryByRole('heading', { name: 'Write the next chapter here' })).toBeNull();
  });

  it('says a guide asked for under another area isn’t here', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/ro/en/guides/characters/how-to-start-a-story');
    expect(await screen.findByRole('heading', { name: 'This guide isn’t here' })).toBeTruthy();
  });
});
