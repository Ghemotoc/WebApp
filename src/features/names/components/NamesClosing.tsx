/**
 * NamesClosing: the last band of every names page, with the page's one main button, "Start a
 * story" (S1-E3-28). A visitor is asked to join only when they press it, as on the other pages.
 *
 * Who shows it: NamesPage and NamesListPage. What it calls: ClosingBand.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';
import { ClosingBand } from '@/features/website/components/landing/ClosingBand';

import { useNamesTranslation } from '../registerNamesTranslations';

/**
 * Renders the band.
 *
 * @returns the section
 */
export function NamesClosing() {
  const { t } = useNamesTranslation();
  const { t: tCommon } = useTranslation();
  return (
    <ClosingBand
      heading={t('closing.title')}
      line={<p className="m-0 type-lead text-on-card">{t('closing.body')}</p>}
      buttons={
        <Link to="/write/new" className={buttonClassName()}>
          {tCommon('nav.menu.startStory')}
        </Link>
      }
      picture="fluff"
      tintClass="bg-card-lilac"
    />
  );
}
