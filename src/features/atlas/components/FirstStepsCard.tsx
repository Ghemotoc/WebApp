/**
 * FirstStepsCard: the sky "First steps" card at the top of At a glance's right column (story 6.2;
 * redrawn in NEWLOOK-8a as board E21 draws it, the kit's .edwait).
 *
 * "Start with the people: New character or Add a relationship.", each a link: New character to
 * the Characters page, whose main button makes one (board E22); Add a relationship to the sheet
 * of the character edited last with the dialog open (board E24), or to the Relationships page's
 * form while the story has fewer than two characters to link. It shows for the first three
 * visits on this device, then folds away (story 6.2: "show for the first 3 visits, then fold
 * away"; lib/addHintVisits.ts). Until NEWLOOK-8a the same hints were the top bar's two buttons.
 * Who uses it: AtAGlance. What it calls: lib/addHintVisits.ts.
 */
import { useState } from 'react';
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import type { StoryPlanPage } from '../api/storyPlans';
import { countAtlasVisit, showsAddHints } from '../lib/addHintVisits';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/**
 * Where "Add a relationship" goes: the last-edited character's sheet with the dialog open, once
 * there are two characters to link; before that, the Relationships page, which explains.
 *
 * @param page - the plan, from story_plan()
 * @returns the address
 */
function addRelationshipAddress(page: StoryPlanPage): string {
  const planAddress = `/plan/s/${page.story.slug}`;
  const lastEdited = page.cast.recent[0];
  if (page.cast.count >= 2 && lastEdited !== undefined) {
    return `${planAddress}/characters/${lastEdited.id}?add=relationship`;
  }
  return `${planAddress}/connections?add=1`;
}

/**
 * Renders the card.
 *
 * @param props.page - the plan, from story_plan()
 * @returns the card for the first three visits, then nothing
 */
export function FirstStepsCard({ page }: { page: StoryPlanPage }) {
  const { t } = useAtlasTranslation();
  // Counted once per page load; later pages of the same session don't count (story 6.2).
  const [visits] = useState(countAtlasVisit);
  // Two characters and more: the first steps are taken (S1-E17-36).
  if (!showsAddHints(visits) || page.cast.count >= 2) return null;
  const linkClass = 'text-link underline';
  return (
    <section
      aria-labelledby="atlas-first-steps-heading"
      className="flex min-w-0 flex-col gap-2 rounded-card bg-card-sky p-5 text-on-card"
    >
      <h2 id="atlas-first-steps-heading" className="m-0 eyebrow text-on-card">
        {t('firstSteps.heading')}
      </h2>
      <p className="m-0 type-body text-on-card">
        <Trans
          t={t}
          i18nKey="firstSteps.lead"
          components={{
            newCharacter: (
              <Link to={`/plan/s/${page.story.slug}/characters`} className={linkClass} />
            ),
            addRelationship: <Link to={addRelationshipAddress(page)} className={linkClass} />,
          }}
        />
      </p>
    </section>
  );
}
