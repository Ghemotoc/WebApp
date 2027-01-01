/**
 * Tests for the live numbers at the end of the About us page (S1-E5-15): the six cards and their
 * order, a 0 and a country list without a country leave no card and no gap (S1-E5-47), nothing at all when the numbers
 * can't be read, and a count that a screen reader and a reader with less motion never notice.
 * Calls: AboutNumbers with useAboutNumbers mocked, and fetchAboutNumbers with a small stand-in
 * for the database.
 */
import { act, screen, within } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';

import { brand } from '@/config/brand';
import type { AppSupabaseClient } from '@/lib/supabase';
import { renderWithProviders } from '@/test/renderWithProviders';

import { fetchAboutNumbers, type AboutNumbers as Numbers } from '../../api/aboutNumbers';
import { useAboutNumbers } from '../../hooks/useAboutNumbers';

import AboutNumbers from './AboutNumbers';

vi.mock('../../hooks/useAboutNumbers', () => ({ useAboutNumbers: vi.fn() }));

/** Numbers that need a thousands separator, and two countries. */
const numbers: Numbers = {
  members: 312,
  countries: [
    { code: 'RO', members: 40 },
    { code: 'SE', members: 10 },
  ],
  memberWorks: 1204,
  languages: 131,
  classicAuthors: 9700,
  classicWorks: 24150,
};

/** The database's answer with the same numbers. */
const databaseAnswer = {
  members: 312,
  countries: [
    { country: 'RO', members: 40 },
    { country: 'SE', members: 10 },
  ],
  member_works: 1204,
  languages: 131,
  classic_authors: 9700,
  classic_works: 24150,
};

/** A stand-in for the database that gives one answer. */
function databaseWith(answer: { data: unknown; error: { message: string } | null }) {
  return { rpc: vi.fn(async () => answer) } as unknown as AppSupabaseClient;
}

/** The section's cards, in the order they stand. */
function cards(): HTMLElement[] {
  const list = within(screen.getByRole('region')).getAllByRole('list')[0];
  return Array.from(list?.children ?? []) as HTMLElement[];
}

/** Starts the count of every number, as scrolling to it does. */
let bringIntoView: () => void;

beforeEach(() => {
  const watchers: IntersectionObserverCallback[] = [];
  vi.stubGlobal(
    'IntersectionObserver',
    class {
      constructor(callback: IntersectionObserverCallback) {
        watchers.push(callback);
      }
      observe = vi.fn();
      disconnect = vi.fn();
    },
  );
  bringIntoView = () => {
    const entries = [{ isIntersecting: true }] as unknown as IntersectionObserverEntry[];
    for (const watcher of watchers) watcher(entries, {} as IntersectionObserver);
  };
});

afterEach(() => {
  vi.useRealTimers();
  vi.unstubAllGlobals();
  vi.restoreAllMocks();
});

