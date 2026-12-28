/**
 * Tests for one guide's page (story GUIDES-2; boards A13 and A14): a visitor sees the guide with
 * its byline, steps, Try it, Next and the sign-up band, and "Join to try it" keeps the exercise
 * for after sign-up; a member gets "Start a draft" and no band; a guide asked for under another
 * area says it isn't here; the guide doesn't wait for the other guides' cards (S1-E5-42). Since
 * S1-E11-123: the contents beside the steps and in the bar, the exercise after the steps, and the
 * book's box, which is left out for a reader who may not open the story.
 */
import { fireEvent, screen, within } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { useSession } from '@/features/auth/hooks/useSession';
import { renderWithProviders } from '@/test/renderWithProviders';

import { GuidesRoutes } from './GuidesRoutes';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));
vi.mock('@/features/flags/hooks/useFeatureFlags', () => ({
  useFeatureFlags: () => ({ isOn: (_key: string, safeDefault: boolean) => safeDefault }),
}));

/** The linked story as this reader sees it; null when they may not open it. */
const book = vi.hoisted(() => ({ story: null as Record<string, unknown> | null }));
vi.mock('@/features/reading/hooks/useStoryPage', () => ({
  useStoryPage: (slug: string) => ({ story: slug === '' ? null : book.story }),
}));

/** A story the reader may open. */
const openStory = {
  id: '00000000-0000-4000-8000-000000000001',
  slug: 'the-metamorphosis',
  title: 'The Metamorphosis',
  coverKind: 'automatic',
  drawnCover: null,
  writer: { displayName: 'Franz Kafka', handle: 'classics' },
  unavailableHere: false,
};

