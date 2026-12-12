/**
 * VerifyCertificatePage: /verify, the public check of a certificate's code (bundle CLASSES, part
 * e; story S1-E8-12 criteria 6 to 8; board G17 and user story 8.17, bundle BOOKS-8, part 8c; the
 * lilac joining page since NEWLOOK-10).
 *
 * What it shows: the lilac band (JoinBand): "Is this certificate real?", its line and two notes
 * (Pupils stay private, No account needed) at the left; the card "Check a code" with the code
 * field, Check and the answer at the right. For a real certificate the answer gives the result
 * and programme, the class and school, who signed it and when; a withdrawn one says so with the
 * date; an unknown code says so. A code in the address (?code=…) is checked straight away, so a
 * link can carry it. Pressing Check with an empty field says what is missing (design books item 9).
 * Who shows it: the router, for anyone, signed in or not. Printed certificates point here.
 * What it calls: useCertificateCheck() → verify_certificate(); CertificateCheckAnswer draws the
 * answer.
 */
import { type FormEvent, useState } from 'react';
import { useSearchParams } from 'react-router';

import { Button } from '@/components/ui/Button';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinNotes } from '@/components/ui/JoinNotes';
import { joinLeadClasses, joinTitleClasses } from '@/components/ui/joinBandStyles';
import { Notice } from '@/components/ui/Notice';
import { TextInput } from '@/components/ui/TextInput';
import { useMissingField } from '@/lib/forms/useMissingField';

import { useCertificateCheck } from '../hooks/useCertificates';
import { useCertificatesTranslation } from '../registerCertificatesTranslations';
import { CertificateCheckAnswer } from './CertificateCheckAnswer';

/** The code field's id, so the "what is missing" message can take the focus there. */
const CODE_FIELD_ID = 'certificate-code';

/**
 * The left column: the title, its line and the two notes (board G17).
 *
 * @returns the words
 */
function VerifyIntro() {
  const { t } = useCertificatesTranslation();
  return (
    <>
      <h1 className={joinTitleClasses}>{t('verify.title')}</h1>
      <p className={joinLeadClasses}>{t('verify.intro')}</p>
      <JoinNotes
        notes={[
          { title: t('verify.notePrivateTitle'), text: t('verify.notePrivate') },
          { title: t('verify.noteAccountTitle'), text: t('verify.noteAccount') },
        ]}
      />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the screen
 */
export function VerifyCertificatePage() {
  const { t } = useCertificatesTranslation();
  const [searchParams, setSearchParams] = useSearchParams();
  const checkedCode = searchParams.get('code') ?? '';
  const [typed, setTyped] = useState(checkedCode);
  const check = useCertificateCheck(checkedCode);
  const missingCode = useMissingField(typed.trim() === '', CODE_FIELD_ID);

  /** Checks the typed code, keeping it in the address so the answer can be shared. */
  function submit(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    setSearchParams({ code: typed.trim() });
  }

  const card = (
    <>
      <h2 className="m-0 type-title text-ink-heading">{t('verify.cardTitle')}</h2>
      <form
        className="flex flex-col gap-5"
        noValidate
        onSubmit={missingCode.submitWhenReady(submit)}
      >
        <TextInput
          id={CODE_FIELD_ID}
          label={t('verify.codeLabel')}
          hint={t('verify.codeHint')}
          errorMessage={missingCode.isShown ? t('verify.codeMissing') : undefined}
          value={typed}
          autoComplete="off"
          spellCheck={false}
          onChange={(event) => setTyped(event.target.value)}
        />
        <Button type="submit" size="lg" className="w-full">
          {t('verify.check')}
        </Button>
      </form>
      {/* The answer is announced when it arrives. */}
      <div aria-live="polite" className="flex flex-col gap-5 empty:hidden">
        {check.isError && <Notice tone="error">{t('verify.loadFailed')}</Notice>}
        {check.data !== undefined && <CertificateCheckAnswer check={check.data} />}
      </div>
    </>
  );

  return (
    <>
      <title>{t('verify.documentTitle')}</title>
      <JoinBand intro={<VerifyIntro />} card={card} cardLabel={t('verify.cardTitle')} />
    </>
  );
}
