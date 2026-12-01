/**
 * useRememberStaffRecord: tells the database which record page a staff member opened, so it can
 * keep their last 8 under Recent (story S1-E11-42, criteria 3 and 4).
 *
 * Who calls it: components/StaffSideMenu.tsx, which is on every staff page, so no record page
 * needs code of its own. It reads only the address: the record's kind and ID, never its content.
 * What it calls: api/staffPreferences.ts (recordFromAddress, rememberStaffRecord).
 */
import { useEffect } from 'react';
import { useLocation } from 'react-router';

import { recordFromAddress, rememberStaffRecord } from '../api/staffPreferences';

import { requireStaffClient } from './requireStaffClient';

/** Remembers the record page being shown, once per address. */
export function useRememberStaffRecord(): void {
  const { pathname } = useLocation();
  useEffect(() => {
    // Step 1: only a record page counts (one account, case, story, ticket, request or thread).
    const record = recordFromAddress(pathname);
    if (record === null) return;
    // Step 2: keep it; a failure only means Recent misses this one, so it is reported in the
    // console for developers and never interrupts the page.
    void (async () => {
      try {
        await rememberStaffRecord(await requireStaffClient(), record);
      } catch (error) {
        console.warn('Could not keep this record under Recent.', error);
      }
    })();
  }, [pathname]);
}
