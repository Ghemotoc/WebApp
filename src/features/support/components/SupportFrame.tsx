/**
 * SupportFrame: the frame of the member's support pages since NEWLOOK-12b (boards J15, J20 and
 * J21): Settings' frame with Account open, because support requests belong to that group, and the
 * trail "Settings / Account / Support requests / …".
 *
 * Who uses it: MySupportPage, NewSupportRequestPage and MySupportTicketPage.
 * What it calls: SettingsSubPage (features/account) and SupportBreadcrumb.
 */
import type { ReactNode } from 'react';

import { SettingsSubPage } from '@/features/account/components/SettingsSubPage';

import { SupportBreadcrumb } from './SupportBreadcrumb';

/** What the frame needs. */
export interface SupportFrameProps {
  /** The browser tab's title. */
  documentTitle: string;
  /** The page below the list ("Ask for help", "Request 2041"); left out on the list itself. */
  current?: string;
  children: ReactNode;
}

/**
 * Renders the frame.
 *
 * @returns the page with its two columns
 */
export function SupportFrame({ documentTitle, current, children }: SupportFrameProps) {
  return (
    <SettingsSubPage
      documentTitle={documentTitle}
      open="account"
      trail={<SupportBreadcrumb current={current} />}
    >
      {children}
    </SettingsSubPage>
  );
}
