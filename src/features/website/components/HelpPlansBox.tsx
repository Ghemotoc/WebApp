/**
 * HelpPlansBox: the Plans box on the Help centre, under "Still stuck?": what the plans are and a
 * link to the plans page (Robert, 13 Dec 2026: "the plans should also be in help so people can see
 * them as well"; plan copy may show in Help, canvas V87).
 *
 * A heading, one line naming Free, Pro and Premium, and a quiet "See plans" button to /c/plans.
 * Like the "Still stuck?" box beside it, these are navigation words, so they are interface text
 * from the locale files rather than CMS text.
 * Who shows it: HelpCentrePage. What it calls: react-router's Link and buttonClassName.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { buttonClassName } from '@/components/ui/buttonStyles';

/**
 * The plans page (the same address as plansPageAddress in OfferBanner). Written here rather than
 * imported: importing the banner's file split its hooks into chunks of their own on the first
 * load, about 1 KB (bundle:check).
 */
const plansPageAddress = '/c/plans';

/**
 * Renders the box under its own heading.
 *
 * @returns the section
 */
export function HelpPlansBox() {
  const { t } = useTranslation();
  return (
    <section
      aria-labelledby="help-plans"
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-paper p-6"
    >
      <h2 id="help-plans" className="m-0 font-heading type-subheading text-ink-heading">
        {t('website.help.plans.heading')}
      </h2>
      <p className="m-0 type-meta text-ink-muted">{t('website.help.plans.line')}</p>
      <Link to={plansPageAddress} className={buttonClassName({ variant: 'secondary' }, 'w-fit')}>
        {t('website.help.plans.link')}
      </Link>
    </section>
  );
}
