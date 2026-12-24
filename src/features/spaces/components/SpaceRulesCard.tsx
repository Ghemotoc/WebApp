/**
 * SpaceRulesCard: "Space rules", numbered, then "The community guidelines apply here too" (bundle
 * FORUMS-2, part a; S1-E8-06 criterion 1; the board's side card).
 * Board F08 of the website new look (NEWLOOK-9b): a filled box without a line round it (Robert, 19 Dec
 * 2026: no boxes with a line; S1-E11-103, before that the kit's .lbox),
 * the subheading, the owner's rules as a numbered list, then one meta line: "Set by the owner."
 * and the community guidelines as a link. On New thread in a space (board F09) a "See the space"
 * link closes the box (`footer`).
 * Who shows it: SpacePage, SpaceNewThreadPage and TrySpaceSample (S1-E11-98). What it calls: nothing; the rules come with the
 * space.
 */
import type { ReactNode } from 'react';
import { Link } from 'react-router';

import type { Space } from '../api/spaces';
import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * Renders the section.
 *
 * @param props.space - the space, or only its rules
 * @param props.headingLevel - 3 where the space's name is itself a second heading (S1-E11-98)
 * @param props.footer - what closes the box, such as "See the space" (board F09); none by default
 * @returns the section with the owner's rules, or a note that there are none
 */
export function SpaceRulesCard({
  space,
  headingLevel = 2,
  footer,
}: {
  space: Pick<Space, 'rules'>;
  headingLevel?: 2 | 3;
  footer?: ReactNode;
}) {
  const { t } = useSpacesTranslation();
  const Heading = headingLevel === 2 ? 'h2' : 'h3';
  return (
    <section
      aria-labelledby="space-rules-heading"
      className="flex flex-col gap-3 rounded-card bg-surface p-5"
    >
      <Heading id="space-rules-heading" className="m-0 type-subheading">
        {t('rules.title')}
      </Heading>
      {space.rules.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('rules.none')}</p>
      )}
      {space.rules.length > 0 && (
        <ol className="m-0 flex list-decimal flex-col gap-1 pl-5 type-body break-words">
          {space.rules.map((rule, index) => (
            <li key={`${index}-${rule}`}>{rule}</li>
          ))}
        </ol>
      )}
      <p className="m-0 type-meta text-ink-muted">
        {t('rules.setBy')}{' '}
        <Link to="/legal/guidelines" className="text-link underline">
          {t('rules.guidelines')}
        </Link>
      </p>
      {footer}
    </section>
  );
}
