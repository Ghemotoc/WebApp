/**
 * useRememberReadSource: remembers the kind of each page the reader opens, so a read can say
 * where it started (story PREMIUM-4; board D22, "Where reads come from").
 *
 * Who calls it: AppLayout (src/app/shell/AppLayout.tsx), which wraps every page.
 * What it calls: lib/readSource.ts. Only one of six words is kept, never the address.
 */
import { useEffect } from 'react';
import { useLocation } from 'react-router';

import { rememberReadPlace } from '../lib/readSource';

/** Remembers the page on screen whenever it changes. */
export function useRememberReadSource(): void {
  const { pathname } = useLocation();
  useEffect(() => {
    rememberReadPlace(pathname);
  }, [pathname]);
}
