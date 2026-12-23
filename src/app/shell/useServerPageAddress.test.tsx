/**
 * Tests for useServerPageAddress (story S1-E14-19): the canonical link follows the reader to the
 * same page in another language, and to no other page.
 */
import { act, render } from '@testing-library/react';
import { createMemoryRouter, RouterProvider } from 'react-router';
import { afterEach, beforeEach, describe, expect, it } from 'vitest';

import { useServerPageAddress } from './useServerPageAddress';

/** A screen that only runs the hook. */
function Screen() {
  useServerPageAddress();
  return null;
}

const site = 'https://example.test';

/** The tags the server writes for the English privacy notice. */
const serverTags = [
  `<link rel="canonical" href="${site}/legal/privacy">`,
  `<link rel="alternate" hreflang="en" href="${site}/legal/privacy">`,
  `<link rel="alternate" hreflang="ro" href="${site}/ro/legal/privacy">`,
  `<link rel="alternate" hreflang="x-default" href="${site}/legal/privacy">`,
  `<meta property="og:url" content="${site}/legal/privacy">`,
].join('');

/** The canonical address and the shared address the page's head names now. */
function addresses() {
  return {
    canonical: document.head.querySelector('link[rel="canonical"]')?.getAttribute('href'),
    shared: document.head.querySelector('meta[property="og:url"]')?.getAttribute('content'),
  };
}

/** Opens the app at the English privacy notice, then moves it to another address. */
async function openThenMoveTo(address: string) {
  const router = createMemoryRouter([{ path: '*', element: <Screen /> }], {
    initialEntries: ['/legal/privacy'],
  });
  render(<RouterProvider router={router} />);
  await act(() => router.navigate(address, { replace: true }));
  return router;
}

describe('useServerPageAddress', () => {
  beforeEach(() => {
    document.head.innerHTML = serverTags;
  });
  afterEach(() => {
    document.head.innerHTML = '';
  });

  it('names the Romanian page when a Romanian browser is sent there, and the English one on the way back', async () => {
    const router = await openThenMoveTo('/ro/legal/privacy');
    const romanian = `${site}/ro/legal/privacy`;
    expect(addresses()).toEqual({ canonical: romanian, shared: romanian });
    await act(() => router.navigate('/legal/privacy'));
    const english = `${site}/legal/privacy`;
    expect(addresses()).toEqual({ canonical: english, shared: english });
  });

  it('leaves the address alone on any other page', async () => {
    await openThenMoveTo('/ro/legal/terms');
    expect(addresses().canonical).toBe(`${site}/legal/privacy`);
  });

  it('does nothing on a page without a canonical link', async () => {
    document.head.innerHTML = '';
    await openThenMoveTo('/ro/legal/privacy');
    expect(addresses().canonical).toBeUndefined();
  });
});
