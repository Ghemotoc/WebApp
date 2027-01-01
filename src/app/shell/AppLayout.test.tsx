/**
 * Tests for the app shell (story S1-E1-03): skip link, top bar, page, footer and the theme
 * drop-down, drawn through the real route list. Bundle G4 SHELL adds the narrow-screen headers
 * (A and B) and the floating tab bar.
 */
import { fireEvent, render, screen, waitFor, within } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { createMemoryRouter, RouterProvider } from 'react-router';

import { AppProviders } from '@/app/AppProviders';
import { appRoutes } from '@/app/router';
import { brand } from '@/config/brand';
import { useSession } from '@/features/auth/hooks/useSession';
import { replaceAppearance } from '@/features/theme/lib/appearanceStore';
import { createI18n } from '@/lib/i18n';
import { THEME_STORAGE_KEY } from '@/lib/theme';

vi.mock('@/features/auth/hooks/useSession', () => ({ useSession: vi.fn() }));

/** Signs a member in for the test (the top bar shows Library, Together and search only to members). */
function signIn() {
  vi.mocked(useSession).mockReturnValue({ userId: 'member-1', isKnown: true });
}

beforeEach(() => {
  // A visitor by default: nobody is signed in.
  vi.mocked(useSession).mockReturnValue({ userId: null, isKnown: true });
});

/** Draws the app at an address (home by default) in English. */
function renderApp(address = '/') {
  const router = createMemoryRouter(appRoutes, { initialEntries: [address] });
  render(
    <AppProviders i18n={createI18n('en')}>
      <RouterProvider router={router} />
    </AppProviders>,
  );
  return router;
}

/** The test setup's matchMedia stand-in, kept so each test can put it back. */
const wideMatchMedia = window.matchMedia;

/** Makes the window narrower than 1024 px: the narrow-screen query matches, the others don't. */
function useNarrowWindow() {
  window.matchMedia = (query: string) => ({
    ...wideMatchMedia(query),
    matches: query.includes('max-width: 1023.98px'),
  });
}

afterEach(() => {
  window.matchMedia = wideMatchMedia;
  // The appearance store lives for the whole page, so each test starts again from the defaults.
  replaceAppearance({
    mode: 'device',
    look: 'lilac',
    isLessMotionOn: false,
    isHighContrastOn: false,
  });
  window.localStorage.clear();
  delete document.documentElement.dataset.theme;
  delete document.documentElement.dataset.look;
});

