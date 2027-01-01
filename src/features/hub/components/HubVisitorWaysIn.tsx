/**
 * HubVisitorWaysIn: what a visitor sees on the Writers' hub, its contests and its learning path
 * (story S1-E21-01): one line that says what members find there, then "Join free", the page's one
 * main button, and "Log in" as the quiet one. Both come back to this page afterwards.
 *
 * Who shows it: WritersHubPage, ContestsPage and LearningPathPage, signed out. What it calls:
 * signInPathFor (features/auth/lib/nextPath.ts); SignUpPage reads `next` the same way.
 */
import { useTranslation } from 'react-i18next';
import { Link, useLocation } from 'react-router';

import { usePromptLinksTranslation } from '@/app/registerPromptLinksTranslations';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { signInPathFor } from '@/features/auth/lib/nextPath';

/** Which of the three pages shows it: each has a line of its own. */
type HubPageName = 'hub' | 'contests' | 'path';

/**
 * Renders the line and the two buttons.
 *
 * @param props.page - the page it stands on
 * @returns the line and the buttons
 */
export function HubVisitorWaysIn({ page }: { page: HubPageName }) {
  const { t } = useTranslation();
  const { t: promptLinksText } = usePromptLinksTranslation();
  // The address to come back to, with the day of the learning path when it names one.
  const location = useLocation();
  const thisPage = `${location.pathname}${location.search}`;
  return (
    <div className="flex flex-col gap-4">
      <p className="m-0 type-body text-ink-muted">{promptLinksText(`forVisitors.${page}`)}</p>
      <ButtonRow>
        <Link
          to={`/sign-up?next=${encodeURIComponent(thisPage)}`}
          className={buttonClassName({ variant: 'primary' })}
        >
          {t('nav.joinFree')}
        </Link>
        <Link to={signInPathFor(thisPage)} className={buttonClassName({ variant: 'secondary' })}>
          {t('nav.logIn')}
        </Link>
      </ButtonRow>
    </div>
  );
}
