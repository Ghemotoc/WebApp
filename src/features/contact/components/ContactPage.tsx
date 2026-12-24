/**
 * ContactPage: /contact, "Write to us", the Contact us form for users and visitors (story
 * S1-E14-04; DSA art. 12: a contact point for users, by electronic means and user-friendly;
 * GDPR art. 12(2)).
 *
 * Since NEWLOOK-12b it is board J10 on the lilac joining page (JoinBand): at the left "Write to
 * us.", the lead and two notes (reports go to the Report button beside the thing, Q10h; an answer
 * within a month); at the right one card with "Send a message", the form, and "Other ways" at its
 * foot. After sending, the card says "Message sent" with the reference the emails carry (the
 * reference is made by the function and not stored, Q10c; there is no request list, Q10g).
 * Reached from the footer, Settings and the contact and company details page.
 * Who shows it: the router. What it calls: useContactForm → api/contact.ts → POST /api/contact,
 * ContactForm and ContactOtherWays.
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { JoinBand } from '@/components/ui/JoinBand';
import { JoinBandTitle } from '@/components/ui/JoinBandTitle';
import { JoinNotes } from '@/components/ui/JoinNotes';
import { JoinState } from '@/components/ui/JoinState';
import { interfaceLanguageOf } from '@/schemas/interfaceLanguages';
import type { ContactResponse } from '@/schemas/contact';
import { useSearchTitle } from '@/lib/useSearchTitle';

import { useContactForm } from '../hooks/useContactForm';
import { registerContactTranslations } from '../registerContactTranslations';

import { ContactForm } from './ContactForm';
import { ContactOtherWays } from './ContactOtherWays';

/**
 * "Message sent", with the reference and a way to write again (kit `.hjstate` with the green
 * round, then the quiet button). When no copy went to the sender, the page is the receipt and says
 * so (S1-E10-19).
 *
 * @returns the confirmation
 */
function MessageSent({ answer, onAgain }: { answer: ContactResponse; onAgain: () => void }) {
  const { t } = useTranslation('contact');
  return (
    <div role="status" aria-label={t('sent.heading')} className="flex flex-col gap-4">
      <JoinState
        icon="check"
        isDone
        title={t('sent.heading')}
        text={t(answer.acknowledged ? 'sent.body' : 'sent.bodyWithoutReceipt', {
          reference: answer.reference,
        })}
      />
      <div>
        <Button variant="secondary" onClick={onAgain}>
          {t('sent.again')}
        </Button>
      </div>
    </div>
  );
}

/**
 * The words at the left: the title, the lead and the two notes.
 *
 * @returns the band's left column
 */
function ContactIntro() {
  const { t } = useTranslation('contact');
  return (
    <>
      <JoinBandTitle lines={[t('titleLine1'), t('titleLine2')]} lead={t('lead')} />
      <JoinNotes
        notes={[
          { title: t('notes.reportTitle'), text: t('notes.reportText') },
          { title: t('notes.timeTitle'), text: t('notes.timeText') },
        ]}
      />
    </>
  );
}

/**
 * The card: the heading, the form or "Message sent", then "Other ways".
 *
 * @returns the card's contents
 */
function ContactCard() {
  const { t, i18n } = useTranslation('contact');
  const form = useContactForm();
  const language = interfaceLanguageOf(i18n.language);
  return (
    <>
      <h2 id="contact-form-heading" className="m-0 type-title text-ink-heading">
        {t('form.heading')}
      </h2>
      {form.sent !== null ? (
        <MessageSent answer={form.sent} onAgain={form.reset} />
      ) : (
        form.isSenderKnown && (
          <ContactForm
            sender={form.sender ?? null}
            language={language}
            isSending={form.isSending}
            failure={form.failure}
            onSend={form.send}
          />
        )
      )}
      <ContactOtherWays />
    </>
  );
}

/**
 * Renders the page.
 *
 * @returns the Contact us screen
 */
export function ContactPage() {
  const { i18n } = useTranslation();
  registerContactTranslations(i18n);
  const { t } = useTranslation('contact');
  // SEO-FIX-5: "Contactează-ne · Întrebări despre cont și date · SiteName", 50 to 60 characters.
  const searchTitle = useSearchTitle(t('pageName'), 'contact');
  return (
    <>
      <title>{searchTitle}</title>
      <JoinBand intro={<ContactIntro />} card={<ContactCard />} cardLabel={t('form.heading')} />
    </>
  );
}
