/**
 * ClassCertificatesPage: /spaces/:spaceSlug/certificates, a class's certificates for its teacher
 * (bundle CLASSES, part e; story S1-E8-12 criteria 1 and 5).
 *
 * What it shows: the class's section tabs, the results form for a new programme beside its
 * Preview (only while the class isn't archived), filled in from a class competition's confirmed
 * results when the Winner card opened the page (CLASS-POINTS part 3; story S1-E8-17), and every
 * certificate signed in the class, with each pupil's @username, the programme, the result and the
 * code, then "Export with real names" (ClassCertificateExport): real names typed for printing only,
 * never stored (CERT-1, canvas V55). Board G14 (bundle BOOKS-8, part 8c) sets the layout.
 * Who shows it: the router; the class's settings link here (ClassCertificatesCard). The database
 * lets in only whoever holds the class's settings power, and only the teacher signs.
 * What it calls: useSpace() and useSpaceMembers() from spaces, useClassCertificates() and
 * useCompetitionScoring() and useClassCompetitions() from class-competitions, ClassSectionTabs.
 */
import { useParams, useSearchParams } from 'react-router';

import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import type { Space } from '@/features/spaces/api/spaces';
import { ClassSectionTabs } from '@/features/spaces/components/ClassSectionTabs';
import { SpaceBreadcrumb } from '@/features/spaces/components/SpaceBreadcrumb';
import { useSpaceMembers } from '@/features/spaces/hooks/useSpaceModeration';
import { useSpace } from '@/features/spaces/hooks/useSpaces';
import type { CompetitionScoring } from '@/features/class-competitions/api/competitionScoring';
import { useClassCompetitions } from '@/features/class-competitions/hooks/useClassCompetitions';
import { useCompetitionScoring } from '@/features/class-competitions/hooks/useCompetitionScoring';
import { MetaLine } from '@/components/ui/MetaLine';

import { useClassCertificates } from '../hooks/useClassCertificates';
import { defaultCertificateLook, type CertificateLook } from '../lib/certificateLook';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';

import { ClassCertificateExport } from './ClassCertificateExport';
import { ClassResultsForm, type ClassStudent } from './ClassResultsForm';
import { CompetitionCertificatesForm } from './CompetitionCertificatesForm';

/**
 * The certificates already signed in the class.
 *
 * @param props.slug - the class's address
 * @returns the section
 */
function SignedCertificates({ slug }: { slug: string }) {
  const { t } = useCertificatesTranslation();
  const read = useClassCertificates(slug);
  return (
    <section
      aria-labelledby="signed-certificates-heading"
      className="flex flex-col gap-4 rounded-card bg-surface p-6"
    >
      <h2 id="signed-certificates-heading" className="m-0 type-heading text-ink-heading">
        {t('class.issuedTitle')}
      </h2>
      {read.isError && <Notice tone="error">{t('class.loadFailed')}</Notice>}
      {read.data?.length === 0 && (
        <p className="m-0 type-body text-ink-muted">{t('class.issuedEmpty')}</p>
      )}
      <ul className="m-0 flex list-none flex-col p-0">
        {(read.data ?? []).map((certificate) => (
          <li key={certificate.code} className="flex flex-col border-t border-hairline py-3">
            {/* G14 V55: pupils by @username, never a real name (CERT-1). */}
            <span className="type-label break-words text-ink-heading">
              @{certificate.studentHandle}
            </span>
            {/* "Revoked" first in red, then the result in bold, as words (CALM-9f). */}
            <MetaLine
              facts={[
                { text: certificate.isRevoked ? t('class.revoked') : '', kind: 'urgent' },
                { text: t(`results.${certificate.result}`), kind: 'state' },
                { text: certificate.programmeName },
                { text: t('class.code', { code: certificate.code }) },
              ]}
            />
          </li>
        ))}
      </ul>
    </section>
  );
}

/**
 * "Export with real names" for the class's certificates (G14 V55), once they have loaded.
 *
 * @param props.slug - the class's address
 * @returns the card, or nothing
 */
function ExportWithRealNames({ slug }: { slug: string }) {
  const read = useClassCertificates(slug);
  if (read.data === undefined) return null;
  return <ClassCertificateExport certificates={read.data} />;
}

/**
 * The class's students: every member but the teacher, with a name to show.
 *
 * @param members - the class's members
 * @returns the students the results list offers
 */
function studentsOf(
  members: NonNullable<ReturnType<typeof useSpaceMembers>['data']>,
): ClassStudent[] {
  const students: ClassStudent[] = [];
  for (const member of members) {
    if (member.role === 'owner' || member.person === null) continue;
    students.push({ handle: member.person.handle, displayName: member.person.displayName });
  }
  return students;
}

/**
 * The results form for a programme the teacher names, with the class's students, or why there
 * is none.
 *
 * @param props.space - the class
 * @param props.startLook - the look to start from
 * @returns the form or a note
 */
