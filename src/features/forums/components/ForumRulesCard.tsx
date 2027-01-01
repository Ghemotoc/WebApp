/**
 * ForumRulesCard: "Forum rules" beside the forum index, with the link to the community
 * guidelines (bundle FORUMS-1, part a; board 5.1). Interface text, so it lives in the locale
 * files and staff can change it from Interface text (S1-E11-18).
 * Drawn as a Box, the first of the three kinds of card (S1-E20-03, S1-E20-08b): the heading, the
 * three rules as a list and "Community guidelines" as an underlined link under them.
 *
 * Who uses it: ForumsPage, ForumPage and NewThreadPage. What it calls: BoxCard.
 */
import { Link } from 'react-router';

import { BoxCard } from '@/components/ui/BoxCard';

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
    <BoxCard
      title={t('rules.title')}
      action={
        <Link to="/legal/guidelines" className="type-label text-link underline">
          {t('rules.guidelines')}
        </Link>
      }
    >
      <ul className="m-0 flex list-disc flex-col gap-2 pl-5">
        {rules.map((rule) => (
          <li key={rule}>{rule}</li>
        ))}
      </ul>
    </BoxCard>
  );
}
