/**
 * Tests for LandingJoinButton (BOOKS-A10; LANDING-CTA's direct button): a visitor goes to Sign up
 * with the link remembered, unless the hero's button opens its link directly; a member always
 * goes to the link.
 * Calls: LandingJoinButton through renderWithProviders, with useSession mocked.
 */
import { screen } from '@testing-library/react';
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

describe('LandingJoinButton', () => {
  it('sends a visitor to Sign up first, with the link remembered', () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    renderWithProviders(
      <LandingJoinButton hero={heroWith(false)} language="en" hasEnded={false} />,
      'en',
    );
    expect(screen.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/sign-up?next=%2Fdiscover',
    );
  });

  it('opens the link straight away for a visitor when the button is direct', () => {
    vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
    renderWithProviders(
      <LandingJoinButton hero={heroWith(true)} language="en" hasEnded={false} />,
      'en',
    );
    expect(screen.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/discover',
    );
  });

  it('opens the link for a member', () => {
    vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
    renderWithProviders(
      <LandingJoinButton hero={heroWith(false)} language="en" hasEnded={false} />,
      'en',
    );
    expect(screen.getByRole('link', { name: 'Start reading' })).toHaveAttribute(
      'href',
      '/discover',
    );
  });
});
