/**
 * NamesListFiles: download what a language lacks as a CSV file, and load a filled-in file (story
 * S1-E18-16), so a translator can write the names outside the staff site.
 *
 * Who shows it: NamesByLanguage. What it calls: lib/namesListCsv.ts to write and read the file,
 * downloadCsv() and onLoad, which stores the names. The database checks every name again.
 */
import { useState, type ChangeEvent } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { downloadCsv } from '@/features/staff/lib/downloadCsv';
import { languageNameIn } from '@/lib/language-names';

import type { NameToWrite, WrittenName } from '../../api/namesToWrite';
import { namesListText, parseNamesList } from '../../lib/namesListCsv';

/** What the two controls need. */
interface NamesListFilesProps {
  languageCode: string;
  missing: NameToWrite[];
  isSaving: boolean;
  onLoad: (names: WrittenName[]) => void;
}

/**
 * Renders the controls.
 *
 * @returns the Download button and the file field, with what is wrong with a file
 */
export function NamesListFiles({ languageCode, missing, isSaving, onLoad }: NamesListFilesProps) {
  const { t, i18n } = useTranslation('tagsAdmin');
  const [problem, setProblem] = useState<string | null>(null);

  /** Reads the chosen file and sends its names, or says why it can't be used. */
  async function handleFile(event: ChangeEvent<HTMLInputElement>) {
    const field = event.target;
    const file = field.files?.[0];
    if (file === undefined) return;
    let text: string;
    try {
      text = await file.text();
    } catch {
      setProblem('unreadable');
      return;
    } finally {
      // Empty the field, so the same file can be picked again after a correction.
      field.value = '';
    }
    const list = parseNamesList(text, languageCode);
    setProblem(list.isValid ? null : list.problem);
    if (list.isValid) onLoad(list.names);
  }

  return (
    <div className="flex flex-col gap-4">
      {missing.length > 0 && (
        <div>
          <Button
            variant="secondary"
            onClick={() =>
              downloadCsv(namesListText(missing, languageCode), `names-${languageCode}.csv`)
            }
          >
            {t('byLanguage.download')}
          </Button>
        </div>
      )}
      <label className="flex flex-col gap-1 type-label text-ink-heading">
        {t('byLanguage.load')}
        <input
          type="file"
          accept=".csv,text/csv"
          disabled={isSaving}
          aria-describedby="names-list-hint"
          className="type-body"
          onChange={(event) => void handleFile(event)}
        />
      </label>
      <p id="names-list-hint" className="m-0 type-meta">
        {t('byLanguage.loadHint')}
      </p>
      {problem !== null && (
        <Notice tone="error">
          {t(`byLanguage.fileProblems.${problem}`, {
            language: languageNameIn(languageCode, i18n.language),
          })}
        </Notice>
      )}
    </div>
  );
}
