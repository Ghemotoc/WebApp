/**
 * SettingsSubPage: the frame of a page that belongs to a Settings group but has an address of its
 * own (NEWLOOK-12b: support requests under Account, boards J15, J20 and J21; moderator mail under
 * Privacy and safety, boards J22, J23 and J24). Settings' two columns, with "Settings" and the menu
 * at the side (the page's group open) and, beside them, the page's trail, then its title row and
 * content.
 *
 * Who uses it: SupportFrame (features/support) and MailFrame (features/moderator-mail).
 * What it calls: PageContainer, SettingsColumns and SettingsSideMenu.
 */
import type { ReactNode } from 'react';

import { PageContainer } from '@/components/ui/PageContainer';
import { SettingsColumns } from '@/components/ui/SettingsColumns';

import type { SettingsGroupKey } from '../lib/settingsGroups';

import { SettingsSideMenu } from './SettingsSideMenu';

/** What the frame needs. */
export interface SettingsSubPageProps {
  /** The browser tab's title. */
  documentTitle: string;
  /** The Settings group the page belongs to; its name is marked open in the side menu. */
  open: SettingsGroupKey;
  /** The breadcrumb at the top of the main column. */
  trail: ReactNode;
  children: ReactNode;
}

/**
 * Renders the frame.
 *
 * @returns the page with its two columns
 */
export function SettingsSubPage({ documentTitle, open, trail, children }: SettingsSubPageProps) {
  return (
    <PageContainer className="tmc-rise relative pt-12 pb-6">
      <title>{documentTitle}</title>
      <SettingsColumns side={<SettingsSideMenu open={open} />}>
        <div className="flex min-w-0 flex-col gap-6">
          {trail}
          {children}
        </div>
      </SettingsColumns>
    </PageContainer>
  );
}
