/**
 * ScoringAside: the side column beside the score card on the results page (board
 * G12-CompetitionResults; the new look, NEWLOOK-10, the kit's .lbox).
 *
 * What it shows: "The choice is the teacher's" (the app never picks a winner, story S1-E8-17)
 * and, from grade 8, "Readers' choice": the pupil with the most class points who isn't the Winner
 * also gets a certificate. Two white boxes with the line.
 * Who shows it: ScoringWorkspace. What it calls: nothing.
 */
import { useClassCompetitionsTranslation } from '../registerClassCompetitionsTranslations';

/**
 * One white box with a heading and a paragraph.
 *
 * @param props.id - the heading's id
 * @param props.title - the heading
 * @param props.body - the paragraph
 * @returns the box
 */
function SideBox({ id, title, body }: { id: string; title: string; body: string }) {
  return (
    <section
      aria-labelledby={id}
      className="flex flex-col gap-2 rounded-card border border-border bg-paper p-5"
    >
      <h2 id={id} className="m-0 type-subheading text-ink-heading">
        {title}
      </h2>
      <p className="m-0 type-body text-ink">{body}</p>
    </section>
  );
}

/**
 * Renders the side column.
 *
 * @param props.areWinnersAllowed - false below grade 8, where there is no Readers' choice
 * @returns the aside
 */
export function ScoringAside({ areWinnersAllowed }: { areWinnersAllowed: boolean }) {
  const { t } = useClassCompetitionsTranslation();
  return (
    <aside aria-label={t('scoring.asideLabel')} className="flex min-w-0 flex-col gap-5">
      <SideBox id="scoring-choice" title={t('scoring.choiceTitle')} body={t('scoring.appNote')} />
      {areWinnersAllowed && (
        <SideBox
          id="scoring-readers-choice"
          title={t('scoring.readersChoiceTitle')}
          body={t('scoring.readersChoiceRule')}
        />
      )}
    </aside>
  );
}
