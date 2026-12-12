/**
 * Tests for PageScrollRestoration (BUGS, Robert, 12 Dec 2026: pages open at their top).
 * Proves: a new page scrolls the window to the top, Back leaves the browser's own place alone,
 * and an address with a #part is left for the browser to jump to.
 * Who runs it: `npm test` (Vitest).
 */
import { act, render } from '@testing-library/react';
import { createMemoryRouter, Outlet, RouterProvider } from 'react-router';
import { afterEach, describe, expect, it, vi } from 'vitest';

import { PageScrollRestoration } from './PageScrollRestoration';

/** A router with two pages under a frame that holds PageScrollRestoration. */
function drawPages() {
  const frame = (
    <>
      <PageScrollRestoration />
      <Outlet />
    </>
  );
  const router = createMemoryRouter(
    [
      {
        path: '/',
        element: frame,
        children: [
          { index: true, element: <p>Home</p> },
          { path: 'discover', element: <p>Discover</p> },
        ],
      },
    ],
    { initialEntries: ['/'] },
  );
  render(<RouterProvider router={router} />);
  return router;
}

afterEach(() => vi.restoreAllMocks());

describe('PageScrollRestoration', () => {
  it('scrolls to the top when a new page opens, but not on Back', async () => {
    const scrollSpy = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    const router = drawPages();
    scrollSpy.mockClear();
    await act(() => router.navigate('/discover'));
    expect(scrollSpy).toHaveBeenCalledWith({ top: 0, left: 0, behavior: 'instant' });

    scrollSpy.mockClear();
    await act(() => router.navigate(-1));
    expect(scrollSpy).not.toHaveBeenCalled();
  });

  it('leaves an address with a #part to the browser', async () => {
    const scrollSpy = vi.spyOn(window, 'scrollTo').mockImplementation(() => undefined);
    const router = drawPages();
    scrollSpy.mockClear();
    await act(() => router.navigate('/discover#comments'));
    expect(scrollSpy).not.toHaveBeenCalled();
  });
});
