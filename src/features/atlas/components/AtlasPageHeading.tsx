/**
 * AtlasPageHeading: the head of a Story Atlas page's paper (bundle G10 ATLAS, part a; redrawn in
 * NEWLOOK-8a as boards E21 to E34 draw it, the kit's .athead): the page's name as its h1
 * (Literata 34/38), "Only the writer sees the plan, until an area is shared with readers." under
 * it in the meta type, and the page's main button at the right (Characters' "New character",
 * board E22; Relationships' "Add a relationship", board E25). Under 1024 px the button wraps
 * under the words. The story's title already shows in the breadcrumb and the story picker, so
 * the heading names the section, not the story.
 *
 * Who uses it: the Story Atlas pages (StoryAtlasPage's AtAGlance, CharactersPage, ConnectionsPage,
 * BiblePage, StorylinePage, IdeasPage, MarketingPage and AtlasSearchPage).
 * What it calls: nothing.
 */
import type { ReactNode } from 'react';

import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Renders the head.
 *
 * @param props.title - the page's name ("At a glance", "Characters")
 * @param props.action - the page's main button, drawn at the right, or nothing
 * @param props.note - the line under the title; left out, the plan's private note
 * @returns the h1, the line under it and the action
 */
export function AtlasPageHeading({
  title,
  action,
  note,
}: {
  title: string;
  action?: ReactNode;
  note?: ReactNode;
}) {
  const { t } = useAtlasTranslation();
  return (
    <header className="flex flex-wrap items-start gap-x-6 gap-y-4">
      <div className="flex min-w-0 flex-1 basis-80 flex-col gap-2">
        <h1 className="m-0 type-title break-words text-ink-heading">{title}</h1>
        <p className="m-0 type-meta">{note ?? t('privateNote')}</p>
      </div>
      {action !== undefined && <div className="flex flex-wrap items-center gap-3">{action}</div>}
    </header>
  );
}