/** The live entries each kind gives. */
const live: Record<string, { entryKey: string; [part: string]: unknown }[]> = {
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
        tryIt: {
          title: 'Your first 150 words',
          text: 'Write the first 150 words. Read the [tips](/help/tips).',
          minutes: 10,
        },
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

/** What the reads give: the cards can still be on their way. */
const reads = vi.hoisted(() => ({ areCardsLoaded: true }));

vi.mock('@/features/website/hooks/useWebsiteContent', () => {
  const answer = (entries: unknown[], isLoaded = true) => ({
    entries: isLoaded ? entries : [],
    isLoaded,
    readFailed: false,
  });
  return {
    useWebsiteContent: (kind: string) => answer(live[kind] ?? []),
    // The cards, or one guide by its address ("guide:finding-an-idea").
    useLiveContent: ({ name }: { name: string }) =>
      name === 'guide_cards'
        ? answer(live.guide ?? [], reads.areCardsLoaded)
        : answer((live.guide ?? []).filter((guide) => name === `guide:${guide.entryKey}`)),
    useContentVisitor: () => ({ visitor: { country: 'RO', language: 'en' }, isKnown: false }),
  };
});

/** Opens a guide's address. */
function openGuide(path: string) {
  const router = createMemoryRouter([{ path: '/guides/*', element: <GuidesRoutes /> }], {
    initialEntries: [path],
  });
  renderWithProviders(<RouterProvider router={router} />, 'en');
}

describe('GuidePage', () => {
  beforeEach(() => {
    book.story = openStory;
  });

  it('links each step and the exercise from the contents, the first step marked', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/guides/start/how-to-start-a-story');
    // The bar and the list beside the steps carry the same name; a browser shows one of them.
    const [contents] = await screen.findAllByRole('navigation', { name: 'In this guide' });
    const links = within(contents as HTMLElement).getAllByRole('link');
    expect(links.map((link) => link.getAttribute('href'))).toEqual([
      '#step-1',
      '#step-2',
      '#guide-try-it',
    ]);
    expect(links.map((link) => link.getAttribute('aria-current'))).toEqual(['true', null, null]);
    expect(links[2]).toHaveTextContent('Your first 150 words');
  });

  it('opens the steps from the bar, and closes them on a pick and on Escape', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/guides/start/how-to-start-a-story');
    const bar = await screen.findByRole('button', {
      name: '1 of 2 · Start when something changes',
    });
    expect(bar).toHaveAttribute('aria-expanded', 'false');
    // Picking a step closes the list.
    fireEvent.click(bar);
    expect(bar).toHaveAttribute('aria-expanded', 'true');
    const nav = bar.closest('nav') as HTMLElement;
    fireEvent.click(within(nav).getByRole('link', { name: 'End the first scene with a question' }));
    expect(bar).toHaveAttribute('aria-expanded', 'false');
    // Escape closes it and gives the button the focus back.
    fireEvent.click(bar);
    fireEvent.keyDown(document, { key: 'Escape' });
    expect(bar).toHaveAttribute('aria-expanded', 'false');
    expect(bar).toHaveFocus();
  });

  it('shows the exercise after the steps, then the book', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/guides/start/how-to-start-a-story');
    await screen.findByRole('heading', { level: 1 });
    const headings = screen.getAllByRole('heading', { level: 2 }).map((item) => item.textContent);
    expect(headings.slice(-4)).toEqual([
      'Your first 150 words',
      'The Metamorphosis, Franz Kafka',
      'Next',
      'Write the next chapter here',
    ]);
    // A link in the exercise's words is a real link.
    expect(screen.getByRole('link', { name: 'tips' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Read the first chapter' })).toHaveAttribute(
      'href',
      '/s/the-metamorphosis',
    );
  });

  it.each([
    ['may not open the story', null],
    ['is in a country where it is hidden', { ...openStory, unavailableHere: true }],
  ])('leaves the book out when the reader %s', async (_reason, story) => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    book.story = story;
    openGuide('/guides/start/how-to-start-a-story');
    await screen.findByRole('heading', { level: 1 });
    expect(screen.queryByRole('complementary', { name: 'Classic example' })).toBeNull();
  });

  it('shows a visitor the guide, its byline, steps, Try it, Next and the sign-up band', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/guides/start/how-to-start-a-story');
    expect(
      await screen.findByRole('heading', { level: 1, name: 'How to start a story' }),
    ).toBeTruthy();
    expect(screen.getByText('Start late, give readers one person to follow.')).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Robert' })).toHaveAttribute(
      'href',
      '/guides/authors/robert',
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
    expect(screen.getByRole('link', { name: /^Finding a story idea/ })).toHaveAttribute(
      'href',
      '/guides/start/finding-an-idea',
    );
    expect(screen.getByRole('heading', { name: 'Write the next chapter here' })).toBeTruthy();
    expect(screen.getByRole('link', { name: 'Join free' })).toHaveAttribute('href', '/sign-up');
  });

  it('shows the guide while the other guides’ cards are still on their way', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    reads.areCardsLoaded = false;
    openGuide('/guides/start/how-to-start-a-story');
    expect(
      await screen.findByRole('heading', { level: 1, name: 'How to start a story' }),
    ).toBeTruthy();
    expect(screen.queryByRole('link', { name: /^Finding a story idea/ })).toBeNull();
    reads.areCardsLoaded = true;
  });

  it('says an unknown guide isn’t here', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/guides/start/no-such-guide');
    expect(await screen.findByRole('heading', { name: 'This guide isn’t here' })).toBeTruthy();
  });

  it('gives a member "Start a draft" and no sign-up band', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    openGuide('/guides/start/how-to-start-a-story');
    expect(await screen.findByRole('link', { name: 'Start a draft' })).toHaveAttribute(
      'href',
      '/write/new?guide=how-to-start-a-story',
    );
    expect(screen.queryByRole('heading', { name: 'Write the next chapter here' })).toBeNull();
  });

  it('says a guide asked for under another area isn’t here', async () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    openGuide('/guides/characters/how-to-start-a-story');
    expect(await screen.findByRole('heading', { name: 'This guide isn’t here' })).toBeTruthy();
  });
});
