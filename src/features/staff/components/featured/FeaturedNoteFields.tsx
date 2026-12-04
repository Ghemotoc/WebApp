/**
 * FeaturedNoteFields: staff's short note on one Featured pick, in English and Romanian (story
 * S1-E11-52, STAFF-7; staff redesign approved by Robert, 27 Nov 2026).
 *
 * "Note" under a pick opens two fields of up to 140 characters each, with a counter. Discover's
 * Featured band shows the note under the story in the reader's language, labelled as ours; with
 * no note in that language nothing shows. These are staff's words about the story, never the
 * writer's: the writer's own text is never changed (CLAUDE.md rule 18).
 * Who shows it: FeaturedPickList, under each pick. What it calls: the onChange it is given
 * (useFeaturedPicks.setNote); the note is sent with the list on Save.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { TextInput } from '@/components/ui/TextInput';

import { featuredNoteMaximumLength, type FeaturedNote } from '../../api/featured';

/** The two languages a note is written in. */
const noteLanguages = ['en', 'ro'] as const;

/** What the fields need. */
interface FeaturedNoteFieldsProps {
  storyId: string;
  /** The story's title, for the button's name ("Note for Ghost Lights"). */
  title: string;
  note: FeaturedNote;
  onChange: (note: FeaturedNote) => void;
}

/**
 * Renders the Note button and, once opened, the two fields.
 *
 * @returns the note's controls
 */
export function FeaturedNoteFields({ storyId, title, note, onChange }: FeaturedNoteFieldsProps) {
  const { t } = useTranslation('staff');
  // Step 1: open from the start when the pick already has a note, so staff see it.
  const [isOpen, setIsOpen] = useState(note.en !== '' || note.ro !== '');
  const fieldsId = `featured-note-${storyId}`;
  return (
    <div className="flex flex-col gap-3 pl-8">
      <div>
        <Button
          variant="text"
          aria-expanded={isOpen}
          aria-controls={fieldsId}
          aria-label={t('featured.note.toggleLabel', { title })}
          onClick={() => setIsOpen(!isOpen)}
        >
          {t('featured.note.toggle')}
        </Button>
      </div>
      {/* Step 2: one field per language, each with its counter. */}
      <div id={fieldsId} hidden={!isOpen} className="flex flex-col gap-3">
        <p className="m-0 type-meta text-ink-muted">{t('featured.note.hint')}</p>
        {noteLanguages.map((language) => (
          <div key={language} className="flex flex-col gap-1">
            <TextInput
              id={`${fieldsId}-${language}`}
              lang={language}
              label={t(`featured.note.label.${language}`)}
              maxLength={featuredNoteMaximumLength}
              value={note[language]}
              onChange={(event) => onChange({ ...note, [language]: event.target.value })}
            />
            <p className="m-0 type-meta text-ink-muted">
              {t('featured.note.counter', {
                count: note[language].length,
                limit: featuredNoteMaximumLength,
              })}
            </p>
          </div>
        ))}
      </div>
    </div>
  );
}
