/**
 * BeforeYouPost: "Before you post" beside a new thread's form, with the link to the community
 * guidelines (bundle CALM-9b; NEWLOOK-9b, board F04). Interface text, so it lives in the locale
 * files and staff can change it from Interface text (S1-E11-18).
 *
 * Board F04 draws it as the outlined box of the side column (`lbox`): a small heading, three
 * rules as a list and the guidelines link, the same shape as ForumRulesCard on Together.
 * Who uses it: NewThreadPage. It calls nothing.
 */
import { Link } from 'react-router';

import { useForumsTranslation } from '../registerForumsTranslations';

/** The three rules, in the order the board lists them. */
const ruleKeys = ['beforePost.first', 'beforePost.second', 'beforePost.third'] as const;

/**
 * Renders the box.
 *
 * @returns a box with the heading, the rules and the link
 */
export function BeforeYouPost() {
  const { t } = useForumsTranslation();
  return (
    // A plain block, not a named region: a region named "Before you post" would answer to the
    // label "Post" too and be mistaken for the post field.
    <div className="flex flex-col gap-3 rounded-card border border-hairline p-6">
      <h2 className="m-0 type-subheading">{t('beforePost.title')}</h2>
      <ul className="m-0 flex list-disc flex-col gap-2 pl-5 type-body">
        {ruleKeys.map((key) => (
          <li key={key}>{t(key)}</li>
        ))}
      </ul>
      <Link to="/legal/guidelines" className="self-start type-label text-link underline">
        {t('rules.guidelines')}
      </Link>
    </div>
  );
}
