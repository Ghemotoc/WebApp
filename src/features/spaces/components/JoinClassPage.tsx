/**
 * JoinClassPage: "Join a class" at /class and the class invite at /class/:code (bundle CLASSES,
 * parts a and b; story S1-E8-11 criterion 5; boards G01-ClassJoin and G02-ClassInvite, user
 * stories 8.1 and 8.2; the lilac joining page since NEWLOOK-10).
 *
 * Who shows it: the router. A pupil types the code the teacher wrote on the board at /class, or
 * opens the link the teacher shared at /class/<code>. The page lives under /class/ rather than
 * /spaces/ so a code can never clash with a space's address.
 * What it shows (NEWLOOK-10): the lilac band (JoinBand) with the title, its line and the two notes
 * (Private, No adverts) at the left. With no code, the card "Find the class" holds the code form
 * (ClassCodeForm), the privacy line and the box for teachers (board G01). With a code, the left
 * column names the class and the card holds the invite (ClassInvitePanel, board G02).
 * What it calls: JoinBand, JoinNotes, ClassCodeForm, ClassInvitePanel, ClassInviteTitle,
 * ClassJoinTeacherLine.
 */
import { Trans } from 'react-i18next';
import { useParams } from 'react-router';

import { JoinBand } from '@/components/ui/JoinBand';
import { JoinNotes } from '@/components/ui/JoinNotes';
import { joinLeadClasses, joinTitleClasses } from '@/components/ui/joinBandStyles';

import { useSpacesTranslation } from '../registerSpacesTranslations';

import { ClassCodeForm } from './ClassCodeForm';
import { ClassInvitePanel } from './ClassInvitePanel';
import { ClassInviteTitle } from './ClassInviteTitle';
import { ClassJoinTeacherLine } from './ClassJoinTeacherLine';

/**
 * The two notes every class joining page shows (boards G01 and G02).
 *
 * @returns Private and No adverts
 */
function ClassNotes() {
  const { t } = useSpacesTranslation();
  return (
    <JoinNotes
      notes={[
        { title: t('joinClass.notePrivateTitle'), text: t('joinClass.notePrivate') },
        { title: t('joinClass.noteAdsTitle'), text: t('joinClass.noteAds') },
      ]}
    />
  );
}

/**
 * The code form's page (board G01): the title, its line with an example code and the notes at
 * the left; the card with the form, the privacy line and the box for teachers.
 *
 * @returns the band
 */
function ClassCodeContent() {
  const { t } = useSpacesTranslation();
  const intro = (
    <>
      <h1 className={joinTitleClasses}>{t('joinClass.title')}</h1>
      {/* The example code stays on one line, so a phone never splits it at a dash. */}
      <p className={joinLeadClasses}>
        <Trans
          t={t}
          i18nKey="joinClass.enterIntro"
          components={{ example: <span className="whitespace-nowrap" /> }}
        />
      </p>
      <ClassNotes />
    </>
  );
  const card = (
    <>
      <h2 className="m-0 type-title text-ink-heading">{t('joinClass.findTitle')}</h2>
      <ClassCodeForm />
      <p className="m-0 type-meta text-ink-muted">{t('joinClass.privacyNote')}</p>
      <ClassJoinTeacherLine />
    </>
  );
  return <JoinBand intro={intro} card={card} cardLabel={t('joinClass.findTitle')} />;
}

/**
 * The invite's page (board G02): "Class space" over the class's name and the notes at the left;
 * the invite in the card.
 *
 * @param props.code - the code from the link
 * @returns the band
 */
function ClassInviteContent({ code }: { code: string }) {
  const { t } = useSpacesTranslation();
  const intro = (
    <>
      <p className="eyebrow m-0">{t('joinClass.metaClassSpace')}</p>
      <ClassInviteTitle code={code} />
      <ClassNotes />
    </>
  );
  return (
    <JoinBand
      intro={intro}
      card={<ClassInvitePanel code={code} />}
      cardLabel={t('joinClass.invitedTitle')}
    />
  );
}

/**
 * Renders the page.
 *
 * @returns the code form, or the invite for the code in the address
 */
export function JoinClassPage() {
  const { code = '' } = useParams();
  return code === '' ? <ClassCodeContent /> : <ClassInviteContent key={code} code={code} />;
}
