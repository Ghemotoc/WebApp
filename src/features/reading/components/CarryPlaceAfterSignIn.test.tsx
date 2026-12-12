/**
 * Tests for CarryPlaceAfterSignIn (BUGS, Robert, 12 Dec 2026: "I pressed on a chapter that showed
 * up on my home page, read a bit, I signed in, but it did not show up in my library").
 * Proves: a place kept while signed out is saved once someone is signed in, and nothing is saved
 * while still signed out.
 * Who runs it: `npm test` (Vitest).
 */
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, waitFor } from '@testing-library/react';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { useSession } from '@/features/auth/hooks/useSession';
import { saveReadingPosition } from '@/features/library/api/library';

import { keepPlaceBeforeSignIn } from '../lib/placeBeforeSignIn';

import { CarryPlaceAfterSignIn } from './CarryPlaceAfterSignIn';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));
vi.mock('@/features/account/hooks/useMyNames', () => ({ requireClient: vi.fn(async () => ({})) }));
vi.mock('@/features/library/api/library', () => ({ saveReadingPosition: vi.fn(async () => {}) }));

const place = {
  storySlug: 'salt-hours',
  chapterCode: 'c1',
  percent: 42,
  deviceKind: 'phone' as const,
};

/** Draws the component inside a query client. */
function draw() {
  render(
    <QueryClientProvider client={new QueryClient()}>
      <CarryPlaceAfterSignIn />
    </QueryClientProvider>,
  );
}

afterEach(() => {
  localStorage.clear();
  vi.clearAllMocks();
});

describe('CarryPlaceAfterSignIn', () => {
  it('saves the place read before signing in once the member is signed in', async () => {
    keepPlaceBeforeSignIn(place);
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    draw();
    await waitFor(() => expect(saveReadingPosition).toHaveBeenCalledWith({}, place));
    expect(localStorage.getItem('ghemotoc:place-before-sign-in')).toBeNull();
  });

  it('saves nothing while the visitor is still signed out', async () => {
    keepPlaceBeforeSignIn(place);
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    draw();
    await new Promise((resolve) => setTimeout(resolve, 20));
    expect(saveReadingPosition).not.toHaveBeenCalled();
    expect(localStorage.getItem('ghemotoc:place-before-sign-in')).not.toBeNull();
  });
});
