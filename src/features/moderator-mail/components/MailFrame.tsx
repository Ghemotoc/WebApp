/**
 * MailFrame: the frame of the member's moderator mail pages since NEWLOOK-12b (boards J22, J23
 * and J24): Settings' frame with Privacy and safety open, because moderator mail belongs to that
 * group, and the trail "Settings / Privacy and safety / Moderator mail / …".
 *
 * Who uses it: MyMailPage, NewMailPage and MailThreadPage.
 * What it calls: SettingsSubPage (features/account) and MailBreadcrumb.
 */
import type { ReactNode } from 'react';

import { SettingsSubPage } from '@/features/account/components/SettingsSubPage';

import { MailBreadcrumb } from './MailBreadcrumb';

/** What the frame needs. */
export interface MailFrameProps {
  /** The browser tab's title. */
  documentTitle: string;
  /** The page below the list ("Write to the moderators", "M-000231"); left out on the list. */
  current?: string;
  children: ReactNode;
}

/**
 * Renders the frame.
 *
 * @returns the page with its two columns
 */
export function MailFrame({ documentTitle, current, children }: MailFrameProps) {
  return (
    <SettingsSubPage
      documentTitle={documentTitle}
      open="privacy"
      trail={<MailBreadcrumb current={current} />}
    >
      {children}
    </SettingsSubPage>
  );
}
