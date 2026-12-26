/**
 * CaseKeptTextPanel: "Text when it was reported" on a case page, and "Text now" when it changed since
 * (story S1-E10-40; the words and the order are Nora's, SAFETY, 26 Dec 2026).
 *
 * A person can change or delete what they wrote after a report. The case keeps the words, so the
 * moderator reads what was reported: every kept version, oldest first, each with its day and report.
 * A bold line says "Changed after the report" or "Deleted after the report", in words and never only
 * by colour, with the reminder that a change proves no bad intent. An older case has no copy: the
 * panel says so and shows the text of now.
 * Words are plain text: no Markdown, no live link, no picture (Nora, point 9), so a kept chapter can't
 * bring a removed picture back.
 * Who shows it: CasePage, in "Reported content". What it needs: useCaseKeptText().
 */
import { useTranslation } from 'react-i18next';

import { Notice } from '@/components/ui/Notice';

import type { CaseKeptText, KeptLine, KeptVersion } from '../api/caseKeptText';
import type { CaseKeptTextState } from '../hooks/useCaseKeptText';
import { keptAtText, wordsToShow } from '../lib/keptText';

/** From this many characters a text, such as a chapter, scrolls in a box of its own. */
const longWordsFrom = 2000;

/**
 * One named text. A long one, such as a chapter, scrolls in its own box, which the keyboard reaches.
 *
 * @param props.line - the text and its name
 * @returns the name with the words
 */
function NamedWords({ line }: { line: KeptLine }) {
  const { t, i18n } = useTranslation('moderation');
  // A private message is named by who wrote it and when; the reported one says so in words.
  const name =
    line.message === null
      ? t(`keptText.fields.${line.field}`)
      : `@${line.message.fromHandle}, ${keptAtText(line.message.sentAt, i18n.language)}`;
  const isLong = line.words.length > longWordsFrom;
  const words = (
    <p dir="auto" className="m-0 max-w-none type-body break-words whitespace-pre-line text-ink">
      {wordsToShow(line, t)}
    </p>
  );
  return (
    <div className="flex flex-col gap-1">
      <p className="m-0 flex flex-wrap gap-2 type-meta font-semibold text-ink-heading">
        <span>{name}</span>
        {line.message?.isReported === true && (
          <span className="text-destructive">{t('message.reported')}</span>
        )}
      </p>
      {isLong ? (
        <div role="region" aria-label={name} tabIndex={0} className="max-h-96 overflow-y-auto">
          {words}
        </div>
      ) : (
        words
      )}
    </div>
  );
}

/**
 * All named texts of one moment.
 *
 * @returns the texts, one under the other
 */
function Words({ lines }: { lines: KeptLine[] }) {
  return (
    <div className="flex flex-col gap-4 rounded-card border border-border bg-paper p-4">
      {lines.map((line, place) => (
        <NamedWords key={place} line={line} />
      ))}
    </div>
  );
}

/**
 * One kept version under its day and its report.
 *
 * @returns a list item
 */
function Version({ version }: { version: KeptVersion }) {
  const { t, i18n } = useTranslation('moderation');
  return (
    <li className="flex flex-col gap-2">
      <p className="m-0 type-meta text-ink-muted">
        {t('keptText.keptOn', {
          when: keptAtText(version.keptAt, i18n.language),
          reference: version.reference,
        })}
      </p>
      <Words lines={version.lines} />
    </li>
  );
}

/**
 * The text as it is now, under its heading.
 *
 * @returns the heading and the words
 */
function TextNow({ lines }: { lines: KeptLine[] }) {
  const { t } = useTranslation('moderation');
  return (
    <>
      <h2 className="m-0 type-subheading text-ink-heading">{t('keptText.now')}</h2>
      <Words lines={lines} />
    </>
  );
}

/**
 * What a case without a copy says: an older one, or one whose copy failed.
 *
 * @returns the line, and the text of now when there is one
 */
function NoCopy({ text }: { text: CaseKeptText }) {
  const { t } = useTranslation('moderation');
  const isGone = text.isDeleted || text.now.length === 0;
  return (
    <>
      <p className="m-0 text-ink-muted">{t(isGone ? 'keptText.noCopyGone' : 'keptText.noCopy')}</p>
      {!isGone && <Words lines={text.now} />}
    </>
  );
}

/**
 * The kept versions, what happened since, and the text of now after a change.
 *
 * @returns the panel's body
 */
function KeptVersions({ text }: { text: CaseKeptText }) {
  const { t } = useTranslation('moderation');
  const isDifferent = text.hasChanged || text.isDeleted;
  return (
    <>
      {isDifferent && (
        <div className="flex flex-col gap-1">
          <p className="m-0 font-semibold text-ink-heading">
            {t(text.isDeleted ? 'keptText.deleted' : 'keptText.changed')}
          </p>
          <p className="m-0 text-ink-muted">{t('keptText.decideHint')}</p>
        </div>
      )}
      <ol
        aria-labelledby="case-kept-text-heading"
        className="m-0 flex list-none flex-col gap-4 p-0"
      >
        {text.versions.map((version) => (
          <Version key={version.id} version={version} />
        ))}
      </ol>
      {text.hasChanged && !text.isDeleted && text.now.length > 0 && <TextNow lines={text.now} />}
    </>
  );
}

/**
 * Renders the panel.
 *
 * @param props.kept - the case's texts, from useCaseKeptText()
 * @returns the panel, or null while the case keeps no texts, so the page looks as it did before
 */
export function CaseKeptTextPanel({ kept }: { kept: CaseKeptTextState }) {
  const { t } = useTranslation('moderation');
  if (kept.hasFailed) return <Notice tone="error">{t('keptText.loadFailed')}</Notice>;
  const { text } = kept;
  if (text === null) return null;
  const hasCopy = text.versions.length > 0;
  return (
    <section
      aria-labelledby="case-kept-text-heading"
      className="flex flex-col gap-4 rounded-card border border-border bg-surface p-4"
    >
      <h2 id="case-kept-text-heading" className="m-0 type-subheading text-ink-heading">
        {t(hasCopy ? 'keptText.heading' : 'keptText.now')}
      </h2>
      {hasCopy ? <KeptVersions text={text} /> : <NoCopy text={text} />}
    </section>
  );
}
