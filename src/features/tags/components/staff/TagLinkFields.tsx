/**
 * TagLinkFields: two drop-downs in a staff tag row: the genre and the mood the tag stands for
 * (TAGLINKS-1; Robert, 17 Dec 2026, proposal 5 of the genres and tags doc: "staff can link a tag
 * to a genre or mood", so a story's tags add those words to its search title and keywords).
 *
 * The row opens them on the tag's saved links, else on what the database suggests (the genre most
 * of its stories carry, the mood its word names), so approving usually needs no change. Only a
 * genre open to every age is offered, because a tag can sit on a story of any rating.
 * Who shows it: TagDecisionRow. What it calls: useGenres() and useMoods() for the choices.
 */
import { useTranslation } from 'react-i18next';

import { Select, type SelectOption } from '@/components/ui/Select';
import { genreName } from '@/features/writing/api/genres';
import { moodName } from '@/features/writing/api/moods';
import { useGenres } from '@/features/writing/hooks/useGenres';
import { useMoods } from '@/features/writing/hooks/useMoods';

import type { TagLinks } from '../../api/tagStore';

/** What the fields need. */
interface TagLinkFieldsProps {
  tagId: string;
  links: TagLinks;
  onChange: (links: TagLinks) => void;
  /** The database's problem with each field ("adult", "unknown"), when it refused. */
  genreProblem?: string;
  moodProblem?: string;
}

/** The "no link" choice's value: an empty slug. */
const noLink = '';

/**
 * Renders the two drop-downs.
 *
 * @returns the genre and mood fields
 */
export function TagLinkFields({
  tagId,
  links,
  onChange,
  genreProblem,
  moodProblem,
}: TagLinkFieldsProps) {
  const { t, i18n } = useTranslation('tagsAdmin');
  const { genres } = useGenres();
  const { moods } = useMoods();
  const language = i18n.resolvedLanguage ?? 'en';
  // Step 1: the choices, "None" first; only genres open to every age.
  const none: SelectOption = { value: noLink, label: t('links.none') };
  const genreOptions = [
    none,
    ...genres
      .filter((genre) => genre.minimumRating === 'all_ages')
      .map((genre) => ({ value: genre.slug, label: genreName(genre, language) })),
  ];
  const moodOptions = [
    none,
    ...moods.map((mood) => ({ value: mood.slug, label: moodName(mood, language) })),
  ];
  // Step 2: the two fields, side by side from the small breakpoint.
  return (
    <div className="flex flex-col gap-2">
      <div className="flex flex-wrap gap-4">
        <Select
          id={`tag-${tagId}-genre`}
          label={t('links.genre')}
          isLabelAbove
          options={genreOptions}
          value={links.genreSlug ?? noLink}
          isInvalid={genreProblem !== undefined}
          onChange={(value) => onChange({ ...links, genreSlug: value === noLink ? null : value })}
        />
        <Select
          id={`tag-${tagId}-mood`}
          label={t('links.mood')}
          isLabelAbove
          options={moodOptions}
          value={links.moodSlug ?? noLink}
          isInvalid={moodProblem !== undefined}
          onChange={(value) => onChange({ ...links, moodSlug: value === noLink ? null : value })}
        />
      </div>
      <p className="m-0 type-meta text-ink-muted">{t('links.hint')}</p>
      {genreProblem !== undefined && (
        <p role="alert" className="m-0 type-meta text-destructive">
          {t(`links.problems.${genreProblem}`)}
        </p>
      )}
      {moodProblem !== undefined && (
        <p role="alert" className="m-0 type-meta text-destructive">
          {t(`links.problems.${moodProblem}`)}
        </p>
      )}
    </div>
  );
}
