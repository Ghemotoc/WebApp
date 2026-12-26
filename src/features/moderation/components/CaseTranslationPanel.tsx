/**
 * CaseTranslationPanel: "Translate" on a case page, and the original with its English
 * translation side by side (story S1-E18-04, part 2).
 *
 * Nothing is translated until the moderator presses the button. The original stays on the page, and the
 * panel says that a machine made the translation and warns when it may leave something out (Sam,
 * SECURITY, 24 Dec 2026: a member's text can give the model an order). When the service
 * doesn't answer, it says so: the case can still be decided. The button is hidden while the switch
 * case_translation is off, and on a case about children's safety until that has its own switch.
 * "I read this in Firefox" (S1-E18-22) shows while the setting reports_read_in_firefox is on, on every
 * case: Firefox translates on the moderator's own computer, so no text leaves it.
 * Words are plain text, never HTML or Markdown. Staff screen: plain components.
 * Who shows it: CasePage, in "Reported content". What it needs: useCaseTranslation().
 */
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import type { TranslatedText } from '@/schemas/translateCase';

import type { CaseTranslation } from '../hooks/useCaseTranslation';

/**
 * One version of a text under its name.
 *
 * @param props.name - "Original" or "English"
 * @param props.words - the text
 * @param props.language - the language, so a screen reader reads it right; unknown for the original
 * @returns the block
 */
function Version({ name, words, language }: { name: string; words: string; language?: string }) {
  return (
    <div className="flex min-w-0 flex-col gap-1">
      <p className="m-0 type-meta font-semibold text-ink-heading">{name}</p>
      <p
        lang={language}
        dir="auto"
        className="m-0 max-w-none type-body break-words whitespace-pre-line text-ink"
      >
        {words}
      </p>
    </div>
  );
}

/**
 * What a text of the case is called.
 *
 * @param text - the text
 * @returns the key under translation.kinds
 */
function nameOf(text: TranslatedText): TranslatedText['kind'] | 'reportedMessage' | 'textNow' {
  // Of a private chat, only one message is the reported one.
  if (text.kind === 'message') return text.isReported ? 'reportedMessage' : 'message';
  // After a change, the reported text comes first and the text of now says so (S1-E10-40).
  const isItem = text.kind === 'title' || text.kind === 'text';
  return isItem && !text.isReported ? 'textNow' : text.kind;
}

/**
 * One text of the case with its two versions.
 *
 * @returns a list item
 */
function TranslatedItem({ text }: { text: TranslatedText }) {
  const { t } = useTranslation('moderation');
  const name = nameOf(text);
  return (
    <li className="flex flex-col gap-3 rounded-card border border-border bg-paper p-4">
      <p className="m-0 type-body font-semibold text-ink-heading">
        {t(`translation.kinds.${name}`)}
      </p>
      <div className="grid gap-4 lg:grid-cols-2">
        <Version name={t('translation.original')} words={text.original} />
        <Version name={t('translation.english')} words={text.en} language="en" />
      </div>
      {text.mayBeIncomplete && <Notice tone="warning">{t('translation.mayBeIncomplete')}</Notice>}
      {text.isCut && <p className="m-0 type-meta text-ink-muted">{t('translation.cut')}</p>}
    </li>
  );
}

/**
 * "I read this in Firefox": the site can't see that Firefox translated a page, so the moderator says it.
 * Once a machine translation is noted, a sentence takes the button's place.
 *
 * @param props.translation - the case's translation, from useCaseTranslation()
 * @returns the hint with its button, or the sentence
 */
function ReadInFirefox({ translation }: { translation: CaseTranslation }) {
  const { t } = useTranslation('moderation');
  if (translation.state?.translatedAt != null) {
    return <p className="m-0 text-ink">{t('translation.firefox.noted')}</p>;
  }
  return (
    <>
      <p className="m-0 text-ink-muted">{t('translation.firefox.hint')}</p>
      <div>
        <Button
          variant="secondary"
          onClick={translation.markReadInFirefox}
          disabled={translation.isMarkingFirefox}
        >
          {t('translation.firefox.mark')}
        </Button>
      </div>
      {translation.hasMarkingFailed && (
        <Notice tone="error">{t('translation.firefox.failed')}</Notice>
      )}
    </>
  );
}

/**
 * The Translate button, and the translations once they are there.
 *
 * @param props.translation - the case's translation, from useCaseTranslation()
 * @returns the hint, the button and what the service answered
 */
function TranslateHere({ translation }: { translation: CaseTranslation }) {
  const { t } = useTranslation('moderation');
  const { texts, failure, isTranslating } = translation;
  return (
    <>
      <p className="m-0 text-ink-muted">{t('translation.hint')}</p>
      <div>
        <Button variant="secondary" onClick={translation.translate} disabled={isTranslating}>
          {t(isTranslating ? 'translation.translating' : 'translation.translate')}
        </Button>
      </div>
      {failure !== null && <Notice tone="error">{t(`translation.failures.${failure}`)}</Notice>}
      {texts !== null && (
        <>
          <Notice tone="info">{t('translation.machine')}</Notice>
          <ul
            aria-label={t('translation.heading')}
            className="m-0 flex list-none flex-col gap-3 p-0"
          >
            {texts.map((text, place) => (
              <TranslatedItem key={place} text={text} />
            ))}
          </ul>
        </>
      )}
    </>
  );
}

/**
 * Renders the panel.
 *
 * @param props.translation - the case's translation, from useCaseTranslation()
 * @returns the panel, or null when neither the button nor Firefox is offered
 */
export function CaseTranslationPanel({ translation }: { translation: CaseTranslation }) {
  const { t } = useTranslation('moderation');
  const { state } = translation;
  if (translation.hasStateFailed) {
    return <Notice tone="error">{t('translation.stateFailed')}</Notice>;
  }
  if (state === null || !(state.isOffered || state.isFirefoxOffered)) return null;
  return (
    <section
      aria-labelledby="case-translation-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-4"
    >
      <h2 id="case-translation-heading" className="m-0 type-subheading text-ink-heading">
        {t('translation.heading')}
      </h2>
      {state.isOffered && <TranslateHere translation={translation} />}
      {state.isFirefoxOffered && <ReadInFirefox translation={translation} />}
    </section>
  );
}