describe('the numbers of the About us page', () => {
  it('shows six cards in the agreed order, each number written as the language writes it', () => {
    vi.mocked(useAboutNumbers).mockReturnValue(numbers);
    renderWithProviders(<AboutNumbers language="en" />, 'en');
    expect(
      screen.getByRole('heading', { level: 2, name: `${brand.productName} in numbers` }),
    ).toBeInTheDocument();
    const words = cards().map((card) => card.textContent);
    expect(words).toHaveLength(6);
    expect(words[0]).toContain('312 members');
    expect(words[1]).toContain('Where most members are');
    expect(words[2]).toContain('1,204 works by members');
    expect(words[3]).toContain('131 languages to read');
    expect(words[4]).toContain('9,700 classic authors');
    expect(words[5]).toContain('24,150 classic works, free to read');
  });

  it('writes numbers, words and countries in the language of the page', () => {
    vi.mocked(useAboutNumbers).mockReturnValue(numbers);
    renderWithProviders(<AboutNumbers language="ro" />, 'ro');
    expect(cards()[5]).toHaveTextContent('24.150 opere clasice de citit gratuit');
    expect(cards()[1]).toHaveTextContent('Suedia');
  });

  it('lists each country with its flag, its name and its number', () => {
    vi.mocked(useAboutNumbers).mockReturnValue(numbers);
    renderWithProviders(<AboutNumbers language="en" />, 'en');
    const countries = within(cards()[1] as HTMLElement).getAllByRole('listitem');
    expect(countries.map((country) => country.textContent)).toEqual(['Romania 40', 'Sweden 10']);
    expect(countries[1]?.querySelector('img')).toHaveAttribute('src', '/flags/se.svg');
  });

  it('shows five cards and no gap while no country has 5 members', () => {
    vi.mocked(useAboutNumbers).mockReturnValue({ ...numbers, countries: [] });
    renderWithProviders(<AboutNumbers language="en" />, 'en');
    expect(cards()).toHaveLength(5);
    expect(screen.queryByText('Where most members are')).not.toBeInTheDocument();
    // Two full rows of twelve columns: 6 + 6, then 3 + 3 + 6.
    const widths = cards().map((card) => Number(/lg:col-span-(\d+)/.exec(card.className)?.[1]));
    expect(widths).toEqual([6, 6, 3, 3, 6]);
  });

  it('leaves out the card of a 0 and shows the others', () => {
    vi.mocked(useAboutNumbers).mockReturnValue({ ...numbers, countries: [], memberWorks: 0 });
    renderWithProviders(<AboutNumbers language="en" />, 'en');
    expect(cards().map((card) => card.textContent)).toEqual([
      expect.stringContaining('312 members'),
      expect.stringContaining('131 languages to read'),
      expect.stringContaining('9,700 classic authors'),
      expect.stringContaining('24,150 classic works, free to read'),
    ]);
    expect(screen.queryByText(/works by members/)).not.toBeInTheDocument();
  });

  it('shows the section with one or two cards, and leaves it out with none', () => {
    const none = {
      members: 0,
      countries: [],
      memberWorks: 0,
      languages: 0,
      classicAuthors: 0,
      classicWorks: 0,
    };
    /** How many cards the page draws for these numbers. */
    const cardsFor = (shown: Partial<typeof numbers>) => {
      vi.mocked(useAboutNumbers).mockReturnValue({ ...none, ...shown });
      const { unmount } = renderWithProviders(<AboutNumbers language="en" />, 'en');
      const drawn = screen.queryAllByRole('listitem').length;
      unmount();
      return drawn;
    };
    expect(cardsFor({ members: 312, classicWorks: 24150 })).toBe(2);
    expect(cardsFor({ classicWorks: 24150 })).toBe(1);
    expect(cardsFor({})).toBe(0);
  });

  it('leaves the section out when there are no numbers to show', () => {
    vi.mocked(useAboutNumbers).mockReturnValue(null);
    renderWithProviders(<AboutNumbers language="en" />, 'en');
    expect(screen.queryByRole('region')).not.toBeInTheDocument();
    expect(screen.queryByText('0')).not.toBeInTheDocument();
  });

  it('counts up for the eyes, while a screen reader reads each final number once', () => {
    vi.useFakeTimers();
    vi.mocked(useAboutNumbers).mockReturnValue(numbers);
    renderWithProviders(<AboutNumbers language="en" />, 'en');
    const [seen, heard] = Array.from(cards()[5]?.querySelectorAll('b > span') ?? []);
    act(() => {
      bringIntoView();
      vi.advanceTimersByTime(300);
    });
    // Part of the way: the eyes see a smaller number, a screen reader the final one.
    expect(seen).toHaveAttribute('aria-hidden', 'true');
    expect(seen?.textContent).not.toBe('24,150');
    expect(heard).toHaveTextContent('24,150');
    act(() => {
      vi.advanceTimersByTime(1000);
    });
    expect(seen).toHaveTextContent('24,150');
  });

  it('stands still when less motion is asked for', () => {
    vi.useFakeTimers();
    vi.spyOn(window, 'matchMedia').mockImplementation(
      (query) => ({ matches: query.includes('reduce') }) as MediaQueryList,
    );
    vi.mocked(useAboutNumbers).mockReturnValue(numbers);
    renderWithProviders(<AboutNumbers language="en" />, 'en');
    act(() => {
      bringIntoView();
      vi.advanceTimersByTime(300);
    });
    expect(cards()[5]?.querySelector('b > span')).toHaveTextContent('24,150');
  });
});

describe('reading the numbers', () => {
  it('takes the stored totals from the database', async () => {
    const client = databaseWith({ data: databaseAnswer, error: null });
    await expect(fetchAboutNumbers(client)).resolves.toEqual(numbers);
  });

  it('gives null when the database has nothing to show', async () => {
    const client = databaseWith({ data: null, error: null });
    await expect(fetchAboutNumbers(client)).resolves.toBeNull();
  });

  it('takes a 0, because the page leaves its card out', async () => {
    const client = databaseWith({ data: { ...databaseAnswer, member_works: 0 }, error: null });
    await expect(fetchAboutNumbers(client)).resolves.toEqual({ ...numbers, memberWorks: 0 });
  });

  it('refuses a number below 0 and an answer it does not know', async () => {
    const below = databaseWith({ data: { ...databaseAnswer, members: -1 }, error: null });
    await expect(fetchAboutNumbers(below)).rejects.toThrow();
    const failed = databaseWith({ data: null, error: { message: 'No connection' } });
    await expect(fetchAboutNumbers(failed)).rejects.toThrow('No connection');
  });
});