describe('the app shell', () => {
  it('starts with a "Skip to content" link that jumps to the main landmark', () => {
    renderApp();

    expect(screen.getByRole('link', { name: 'Skip to content' })).toHaveAttribute('href', '#main');
    expect(screen.getByRole('main')).toHaveAttribute('id', 'main');
  });

  it('links home from the name in the top bar and from the emblem in the footer', () => {
    renderApp();

    // Two brand links since 24 Nov 2026: the top bar's and the one at the top of the footer.
    const brandLinks = screen.getAllByRole('link', { name: `${brand.productName}, Home` });
    expect(brandLinks).toHaveLength(2);
    for (const brandLink of brandLinks) expect(brandLink).toHaveAttribute('href', '/');
  });

  it('shows the cat without the name in the footer', () => {
    renderApp();

    // Robert, 1 Jan 2027 (S1-E20-24): the emblem, not the name. The link keeps its name for a
    // screen reader, so the picture itself is decorative.
    const footerLink = within(screen.getByRole('contentinfo')).getByRole('link', {
      name: `${brand.productName}, Home`,
    });
    expect(footerLink).toHaveTextContent(/^$/);
    expect(footerLink.querySelector('[data-brand-emblem="footer"]')).toHaveAttribute(
      'aria-hidden',
      'true',
    );
  });

  it('names no company in the footer: no "An app by" line and no company link', () => {
    renderApp();

    // Robert, 27 Nov 2026: every mention of the company was taken out of the site.
    expect(screen.queryByText(/An app by/)).toBeNull();
    expect(screen.queryByRole('link', { name: brand.companyName })).toBeNull();
  });

  it("switches to night from the footer's Night button and remembers it on this device", () => {
    renderApp();

    fireEvent.click(screen.getByRole('button', { name: 'Night' }));

    expect(document.documentElement.dataset.theme).toBe('night');
    expect(window.localStorage.getItem(THEME_STORAGE_KEY)).toBe('night');
    // At night the button names the other mode (Robert, 23 Nov 2026), and a press goes back.
    fireEvent.click(screen.getByRole('button', { name: 'Day' }));
    expect(document.documentElement.dataset.theme).toBe('light');
    expect(screen.getByRole('button', { name: 'Night' })).not.toHaveAttribute('aria-pressed');
  });

  it('follows the device by default (light in this test, whose device is not in dark mode)', () => {
    renderApp();

    expect(screen.getByRole('button', { name: 'Night' })).toBeInTheDocument();
    expect(document.documentElement.dataset.theme).toBe('light');
  });

  it("shows the new look's four footer columns: Read, Write, the site's name and Legal (NEWLOOK-2)", () => {
    renderApp();

    const footer = screen.getByRole('contentinfo');
    for (const name of ['Read', 'Write', brand.productName, 'Legal']) {
      expect(within(footer).getByRole('navigation', { name })).toBeInTheDocument();
    }
    expect(within(footer).getByRole('link', { name: 'Report a problem' })).toHaveAttribute(
      'href',
      '/report',
    );
    // Cookies (board A02) opens the privacy notice's cookies section; there is no page of its own.
    expect(within(footer).getByRole('link', { name: 'Cookies' })).toHaveAttribute(
      'href',
      '/legal/privacy#section-7',
    );
    expect(within(footer).getByRole('link', { name: 'Accessibility' })).toHaveAttribute(
      'href',
      '/legal/accessibility',
    );
    // The footer's Language button opens a menu; no badge shows while no store link is set.
    expect(within(footer).getByRole('button', { name: 'Language' })).toHaveAttribute(
      'aria-haspopup',
      'menu',
    );
    expect(within(footer).queryByRole('img', { name: /App Store|Google Play/ })).toBeNull();
  });

  it('opens the writing prompts in the language of the page on screen (S1-E18-54)', () => {
    renderApp('/ro/discover');

    const promptLinks = within(screen.getByRole('contentinfo'))
      .getAllByRole('link')
      .map((link) => link.getAttribute('href'))
      .filter((href) => href?.endsWith('/prompts'));
    expect(promptLinks).toEqual(['/ro/prompts']);
  });
});

describe('the shell on a wide window (NEWLOOK-2, boards A01 and A02)', () => {
  it('gives a member Search as a word, and the language only in the footer', () => {
    signIn();
    renderApp('/discover');

    const banner = screen.getByRole('banner');
    expect(within(banner).getByRole('link', { name: 'Search' })).toHaveAttribute('href', '/search');
    expect(within(banner).queryByRole('button', { name: /^Language/ })).toBeNull();
    expect(within(banner).queryByRole('link', { name: 'Log in' })).toBeNull();
    // No tab bar on a wide window: the only "Main" navigation is the top bar's.
    expect(screen.getAllByRole('navigation', { name: 'Main' })).toHaveLength(1);
  });

  it('lists Home, Read, Library, Write and Together for a member, the page on screen marked', () => {
    signIn();
    renderApp('/discover');

    const topBar = screen.getByRole('navigation', { name: 'Main' });
    const names = within(topBar)
      .getAllByRole('link')
      .map((link) => link.textContent);
    expect(names).toEqual(['Home', 'Read', 'Library', 'Write', 'Together']);
    expect(within(topBar).getByRole('link', { name: 'Home' })).toHaveAttribute('href', '/');
    expect(within(topBar).getByRole('link', { name: 'Write' })).toHaveAttribute('href', '/write');
    expect(within(topBar).getByRole('link', { name: 'Read' })).toHaveAttribute(
      'aria-current',
      'page',
    );
  });

  it('gives a visitor four menus, Help, Search, the language, Log in and Join free', () => {
    renderApp('/discover');

    const topBar = screen.getByRole('navigation', { name: 'Main' });
    const menus = within(topBar)
      .getAllByRole('button')
      .map((button) => button.textContent);
    expect(menus).toEqual(['Read', 'Write', 'Together', 'Classes']);
    expect(within(topBar).getByRole('link', { name: 'Help' })).toHaveAttribute('href', '/help');
    const banner = screen.getByRole('banner');
    expect(within(banner).getByRole('link', { name: 'Search' })).toHaveAttribute('href', '/search');
    expect(
      within(banner).getByRole('button', { name: 'Language: English, EN' }),
    ).toBeInTheDocument();
    expect(within(banner).getByRole('link', { name: 'Log in' })).toHaveAttribute(
      'href',
      '/sign-in',
    );
    expect(within(banner).getByRole('link', { name: 'Join free' })).toHaveAttribute(
      'href',
      '/sign-up',
    );
  });

  it("opens a visitor's Classes menu with Join a class", () => {
    renderApp('/discover');

    fireEvent.click(screen.getByRole('button', { name: 'Classes' }));

    expect(screen.getByRole('menuitem', { name: 'Join a class' })).toHaveAttribute(
      'href',
      '/class',
    );
  });

  it("opens each visitor menu's landing page first (LANDING-CTA)", () => {
    renderApp('/discover');

    const landingPages = [
      { menu: 'Read', link: 'About reading', href: '/c/read' },
      { menu: 'Write', link: 'About writing', href: '/c/write' },
      { menu: 'Together', link: 'About the community', href: '/c/together' },
      { menu: 'Classes', link: 'For teachers', href: '/c/teachers' },
    ];
    for (const landingPage of landingPages) {
      fireEvent.click(screen.getByRole('button', { name: landingPage.menu }));
      const [firstItem] = screen.getAllByRole('menuitem');
      if (firstItem === undefined) throw new Error(`The ${landingPage.menu} menu has no links`);
      expect(firstItem).toHaveAccessibleName(landingPage.link);
      expect(firstItem).toHaveAttribute('href', landingPage.href);
      fireEvent.keyDown(firstItem, { key: 'Escape' });
    }
  });
});

