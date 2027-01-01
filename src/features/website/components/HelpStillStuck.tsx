/**
 * HelpStillStuck: the "Still stuck?" box on the Help centre and beside a help page: the ways to
 * reach a person (G5b; a BoxCard since S1-E20-04, board R3-HelpRows).
 *
 * On the Help centre: the heading, "A person answers every request.", Ask for help with Contact us
 * and Report something as quiet buttons beside it, then a link to the community guidelines. Ask for
 * help is the one main button of the page, because the band above only holds the search. Beside a help page (board J26, `isCompact`): the heading, the line and a
 * quiet Ask for help only, because the article holds the page's main action. These are navigation
 * links, like the footer, so their words are interface text from the locale files rather than CMS
 * text.
 * Who shows it: HelpCentrePage and HelpPageView. What it calls: react-router's Link,
 * BoxCard, WebsiteLink (Contact us keeps the page's language) and buttonClassName.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { BoxCard } from '@/components/ui/BoxCard';
import { buttonClassName } from '@/components/ui/buttonStyles';

import { WebsiteLink } from './WebsiteLink';

/** What the box needs. */
export interface HelpStillStuckProps {
  /** True beside a help page: Ask for help only, as a quiet button. */
  isCompact?: boolean;
}

/**
 * The buttons of the full box: Ask for help first and main, then the two quiet ones.
 *
 * @returns the buttons, side by side where they fit
 */
function StillStuckButtons() {
  const { t } = useTranslation();
  return (
    <div className="flex flex-wrap gap-3">
      <Link to="/support/new" className={buttonClassName({ variant: 'primary' })}>
        {t('website.help.stillStuck.askForHelp')}
      </Link>
      <WebsiteLink to="/contact" className={buttonClassName({ variant: 'secondary' })}>
        {t('website.help.stillStuck.contact')}
      </WebsiteLink>
      <Link to="/report" className={buttonClassName({ variant: 'secondary' })}>
        {t('website.help.stillStuck.report')}
      </Link>
    </div>
  );
}

/**
 * Renders the box under its own heading.
 *
 * @param props.isCompact - true beside a help page
 * @returns the section
 */
export function HelpStillStuck({ isCompact = false }: HelpStillStuckProps) {
  const { t } = useTranslation();
  return (
    <BoxCard title={t('website.help.stillStuck.heading')}>
      <p className="m-0">{t('website.help.stillStuck.line')}</p>
      {isCompact ? (
        <Link to="/support/new" className={buttonClassName({ variant: 'secondary' }, 'w-fit')}>
          {t('website.help.stillStuck.askForHelp')}
        </Link>
      ) : (
        <>
          <StillStuckButtons />
          <Link to="/legal/guidelines" className="w-fit type-body text-link underline">
            {t('website.help.stillStuck.safetyLink')}
          </Link>
        </>
      )}
    </BoxCard>
  );
}
