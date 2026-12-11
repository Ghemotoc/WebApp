/**
 * ContactOtherWays: "Other ways" at the foot of the Contact us card (story S1-E14-04; board J10 of
 * the new look, NEWLOOK-12b, kit `.hjdocs`).
 *
 * Board values: a small "Other ways" label, then one link a line, each with a line icon: the
 * contact address (mailto), "Report something, no account needed" (/report) and "Help: answers to
 * common questions" (/help). While the trial's feedback is on, a signed-in member also gets
 * "Report a bug" (ContactBugRow), drawn the same way. Every link is at least 44 px tall (CLAUDE.md
 * rule 9).
 * Who shows it: ContactPage. What it calls: brand (src/config/brand.ts) and ContactBugRow.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { brand } from '@/config/brand';

import { ContactBugRow } from './ContactBugRow';
import { OtherWayWords, otherWayClassName } from './OtherWayWords';

/**
 * Renders the list.
 *
 * @returns a labelled list of links
 */
export function ContactOtherWays() {
  const { t } = useTranslation('contact');
  return (
    <nav aria-labelledby="contact-other-ways" className="flex flex-col gap-1">
      <p id="contact-other-ways" className="m-0 type-meta text-ink-muted">
        {t('otherWays.heading')}
      </p>
      <ul className="m-0 flex list-none flex-col p-0">
        <li>
          <a href={`mailto:${brand.contactEmail}`} className={otherWayClassName}>
            <OtherWayWords icon="mail">{brand.contactEmail}</OtherWayWords>
          </a>
        </li>
        <li>
          <Link to="/report" className={otherWayClassName}>
            <OtherWayWords icon="flag">{t('otherWays.report')}</OtherWayWords>
          </Link>
        </li>
        <li>
          <Link to="/help" className={otherWayClassName}>
            <OtherWayWords icon="info">{t('otherWays.help')}</OtherWayWords>
          </Link>
        </li>
        <ContactBugRow />
      </ul>
    </nav>
  );
}
