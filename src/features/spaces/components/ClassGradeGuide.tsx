/**
 * ClassGradeGuide: "What the grade changes", in the side column of the new class form (bundle
 * BOOKS-8, part 8b; board G07-ClassNew, user story 8.7: "The grade decides whether competitions
 * can have a Winner"; Robert, 13 Nov 2026, decision 10: classes below the 8th grade never have
 * winners; the new look, NEWLOOK-10, the kit's .lbox and .clgr).
 *
 * A white box with the line: the heading, then three rows, each a grade in semibold with what it
 * changes under it, a fine line between rows (DoD: label and value lists have a 1 px line between
 * rows).
 * Who uses it: NewClassSpaceForm. What it calls: nothing.
 */
import { useSpacesTranslation } from '../registerSpacesTranslations';

/**
 * Renders the box.
 *
 * @returns the heading and the three rows
 */
export function ClassGradeGuide() {
  const { t } = useSpacesTranslation();
  const rows = [
    { label: t('classNew.guideHigh'), value: t('classNew.guideHighValue') },
    { label: t('classNew.guideLow'), value: t('classNew.guideLowValue') },
    { label: t('classNew.guideAny'), value: t('classNew.guideAnyValue') },
  ];
  return (
    <section
      aria-labelledby="class-grade-guide"
      className="flex flex-col gap-3 rounded-card border border-border bg-paper p-5"
    >
      <h2 id="class-grade-guide" className="m-0 type-subheading text-ink-heading">
        {t('classNew.guideTitle')}
      </h2>
      <dl className="m-0 flex flex-col border-t border-hairline">
        {rows.map((row) => (
          <div
            key={row.label}
            className="flex flex-col border-b border-hairline py-2 last:border-b-0"
          >
            <dt className="type-label font-semibold text-ink-heading">{row.label}</dt>
            <dd className="m-0 type-meta text-ink-muted">{row.value}</dd>
          </div>
        ))}
      </dl>
    </section>
  );
}
