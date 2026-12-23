/**
 * Test for the list of pages that live at a plain address (S1-E1-13): the server forwards
 * "/ro/search" to "/search" from this list (src/lib/plainPageStarts.ts), so it must name the
 * same pages as the router. It sits here because the router is app code.
 */
import type { RouteObject } from 'react-router';
import { describe, expect, it } from 'vitest';

import { plainPageStarts } from '@/lib/plainPageStarts';
import { placeOfPath } from '@/lib/websitePlace';

import { appRoutes } from './router';

/**
 * The paths of a route and of everything under it.
 *
 * @param routes - the router's routes
 * @returns every absolute path, such as "/legal/terms"
 */
function pathsOf(routes: RouteObject[]): string[] {
  return routes.flatMap((route) => [
    ...(route.path?.startsWith('/') === true ? [route.path] : []),
    ...pathsOf(route.children ?? []),
  ]);
}

describe('the list of plain pages', () => {
  it('names every app page the router knows, and nothing else', () => {
    // The website's own pages have an address in each language, so they are not in the list.
    const websiteStarts = ['', 'help', 'guides', 'c'];
    const routerStarts = pathsOf(appRoutes)
      .filter((path) => placeOfPath(path) === null)
      .map((path) => path.split('/')[1] ?? '')
      .filter((start) => !websiteStarts.includes(start) && !start.startsWith(':'));
    expect([...plainPageStarts].sort()).toEqual([...new Set(routerStarts)].sort());
  });
});
