/**
 * SupportFrame: the frame of the member's support pages since NEWLOOK-12b (boards J15, J20 and
 * J21): Settings' two columns, with "Settings" and the menu at the side (Account open, because
 * support requests belong to that group) and, beside them, the trail "Settings / Account /
 * Support requests / …", then the page's own title row and content.
 *
 * Who uses it: MySupportPage, NewSupportRequestPage and MySupportTicketPage.
 * What it calls: PageContainer, SettingsColumns, SettingsSideMenu and SupportBreadcrumb.
 */
import type { ReactNode } from 'react';

import { PageContainer } from '@/components/ui/PageContainer';
import { SettingsColumns } from '@/components/ui/SettingsColumns';
import { SettingsSideMenu } from '@/features/account/components/SettingsSideMenu';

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
    <PageContainer className="tmc-rise relative pt-12 pb-6">
      <title>{documentTitle}</title>
      <SettingsColumns side={<SettingsSideMenu open="account" />}>
        <div className="flex min-w-0 flex-col gap-6">
          <SupportBreadcrumb current={current} />
          {children}
        </div>
      </SettingsColumns>
    </PageContainer>
  );
}
