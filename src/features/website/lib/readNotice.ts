/**
 * readNotice: one stored notice, checked without a library (S1-E11-10, S1-E1-29).
 *
 * Who uses it: NoticeStrip, through useWebsiteContent(), on every page. The same shape as
 * noticeContentSchema in src/schemas/websiteContent.ts, which the staff editor uses;
 * readNotice.test.ts compares the two. Every page loads the strip, so its check stays free of zod
 * (src/lib/plainChecks.ts says why).
 */
import { hasFields, isOneOf, isText, isTextOrNull } from '@/lib/plainChecks';
import type {
  NoticeAudience,
  NoticeContent,
  NoticePlace,
  NoticeType,
} from '@/schemas/websiteContent';

import type { ContentCheck } from '../hooks/useWebsiteContent';

const noticeTypes: readonly NoticeType[] = ['news', 'contest', 'important'];
const noticePlaces: readonly NoticePlace[] = ['all', 'home'];
const noticeAudiences: readonly NoticeAudience[] = ['everyone', 'members'];

/**
 * Says whether a value holds only texts, one per language code.
 *
 * @param value - the notice's "texts"
 * @returns true when every field is a text
 */
function hasOnlyTexts(value: unknown): value is Record<string, string> {
  return hasFields(value) && Object.values(value).every(isText);
}

/**
 * Reads one stored notice.
 *
 * @param stored - the entry's content as the database gives it
 * @returns the notice, or null when it doesn't fit
 */
function noticeFrom(stored: unknown): NoticeContent | null {
  if (!hasFields(stored)) return null;
  // A notice without a link has none; one written before NOTICE-1 is for everyone.
  const { texts, link = null, noticeType, showOn, audience = 'everyone' } = stored;
  if (!hasOnlyTexts(texts) || !isTextOrNull(link)) return null;
  if (!isOneOf(noticeTypes, noticeType) || !isOneOf(noticePlaces, showOn)) return null;
  if (!isOneOf(noticeAudiences, audience)) return null;
  return { texts, link, noticeType, showOn, audience };
}

/** The notice's check, in the form useWebsiteContent() takes. */
export const noticeCheck: ContentCheck<NoticeContent> = {
  safeParse: (stored) => {
    const notice = noticeFrom(stored);
    return notice === null ? { success: false } : { success: true, data: notice };
  },
};
