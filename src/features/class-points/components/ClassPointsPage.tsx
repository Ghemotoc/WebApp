/**
 * ClassPointsPage: /spaces/<slug>/points, the teacher's class points (bundle CLASS-POINTS, part
 * 1; story S1-E8-14 criterion 3; redrawn by BOOKS-8 part 8b, board G09-ClassPoints, user story
 * 8.9; the new look, NEWLOOK-10).
 *
 * What it shows (board G09): the header (the title, "Only you see this page · Class 9B", the lead
 * line: who gave class points stays private, even from the teacher, and the class's sections),
 * then two columns from 1200 px: the "Class points by pupil" box with the table
 * (ClassPointsTable) and, once "Report points" is pressed, the report form for one pupil
 * (PupilPointsReport); beside it Settings (ClassPointsSettingsSection) and "Who sees what". While points are off the table says so and Settings
 * holds the switch. Anyone but the class's teacher is told the page is the teacher's. No ads.
 * Who shows it: the router. What it calls: useSpace → space_page() for the name and who is
 * looking; useClassPointsTable → class_points_table(), which answers only the teacher.
 */
import { useState } from 'react';
import { useParams } from 'react-router';

import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import type { Space } from '@/features/spaces/api/spaces';
import { ClassSectionTabs } from '@/features/spaces/components/ClassSectionTabs';
import { SpaceBreadcrumb } from '@/features/spaces/components/SpaceBreadcrumb';
import { useSpace } from '@/features/spaces/hooks/useSpaces';

import type { TablePupil } from '../api/classPointsTable';
import { useClassPointsTable } from '../hooks/useClassPoints';
import { useClassPointsTranslation } from '../registerClassPointsTranslations';

import { ClassPointsSettingsSection } from './ClassPointsSettingsSection';
import { ClassPointsTable } from './ClassPointsTable';
import { PupilPointsReport } from './PupilPointsReport';

/**
 * The table and, once a pupil's "Report points" was pressed, the form under it. While points
 * are off, a line saying so; with no pupils, a line saying that.
 *
 * @param props.slug - the class's address
 * @returns the table part of the page
 */
function TeacherTable({ slug }: { slug: string }) {
  const { t } = useClassPointsTranslation();
  const read = useClassPointsTable(slug);
  const [reporting, setReporting] = useState<TablePupil | null>(null);
  if (read.isError) return <Notice tone="error">{t('table.loadFailed')}</Notice>;
  if (read.data === undefined) return null;
  // The database answers nothing while class points are off; the switch is in Settings below.
  if (read.data === null) return <p className="m-0 type-body text-ink-muted">{t('week.off')}</p>;
  if (read.data.length === 0) return <p className="m-0 text-ink-muted">{t('table.empty')}</p>;
  return (
    <>
      <ClassPointsTable pupils={read.data} onReport={setReporting} />
      {reporting !== null && (
        <PupilPointsReport
          key={reporting.handle}
          slug={slug}
          pupil={reporting}
          onClose={() => setReporting(null)}
        />
      )}
    </>
  );
}

/**
 * "Class points by pupil" (board G09, the kit's .setcard): the Isabelline box with its heading,
 * its line and the table.
 *
 * @param props.slug - the class's address
 * @returns the box
 */
function PupilsBox({ slug }: { slug: string }) {
  const { t } = useClassPointsTranslation();
  return (
    <section
      aria-labelledby="class-points-pupils"
      className="flex min-w-0 flex-col gap-4 rounded-card bg-surface p-6"
    >
      <div className="flex flex-col gap-1">
        <h2 id="class-points-pupils" className="m-0 type-heading text-ink-heading">
          {t('pupils.region')}
        </h2>
        <p className="m-0 type-meta text-ink-muted">{t('pupils.boxHint')}</p>
      </div>
      <TeacherTable slug={slug} />
    </section>
  );
}

/**
 * "Who sees what" (board G09, the kit's .lbox and .forules): three short rules.
 *
 * @returns the box
 */
function WhoSeesWhat() {
  const { t } = useClassPointsTranslation();
  const rules = [t('pupils.whoPupils'), t('pupils.whoGivers'), t('pupils.whoModerators')];
  return (
    <section
      aria-labelledby="class-points-who"
      className="flex flex-col gap-3 rounded-card border border-border bg-paper p-5"
    >
      <h2 id="class-points-who" className="m-0 type-subheading text-ink-heading">
        {t('pupils.whoTitle')}
      </h2>
      <ul className="m-0 flex list-disc flex-col gap-2 pl-5 type-body text-ink">
        {rules.map((rule) => (
          <li key={rule}>{rule}</li>
        ))}
      </ul>
    </section>
  );
}

/**
 * The header (board G09): the title, "Only you see this page · Class 9B" for the teacher, the
 * lead line and, for the teacher, the class's sections.
 *
 * @param props.space - the class, or null or undefined while unknown
 * @returns the header
 */
function PointsHeader({ space }: { space: Space | null | undefined }) {
  const { t } = useClassPointsTranslation();
  const isTeacher = space?.kind === 'class' && space.viewer.membership === 'owner';
  return (
    <header className="flex flex-col items-start gap-3">
      <h1 className="m-0 type-display text-ink-heading">{t('table.title')}</h1>
      {isTeacher && (
        <MetaLine facts={[{ text: t('pupils.onlyYou'), kind: 'state' }, { text: space.name }]} />
      )}
      <p className="m-0 type-lead text-ink">{t('pupils.intro')}</p>
      {isTeacher && (
        <div className="pt-2">
          <ClassSectionTabs slug={space.slug} isTeacher />
        </div>
      )}
    </header>
  );
}

/**
 * What goes under the header: nothing while loading, a note for anyone but the teacher, or the
 * teacher's two columns.
 *
 * @param props.space - the class, or null or undefined while unknown
 * @returns the body
 */
function ClassPointsBody({ space }: { space: Space | null | undefined }) {
  const { t } = useClassPointsTranslation();
  if (space === undefined || space === null) return null;
  if (space.kind !== 'class' || space.viewer.membership !== 'owner') {
    return <p className="m-0 text-ink-muted">{t('table.teacherOnly')}</p>;
  }
  return (
    <div className="grid items-start gap-12 min-[1200px]:grid-cols-[minmax(0,1fr)_400px]">
      <PupilsBox slug={space.slug} />
      <aside aria-label={t('pointsSettings.title')} className="flex min-w-0 flex-col gap-5">
        <ClassPointsSettingsSection slug={space.slug} />
        <WhoSeesWhat />
      </aside>
    </div>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function ClassPointsPage() {
  const { t } = useClassPointsTranslation();
  const { spaceSlug = '' } = useParams();
  const space = useSpace(spaceSlug);
  const name = space.data?.name ?? '';
  return (
    <PageContainer className="flex flex-col gap-10 py-8">
      <title>{t('table.documentTitle', { name })}</title>
      <SpaceBreadcrumb space={{ slug: spaceSlug, name }} current={t('table.title')} />
      <PointsHeader space={space.data} />
      <ClassPointsBody space={space.data} />
    </PageContainer>
  );
}