describe('the shell on a narrow window (bundle G4 SHELL)', () => {
  it('gives a browsing page header B and the floating tab bar, with the current tab marked', () => {
    signIn();
    useNarrowWindow();
    renderApp('/discover');

    // The header's brand link and the footer's both open Home at "/" (user story 1.1).
    const brandLinks = screen.getAllByRole('link', { name: `${brand.productName}, Home` });
    expect(brandLinks.length).toBeGreaterThan(0);
    for (const brandLink of brandLinks) expect(brandLink).toHaveAttribute('href', '/');
    const tabBar = screen.getByRole('navigation', { name: 'Main' });
    const readTab = within(tabBar).getByRole('link', { name: 'Read' });
    expect(readTab).toHaveAttribute('aria-current', 'page');
    // The current tab shows the 2 px thread line under its label, and no other tab does (CALM-2).
    expect(readTab.querySelector('[data-current-line]')).not.toBeNull();
    expect(
      within(tabBar).getByRole('link', { name: 'Together' }).querySelector('[data-current-line]'),
    ).toBeNull();
    expect(within(tabBar).getByRole('link', { name: 'Write' })).toHaveAttribute('href', '/write');
    expect(within(tabBar).getByRole('link', { name: 'Search' })).toHaveAttribute('href', '/search');
    // The website top bar and its search pill are not drawn as well.
    expect(screen.queryByRole('search', { name: 'Search' })).not.toBeInTheDocument();
  });

  it('gives a place where a person reads header A: Back and a title, and no tab bar', () => {
    useNarrowWindow();
    renderApp('/s/rivers/2');

    expect(screen.getByRole('button', { name: 'Back' })).toBeInTheDocument();
    expect(screen.getByText('Reading', { selector: 'header p' })).toBeInTheDocument();
    expect(screen.queryByRole('navigation', { name: 'Main' })).not.toBeInTheDocument();
  });

  it('gives the log-in page the logo alone: no Back, no second "Log in" and no tab bar', () => {
    useNarrowWindow();
    renderApp('/sign-in');

    const banner = screen.getByRole('banner');
    expect(
      within(banner).getByRole('link', { name: `${brand.productName}, Home` }),
    ).toHaveAttribute('href', '/');
    expect(within(banner).queryByText('Log in')).not.toBeInTheDocument();
    expect(screen.queryByRole('button', { name: 'Back' })).not.toBeInTheDocument();
    expect(screen.queryByRole('navigation', { name: 'Main' })).not.toBeInTheDocument();
  });

  it('sends Back to the parent page when the person arrived straight from a link', async () => {
    useNarrowWindow();
    const router = renderApp('/s/rivers/2');

    fireEvent.click(screen.getByRole('button', { name: 'Back' }));

    // The story page is a lazy route, so the router changes the address only
    // once its code has loaded; on a busy CI runner that can take longer than
    // waitFor's one-second default (it failed at 1,080 ms on PR #932).
    await waitFor(() => expect(router.state.location.pathname).toBe('/s/rivers'), {
      timeout: 5000,
    });
  });
});
