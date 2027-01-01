/**
 * Story S1-E20-03: the three ways to start open the right forum's form, and "Newest threads" lists
 * what the database sends, or says there are no conversations yet.
 */
import { render, screen } from '@testing-library/react';
import { I18nextProvider } from 'react-i18next';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { createI18n } from '@/lib/i18n';

import type { NewestThread } from '../api/forumNewest';
import { useNewestThreads } from '../hooks/useNewestThreads';

import { NewestThreads } from './NewestThreads';
import { TogetherStarters } from './TogetherStarters';

vi.mock('../hooks/useNewestThreads', () => ({ useNewestThreads: vi.fn() }));

/** Renders inside the router and the English texts. */
function show(node: React.ReactNode) {
  render(
    <I18nextProvider i18n={createI18n('en')}>
      <MemoryRouter>{node}</MemoryRouter>
    </I18nextProvider>,
  );
}

const thread: NewestThread = {
  forumSlug: 'introductions',
  forumName: 'Introductions',
  number: 12,
  title: 'Hello from a new reader',
  writerName: 'inkwolf',
  createdAt: new Date().toISOString(),
  replyCount: 0,
};

describe('Together while the community is young', () => {
  it('opens the new thread form of each forum from its card', () => {
    show(<TogetherStarters isFirst />);
    expect(screen.getByRole('heading', { name: 'Start the first conversation' })).toBeVisible();
    const addresses = screen.getAllByRole('link').map((link) => link.getAttribute('href'));
    expect(addresses).toEqual([
      '/forums/introductions/new',
      '/forums/feedback-swap/new',
      '/forums/book-talk/new',
    ]);
  });

  it('says "Start a conversation" once there is a thread', () => {
    show(<TogetherStarters isFirst={false} />);
    expect(screen.getByRole('heading', { name: 'Start a conversation' })).toBeVisible();
  });

  it('lists the newest threads with their forum and writer', () => {
    vi.mocked(useNewestThreads).mockReturnValue({ threads: [thread], loadFailed: false });
    show(<NewestThreads />);
    const link = screen.getByRole('link', { name: /Hello from a new reader/ });
    expect(link).toHaveAttribute('href', '/forums/introductions/12');
    expect(link).toHaveTextContent('Introductions · inkwolf');
    // No reply yet: nothing about replies.
    expect(link).not.toHaveTextContent('repl');
  });

  it('says there are no conversations yet when there are none', () => {
    vi.mocked(useNewestThreads).mockReturnValue({ threads: [], loadFailed: false });
    show(<NewestThreads />);
    expect(screen.getByText('No conversations yet.')).toBeVisible();
  });
});
