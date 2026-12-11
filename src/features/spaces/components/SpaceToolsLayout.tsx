/**
 * SpaceToolsLayout: the frame of a space's settings, members and moderation log pages, as boards
 * F10 to F12 of the website new look draw it (NEWLOOK-9b; replaces SpaceToolsHeader of BOOKS-7).
 *
 * The settings layout (SettingsColumns): a 260 px side column that stays in view from 1024 px,
 * with the breadcrumb (Together › Spaces › the space › the page), the page title in the display
 * style, a meta line saying who can use the page, the menu of the space's pages (SpaceSectionNav:
 * Threads, Settings, Members, Moderation log, each only for whoever may use it) and "How it
 * shows in lists" (SpaceListPreview); the page's boxes fill the main column.
 * Who shows it: SpaceSettingsPage, SpaceMembersPage and SpaceLogPage.
 * What it calls: SettingsColumns, SpaceBreadcrumb, SpaceSectionNav and SpaceListPreview.
 */
import type { ReactNode } from 'react';

import { SettingsColumns } from '@/components/ui/SettingsColumns';

import type { Space } from '../api/spaces';

import { SpaceBreadcrumb } from './SpaceBreadcrumb';
import { SpaceListPreview } from './SpaceListPreview';
import { SpaceSectionNav } from './SpaceSectionNav';

/** What the frame needs. */
export interface SpaceToolsLayoutProps {
  space: Space;
  /** The page's title. */
  title: string;
  /** The breadcrumb's last step ("Settings" for "Space settings"); the title when left out. */
  crumb?: string;
  /** The meta line under the title. */
  intro: ReactNode;
  /** The page's boxes. */
  children: ReactNode;
}

/**
 * Renders the two columns.
 *
 * @returns the side column and the page's boxes
 */
export function SpaceToolsLayout({ space, title, crumb, intro, children }: SpaceToolsLayoutProps) {
  const side = (
    <>
      <header className="flex flex-col gap-3">
        <SpaceBreadcrumb space={space} current={crumb ?? title} />
        <h1 className="m-0 type-display break-words text-ink-heading">{title}</h1>
        <p className="m-0 type-meta text-ink-muted">{intro}</p>
      </header>
      <SpaceSectionNav space={space} />
      <SpaceListPreview space={space} />
    </>
  );
  return <SettingsColumns side={side}>{children}</SettingsColumns>;
}
