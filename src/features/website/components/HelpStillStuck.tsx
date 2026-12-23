/**
 * HelpStillStuck: the "Still stuck?" box on the Help centre and beside a help page: the ways to
 * reach a person (G5b; since NEWLOOK-12b the kit's `.lbox.hlstuck`, boards J25 and J26).
 *
 * On the Help centre (board J25): the heading, "A person answers every request.", Ask for help as
 * the main button with Contact us and Report something as quiet ones under it, then a link to the
 * community guidelines. Beside a help page (board J26, `isCompact`): the heading, the line and a
 * quiet Ask for help only, because the article holds the page's main action. These are navigation
 * links, like the footer, so their words are interface text from the locale files rather than CMS
 * text.
 * Who shows it: HelpCentrePage and HelpPageView. What it calls: react-router's Link,
 * WebsiteLink (Contact us keeps the page's language) and buttonClassName.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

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
 * @returns the column of buttons
 */
function StillStuckButtons() {
  const { t } = useTranslation();
  return (
    <div className="flex flex-col gap-2">
      <Link to="/support/new" className={buttonClassName({ variant: 'primary' }, 'w-full')}>
        {t('website.help.stillStuck.askForHelp')}
      </Link>
      <WebsiteLink to="/contact" className={buttonClassName({ variant: 'secondary' }, 'w-full')}>
        {t('website.help.stillStuck.contact')}
      </WebsiteLink>
      <Link to="/report" className={buttonClassName({ variant: 'secondary' }, 'w-full')}>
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
    <section
      aria-labelledby="help-still-stuck"
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-paper p-6"
    >
      <h2 id="help-still-stuck" className="m-0 font-heading type-subheading text-ink-heading">
        {t('website.help.stillStuck.heading')}
      </h2>
      <p className="m-0 type-meta text-ink-muted">{t('website.help.stillStuck.line')}</p>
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
    </section>
  );
}
