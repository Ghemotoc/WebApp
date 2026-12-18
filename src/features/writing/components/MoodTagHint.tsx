/**
 * MoodTagHint: one line under the tag box when a tag the writer typed names a mood that isn't
 * ticked yet ("#trist sounds like the mood Sad."), with a quiet button that ticks it
 * (MOODHINT-1; Robert, 17 Dec 2026, proposal 5 of the genres and tags doc).
 *
 * Why: moods are picked from a fixed list so every story uses the words people search with; a
 * writer who types #sad or #trist means the mood, and one press puts the story on the Sad pages.
 * The tag stays as typed. Nothing shows when no tag names a mood or two moods are ticked.
 *
 * Who shows it: CategoryTagsSection (story settings) and NewStoryBasicsStep (the new story
 * wizard), right under TagInput. What it calls: useMoods for the names, lib/moodFromTags.ts for
 * the match.
 */
import { useTranslation } from 'react-i18next';

import { MoodIcon } from '@/components/icons/MoodIcon';
import { Button } from '@/components/ui/Button';

import { moodName } from '../api/moods';
import { useMoods } from '../hooks/useMoods';
import { suggestedMoodFromTags } from '../lib/moodFromTags';

/** What the hint needs. */
interface MoodTagHintProps {
  /** The story's tags, as shown. */
  tags: string[];
  /** The ticked moods' slugs. */
  moodSlugs: string[];
  /** Called with the new list of moods when the writer ticks the suggested one. */
  onChange: (moodSlugs: string[]) => void;
}

/**
 * Renders the line and its button, or nothing.
 *
 * @returns the hint, or null
 */
export function MoodTagHint({ tags, moodSlugs, onChange }: MoodTagHintProps) {
  const { t, i18n } = useTranslation('writing');
  const { moods } = useMoods();
  // Step 1: the first tag that names a mood not ticked yet, while there is room for one.
  const suggestion = suggestedMoodFromTags(
    tags,
    moodSlugs,
    moods.map((mood) => mood.slug),
  );
  if (suggestion === null) return null;
  const mood = moods.find((candidate) => candidate.slug === suggestion.moodSlug);
  if (mood === undefined) return null;
  const name = moodName(mood, i18n.language);
  // Step 2: the line and the button that ticks the mood; the tag itself stays.
  return (
    <div className="flex flex-wrap items-center gap-3" aria-live="polite">
      <p className="m-0 inline-flex items-center gap-2 type-meta text-ink-muted">
        <MoodIcon moodSlug={mood.slug} size={16} />
        {t('moods.fromTag', { tag: suggestion.tag, mood: name })}
      </p>
      <Button
        type="button"
        variant="secondary"
        size="small"
        onClick={() => onChange([...moodSlugs, mood.slug])}
      >
        {t('moods.tickFromTag', { mood: name })}
      </Button>
    </div>
  );
}
