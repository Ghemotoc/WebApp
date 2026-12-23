/**
 * Tests for LandingJoinButton (BOOKS-A10; LANDING-CTA's direct button): a visitor goes to Sign up
 * with the link remembered, unless the hero's button opens its link directly; a member always
 * goes to the link.
 * Calls: LandingJoinButton through renderWithProviders, with useSession mocked.
 */
import { screen } from '@testing-library/react';
import { MemoryRouter } from 'react-router';
import { describe, expect, it, vi } from 'vitest';

import { useSession } from '@/features/auth/hooks/useSession';
import type { LandingBlock } from '@/schemas/landingPages';
import { renderWithProviders } from '@/test/renderWithProviders';

import { LandingJoinButton } from './LandingJoinButton';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));

/**
 * A hero whose button goes to /discover.
 *
 * @param isDirect - whether the button opens its link for visitors too
 * @returns the hero block
 */
function heroWith(isDirect: boolean): LandingBlock {
  const words = { title: 'Read', button_label: 'Start reading' };
  return {
    id: 'hero',
    kind: 'hero',
    link: '/discover',
    button_direct: isDirect,
    en: words,
    ro: words,
  };
}

/**
 * Draws the button on a page at the given address.
 *
 * @param hero - the hero block
 * @param address - the page's address, English unless a test asks for another
 */
function drawButton(hero: LandingBlock, address = '/c/read') {
  const language = address.startsWith('/ro/') ? 'ro' : 'en';
  renderWithProviders(
    <MemoryRouter initialEntries={[address]}>
      <LandingJoinButton hero={hero} language={language} hasEnded={false} />
    </MemoryRouter>,
    language,
  );
}

describe('LandingJoinButton', () => {
  it('opens the Romanian page from the Romanian landing page', () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    drawButton(heroWith(true), '/ro/c/read');
    expect(screen.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/ro/discover',
    );
  });

  it('sends a visitor to Sign up first, with the link remembered', () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    drawButton(heroWith(false));
    expect(screen.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fdiscover',
    );
  });

  it('opens the link straight away for a visitor when the button is direct', () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    drawButton(heroWith(true));
    expect(screen.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/discover',
    );
  });

  it('opens the link for a member', () => {
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    drawButton(heroWith(false));
    expect(screen.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/discover',
    );
  });
});
