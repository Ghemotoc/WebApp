/**
 * usePickedGuides: the guides staff picked for one place in the app, as rows with their address
 * (story GUIDES-5; HUBMATCH-4).
 *
 * Who calls it: HubToolsGuides (Home's "Tools for the next chapter", three guides) and
 * HubGuideRows (the Writers' hub's "Writing guides", four guides). What it calls: useGuides (the
 * live guides in the visitor's language, English while a translation is missing) and
 * pickedGuides; the addresses go through useWebsiteLink, so they carry the country and language.
 */
import { useWebsiteLink } from '@/features/website/hooks/useWebsitePlace';
import type { GuidePickPlace } from '@/schemas/guides';

import { pickedGuides } from '../lib/arrangeGuides';
import { guidePath, guidesHomePath } from '../lib/guideAddresses';

import { useGuides } from './useGuides';

/** One picked guide, ready to draw. */
export interface PickedGuide {
  key: string;
  title: string;
  /** The card line staff wrote. */
  summary: string;
  minutes: number;
  href: string;
  /** The language it is written in, when it differs from the page's. */
  languageCode: string;
}

/**
 * Reads the picks for one place.
 *
 * @param place - "home" or "hub"
 * @param count - how many at most
 * @returns the guides, the Guides home's address, and whether the read has answered
 */
export function usePickedGuides(place: GuidePickPlace, count: number) {
  const { guides, isLoaded, readFailed } = useGuides();
  const linkTo = useWebsiteLink();
  const picked: PickedGuide[] = pickedGuides(guides, place, count).map((guide) => ({
    key: guide.entryKey,
    title: guide.content.title,
    summary: guide.content.summary,
    minutes: guide.content.minutes,
    href: linkTo(guidePath(guide.content.area, guide.entryKey)),
    languageCode: guide.languageCode,
  }));
  return { guides: picked, guidesHome: linkTo(guidesHomePath), isLoaded: isLoaded || readFailed };
}
