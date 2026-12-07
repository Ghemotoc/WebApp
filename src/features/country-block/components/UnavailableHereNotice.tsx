/**
 * UnavailableHereNotice: "Sorry, this book isn't available in your country", for a story hidden
 * in the reader's country (bundle COUNTRY-1; board B11, Robert, 21 Nov 2026; the words are
 * Robert's of 27 Nov 2026, 22:21 UTC, COUNTRY-2, as the book page now stays in search engines).
 *
 * As the new look's board B11 draws it (NEWLOOK-5b, MessagePage): the globe in a lilac round, the
 * page title, one line pointing to search and the home page, the main action to the home page and
 * the quiet one to search, all centred. No reason is given and nothing about the
 * story is shown (board D07: readers "aren't told why").
 * Who uses it: StoryPage and ChapterReaderPage, when useUnavailableHere says so.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { MessagePage } from '@/components/ui/MessagePage';

/**
 * Renders the notice and the page's title.
 *
 * @returns the notice
 */
export function UnavailableHereNotice() {
  const { t } = useTranslation('reading');
  return (
    <>
      <title>{t('unavailableHere.title')}</title>
      {/* Board B11 (NEWLOOK-5b): the one-message page with the globe in its lilac round. */}
      <MessagePage
        icon={<ActionIcon name="globe" size={32} />}
        title={t('unavailableHere.title')}
        lead={t('unavailableHere.body')}
      >
        <Link to="/" className={buttonClassName({ variant: 'primary', size: 'md' })}>
          {t('unavailableHere.goHome')}
        </Link>
        <Link to="/search" className={buttonClassName({ variant: 'secondary', size: 'md' })}>
          {t('unavailableHere.search')}
        </Link>
      </MessagePage>
    </>
  );
}
