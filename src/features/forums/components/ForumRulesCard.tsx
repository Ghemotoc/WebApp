/**
 * ForumRulesCard: "Forum rules in short" beside the forum index, with the link to the community
 * guidelines (bundle FORUMS-1, part a; board 5.1). Interface text, so it lives in the locale
 * files and staff can change it from Interface text (S1-E11-18).
 * Board F01 (NEWLOOK-9b; kit .lbox, .forules): an outlined box on the page with the heading, the
 * three rules as a list (8 px apart, the nearest step to the kit's 6 px) and "Read the community guidelines" as an
 * underlined link 12 px under them.
 *
 * Who uses it: ForumsPage, ForumPage and NewThreadPage. It calls nothing.
 */
import { Link } from 'react-router';

import { useForumsTranslation } from '../registerForumsTranslations';

/**
 * Renders the section.
 *
 * @returns a section with three rules and the link
 */
export function ForumRulesCard() {
  const { t } = useForumsTranslation();
  const rules = [t('rules.first'), t('rules.second'), t('rules.third')];
  return (
    <section
      aria-labelledby="forum-rules-heading"
      className="flex flex-col rounded-card border border-hairline p-6"
    >
      <h2 id="forum-rules-heading" className="m-0 type-subheading">
        {t('rules.title')}
      </h2>
      <ul className="m-0 mt-3 flex list-disc flex-col gap-2 pl-5 type-body">
        {rules.map((rule) => (
          <li key={rule}>{rule}</li>
        ))}
      </ul>
      <p className="m-0 mt-3">
        <Link to="/legal/guidelines" className="type-label text-link underline">
          {t('rules.guidelines')}
        </Link>
      </p>
    </section>
  );
}
