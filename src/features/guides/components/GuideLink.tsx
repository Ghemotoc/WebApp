/**
 * GuideLink: a link to one writing guide that asks for the guide a moment early (story S1-E5-42).
 *
 * A page holds only the guides' cards, so an opened guide has to be read first. The read starts when
 * the pointer reaches the link, a finger touches it or the keyboard's focus lands on it, so the
 * guide is usually there when its page opens.
 * Who shows it: every list of guides on the Guides pages (GuideCard, GuidesStartHere,
 * GuidesNewThisMonth and GuideAreaPage). What it calls: useGuideAhead and WebsiteLink.
 */
import type { ComponentPropsWithoutRef } from 'react';

import { WebsiteLink } from '@/features/website/components/WebsiteLink';

import { useGuideAhead } from '../hooks/useGuide';
import type { GuideCardEntry } from '../lib/arrangeGuides';
import { guidePath } from '../lib/guideAddresses';

/** What the link needs: the guide it opens, and the website link's own props but its address. */
type GuideLinkProps = Omit<ComponentPropsWithoutRef<typeof WebsiteLink>, 'to'> & {
  guide: GuideCardEntry;
};

/**
 * Renders the link.
 *
 * @param props.guide - the guide it opens
 * @param props - the look, the language and what the link holds, from the list that shows it
 * @returns the link
 */
export function GuideLink({ guide, ...linkProps }: GuideLinkProps) {
  const askAhead = useGuideAhead(guide.entryKey);
  return (
    <WebsiteLink
      to={guidePath(guide.content.area, guide.entryKey)}
      onPointerEnter={askAhead}
      onFocus={askAhead}
      {...linkProps}
    />
  );
}
