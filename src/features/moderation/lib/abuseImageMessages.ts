/**
 * The two notices the uploader of a suspected child sexual abuse image reads, in their own
 * language: one about the picture, one about the account (stories ADMIN-2e2b and S1-E10-18).
 *
 * The words are interface text admins can change (S1-E11-18). They say the picture *may* show
 * someone under 18, that the account is closed and how to appeal; they never say that the police
 * were told (Nora, SAFETY, 22 Dec 2026). The database holds both back until the police report is
 * logged, or 24 hours at most.
 * Who calls it: RejectPictureForm, AbuseImageStep and EvidenceActions. What it calls: i18next.
 */
import type { i18n } from 'i18next';

import { brand } from '@/config/brand';

/** Both notices, ready to send. */
export interface AbuseImageMessages {
  pictureMessage: string;
  accountMessage: string;
}

/**
 * Writes the two notices.
 *
 * @param getFixedT - i18next's getFixedT, so the words are in the uploader's language
 * @param uploaderLocale - the uploader's language
 * @returns the notices
 */
export function abuseImageMessages(
  getFixedT: i18n['getFixedT'],
  uploaderLocale: string,
): AbuseImageMessages {
  const inUploaderLanguage = getFixedT(uploaderLocale, 'moderation');
  const link = `${brand.siteUrl}/legal/guidelines`;
  return {
    pictureMessage: inUploaderLanguage('pictures.rejectMessageMinor', { link }),
    accountMessage: inUploaderLanguage('pictures.closeAccountMessage', { link }),
  };
}
