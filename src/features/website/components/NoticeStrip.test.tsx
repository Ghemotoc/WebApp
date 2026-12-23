/**
 * Tests for NoticeStrip (NOTICE-1; Robert, 22 Dec 2026): who sees a notice, and its full width.
 * The session and the published notices are stand-ins; the real path is in e2e/website-cms.spec.ts.
 */
import { render, screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { beforeEach, describe, expect, it, vi } from 'vitest';

import { noticeContentSchema } from '@/schemas/websiteContent';

import { NoticeStrip } from './NoticeStrip';

const stand = vi.hoisted(() => ({
  session: { userId: null as string | null, isKnown: true },
  notices: [] as unknown[],
}));
vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: () => stand.session }));
vi.mock('../hooks/useWebsiteContent', () => ({
  useWebsiteContent: () => ({ entries: stand.notices }),
}));

/** One live notice; an audience left out is a notice from before NOTICE-1. */
function notice(entryKey: string, showFrom: string, audience?: string) {
  const content = noticeContentSchema.parse({
    texts: { en: `Words of ${entryKey}` },
    link: '/legal/privacy',
    noticeType: 'important',
    showOn: 'all',
    ...(audience === undefined ? {} : { audience }),
  });
  return { entryKey, marketCode: null, languageCode: 'en', showFrom, content };
}

/** Draws the strip on the home page. */
function renderStrip() {
  render(
    <MemoryRouter>
      <NoticeStrip />
    </MemoryRouter>,
  );
}

describe('NoticeStrip (NOTICE-1)', () => {
  beforeEach(() => {
    stand.session = { userId: null, isKnown: true };
    stand.notices = [notice('members-news', '2026-12-22', 'members')];
  });

  it('a visitor does not see a notice for members', () => {
    renderStrip();
    expect(screen.queryByRole('region')).toBeNull();
  });

  it('nothing shows while it is not known whether someone is signed in', () => {
    stand.session = { userId: null, isKnown: false };
    renderStrip();
    expect(screen.queryByRole('region')).toBeNull();
  });

  it('a signed-in member sees it, and its words are not stopped at 66 characters', () => {
    stand.session = { userId: 'member', isKnown: true };
    renderStrip();
    expect(screen.getByText('Words of members-news')).toHaveClass('max-w-none');
  });

  it('a visitor sees an older notice for everyone instead of a newer one for members', () => {
    stand.notices.push(notice('open-news', '2026-12-01'));
    renderStrip();
    expect(screen.getByText('Words of open-news')).toBeInTheDocument();
  });
});