function ManualResults({ space, startLook }: { space: Space; startLook: CertificateLook }) {
  const { t } = useCertificatesTranslation();
  const members = useSpaceMembers(space.slug, true);
  const students = studentsOf(members.data ?? []);
  if (members.isSuccess && students.length === 0) {
    return <p className="m-0 type-body text-ink-muted">{t('class.noStudents')}</p>;
  }
  if (students.length === 0) return null;
  return (
    <ClassResultsForm
      space={{ slug: space.slug, spaceId: space.id, name: space.name }}
      students={students}
      startLook={startLook}
    />
  );
}

/**
 * A competition only when its results are confirmed and it belongs to this class. Anything
 * else (still being assessed, another class's, gone) is null, so the page falls back to the
 * list the teacher fills in by hand.
 *
 * @param competition - what class_competition_scoring() answered, if anything
 * @param slug - the class's address
 * @returns the competition, or null
 */
function confirmedCompetitionOf(
  competition: CompetitionScoring | undefined,
  slug: string,
): CompetitionScoring | null {
  if (competition === undefined) return null;
  const isConfirmedHere = competition.phase === 'published' && competition.classSlug === slug;
  return isConfirmedHere ? competition : null;
}

/**
 * When a competition's results came out, from the class's Winner cards (already read by the class
 * page, so usually no second call).
 *
 * @param slug - the class's address
 * @param competitionId - the competition, or null
 * @returns the date (ISO), or an empty text when unknown
 */
function usePublishedOn(slug: string, competitionId: string | null): string {
  const published = useClassCompetitions(slug).data?.published ?? [];
  const card = published.find((candidate) => candidate.id === competitionId);
  return card?.publishedOn ?? '';
}

/**
 * The form for new certificates in a class that isn't archived: filled in from a competition's
 * confirmed results when the Winner card opened the page (?competition=<id>; S1-E8-17),
 * otherwise the list the teacher fills in by hand.
 *
 * @param props.space - the class
 * @returns the form, or nothing while loading
 */
function OpenClassResults({ space }: { space: Space }) {
  const { slug } = space;
  const [searchParams] = useSearchParams();
  // The competition the Winner card named, if any.
  const competitionId = searchParams.get('competition');
  const scoring = useCompetitionScoring(competitionId);
  // When its results came out, for "Filled in from the results published on …" (G14).
  const publishedOn = usePublishedOn(slug, competitionId);
  // G13a: the form starts from the look of the newest certificate signed in the class.
  const signed = useClassCertificates(slug);
  // Wait for the last look and, when a competition was named, for its results.
  const isWaitingForCompetition = competitionId !== null && scoring.isPending;
  if (signed.isPending || isWaitingForCompetition) return null;
  const startLook = signed.data?.[0]?.look ?? defaultCertificateLook;
  const competition = confirmedCompetitionOf(scoring.data, slug);
  if (competition === null) return <ManualResults space={space} startLook={startLook} />;
  return (
    <CompetitionCertificatesForm
      space={{ slug, spaceId: space.id, name: space.name }}
      competition={{
        name: competition.name,
        publishedOn,
      }}
      entrants={competition.entrants}
      startLook={startLook}
    />
  );
}

/**
 * The form for new certificates, or a note that an archived class issues none.
 *
 * @param props.space - the class
 * @returns the form or the note
 */
function NewResults({ space }: { space: Space }) {
  const { t } = useCertificatesTranslation();
  if (space.isArchived) return <Notice tone="info">{t('class.archived')}</Notice>;
  return <OpenClassResults space={space} />;
}

/**
 * What goes under the heading: nothing while loading, a note for anyone but the teacher, or the
 * results form and the signed list.
 *
 * @param props.slug - the class's address
 * @param props.space - the class, or null or undefined while unknown
 * @returns the body
 */
function ClassCertificatesBody({ slug, space }: { slug: string; space: Space | null | undefined }) {
  const { t } = useCertificatesTranslation();
  if (space === undefined || space === null) return null;
  if (space.viewer.membership !== 'owner') {
    return <p className="m-0 text-ink-muted">{t('class.failures.teacher_only')}</p>;
  }
  return (
    <>
      <NewResults space={space} />
      <SignedCertificates slug={slug} />
      <ExportWithRealNames slug={slug} />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function ClassCertificatesPage() {
  const { t } = useCertificatesTranslation();
  const { spaceSlug = '' } = useParams();
  const space = useSpace(spaceSlug);
  const name = space.data?.name ?? '';
  return (
    <PageContainer className="flex flex-col gap-10 py-8">
      <title>{t('class.documentTitle', { name })}</title>
      <SpaceBreadcrumb space={{ slug: spaceSlug, name }} current={t('class.title')} />
      {/* The header of board G14: the title, the class, the lead line and the class's sections. */}
      <header className="flex flex-col items-start gap-3">
        <h1 className="m-0 type-display break-words text-ink-heading">{t('class.title')}</h1>
        {name !== '' && <MetaLine facts={[{ text: name }]} />}
        <p className="m-0 type-lead text-ink">{t('class.pageIntro')}</p>
        {space.data?.viewer.membership === 'owner' && (
          <div className="pt-2">
            <ClassSectionTabs slug={spaceSlug} isTeacher />
          </div>
        )}
      </header>
      <ClassCertificatesBody slug={spaceSlug} space={space.data} />
    </PageContainer>
  );
}
