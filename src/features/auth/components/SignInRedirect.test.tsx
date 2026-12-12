/**
 * Unit tests for SignInRedirect (join page fixes, Robert, 12 Dec 2026).
 *
 * Who runs it: `npm test`.
 * What it proves: a visitor who opens a members-only page lands on the log-in page with that page
 * (path, query and #part) as the place to come back to, and the log-in address is built safely.
 */
import { render, screen } from '@testing-library/react';
import { MemoryRouter, Route, Routes, useLocation } from 'react-router';
import { describe, expect, it } from 'vitest';

import { SignInRedirect } from './SignInRedirect';
import { pathAfterSignIn, signInPathFor } from '@/features/auth/lib/nextPath';

/** Stands in for the log-in page: shows the address it was opened at. */
function SignInStandIn() {
  const location = useLocation();
  return <p data-testid="sign-in-address">{`${location.pathname}${location.search}`}</p>;
}

/**
 * Opens an address whose page is SignInRedirect.
 *
 * @param address - the members-only address the visitor opened
 */
function openMembersOnly(address: string) {
  render(
    <MemoryRouter initialEntries={[address]}>
      <Routes>
        <Route path="/sign-in" element={<SignInStandIn />} />
        <Route path="*" element={<SignInRedirect />} />
      </Routes>
    </MemoryRouter>,
  );
}

describe('SignInRedirect', () => {
  it('sends a visitor on /write/new to log in, coming back to /write/new', () => {
    openMembersOnly('/write/new');
    expect(screen.getByTestId('sign-in-address')).toHaveTextContent('/sign-in?next=%2Fwrite%2Fnew');
  });

  it('keeps the query and the #part of the page to come back to', () => {
    openMembersOnly('/settings?tab=plan#profile');
    expect(screen.getByTestId('sign-in-address')).toHaveTextContent(
      '/sign-in?next=%2Fsettings%3Ftab%3Dplan%23profile',
    );
  });
});

describe('signInPathFor', () => {
  it('builds an address the log-in page reads back to the same page', () => {
    const address = new URL(signInPathFor('/write/s/my-story/c/abc?x=1'), 'https://site.test');
    expect(pathAfterSignIn(address.searchParams.get('next'))).toBe('/write/s/my-story/c/abc?x=1');
  });
});
