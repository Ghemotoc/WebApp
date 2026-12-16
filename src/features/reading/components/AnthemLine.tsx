/**
 * AnthemLine: "Official national anthem of Romania" with the country's flag, under the author on
 * an official national anthem's story page, and the flag's credit (story ANTHEM-FLAGS-1; Robert's
 * thread, 16 Dec 2026, board B24).
 *
 * The flag is our own copy (public/flags), 24 px wide in its own shape, with 2 px corners and the
 * flag hairline; it is decoration, because the words name the country. The credit names the
 * flag's Wikimedia Commons page and its licence, as the files' licences ask.
 * Regional, town and historic anthems, and a country we hold no flag for, show nothing
 * (story_classic_author() sends anthem_flag only for an official national anthem).
 * Who shows it: StoryHero, under WriterRow. What it calls: useAnthemFlagCredit, countryName.
 */
import { useTranslation } from 'react-i18next';

import { countryName } from '@/features/discovery/lib/countryNames';

import { anthemFlagAddress, anthemFlagRatio, hasAnthemFlag } from '@/lib/anthemFlags';

import type { StoryPageData } from '../api/storyPage';
import { useAnthemFlagCredit } from '../hooks/useAnthemFlagCredit';

/**
 * Renders the line and the credit.
 *
 * @param props.story - the story page's data
 * @returns the two lines, or nothing for any story that isn't an official national anthem
 */
export function AnthemLine({ story }: { story: StoryPageData }) {
  const { t, i18n } = useTranslation('reading');
  const code = story.writer.classicAuthor?.anthemFlag ?? null;
  const credit = useAnthemFlagCredit(hasAnthemFlag(code) ? code : null);
  if (!hasAnthemFlag(code)) return null;
  const ratio = anthemFlagRatio(code);
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 flex items-center gap-2 text-ink">
        <img
          src={anthemFlagAddress(code)}
          alt=""
          width={24}
          height={Math.round(24 / ratio)}
          className="anthem-line-flag"
        />
        {t('storyPage.anthemOf', { country: countryName(code, i18n.language) })}
      </p>
      {credit !== null && (
        <p className="m-0 type-meta text-ink-muted">
          {t('storyPage.anthemFlagCredit')}{' '}
          <a href={credit.source} rel="nofollow noopener" className="text-link underline">
            Wikimedia Commons
          </a>
          {', '}
          {credit.licenceUrl === null ? (
            credit.licence
          ) : (
            <a href={credit.licenceUrl} rel="nofollow noopener" className="text-link underline">
              {credit.licence}
            </a>
          )}
        </p>
      )}
    </div>
  );
}
