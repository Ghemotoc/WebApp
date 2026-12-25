/**
 * MarketingFields: the writer's own notes on the Marketing page (story S1-E17-29: "one place for
 * my back-cover blurb, comparable titles, hooks and keywords, query pitch and launch notes";
 * "when I edit any field, then it saves by itself"; redrawn by user stories bundle 6, story 6.13,
 * board E32: "The pitch and Getting it out are private notes that save by themselves; the logline
 * and route are shared with At a glance, and the genre and audience come from the story").
 *
 * Two groups of fields on the paper, as board E32 draws them (NEWLOOK-8b). "The pitch": a line
 * saying where the logline, route, genre and audience are written (At a glance and the story, so
 * they are not repeated here), then the blurb with its count across the width, comparable titles
 * and hooks and keywords side by side from 600 px, the query pitch across the width, and "Use on
 * the story page". "Getting it out": the launch notes, then the writer's own details and "Add
 * detail" (GAPS-2b; the board doesn't draw them, docs/board-fixes.md).
 * Who uses it: MarketingPage. What it calls: the saveNote prop (useStoryMarketing),
 * PlanTextField, UseBlurbOnStoryPage and MarketingDetails.
 */
import type { ReactNode } from 'react';

import { storyPageBlurbLength, type MarketingNotes } from '../api/marketing';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { MarketingDetails } from './MarketingDetails';
import { PlanTextField } from './PlanTextField';
import { UseBlurbOnStoryPage } from './UseBlurbOnStoryPage';

/** What the fields need. */
export interface MarketingFieldsProps {
  slug: string;
  notes: MarketingNotes;
  /** Saves one note; throws when it can't. */
  saveNote: (field: keyof MarketingNotes, value: string) => Promise<void>;
}

/**
 * The longest each note may be. The blurb stops at the story page's own limit, so "Use on the
 * story page" can always copy it (board E32 counts it: "102 of 600 characters"; the story page
 * takes 500). The database's own limits are higher (story_marketing's checks).
 */
const noteLengths: Record<keyof MarketingNotes, number> = {
  back_cover_blurb: storyPageBlurbLength,
  comparable_titles: 1000,
  hooks_keywords: 1000,
  query_pitch: 3000,
  launch_notes: 5000,
};

/** The notes that are one line (board E32 draws them as single-line boxes). */
const oneLineNotes: ReadonlyArray<keyof MarketingNotes> = ['comparable_titles', 'hooks_keywords'];

/**
 * One note's box, saving by itself.
 *
 * @returns a PlanTextField with the note's label, hint and length
 */
function NoteField({
  field,
  notes,
  saveNote,
  hint,
  placeholder,
}: {
  field: keyof MarketingNotes;
  notes: MarketingNotes;
  saveNote: MarketingFieldsProps['saveNote'];
  hint?: string | ((value: string) => string);
  placeholder?: string;
}) {
  const { t } = useAtlasTranslation();
  return (
    <PlanTextField
      id={`atlas-marketing-${field}`}
      label={t(`marketing.fields.${field}`)}
      hint={hint ?? t(`marketing.hints.${field}`)}
      placeholder={placeholder}
      isMultiline={!oneLineNotes.includes(field)}
      maxLength={noteLengths[field]}
      savedValue={notes[field]}
      save={async (value) => saveNote(field, value)}
    />
  );
}

/**
 * One group of fields on the paper: a Literata heading (the kit's h-3, 24/30) and its fields,
 * 16 px apart.
 *
 * @returns a section named by its heading
 */
function FieldGroup({
  id,
  heading,
  children,
}: {
  id: string;
  heading: string;
  children: ReactNode;
}) {
  return (
    <section aria-labelledby={id} className="flex min-w-0 flex-col gap-4">
      <h2 id={id} className="m-0 font-heading type-heading font-semibold text-ink-heading">
        {heading}
      </h2>
      {children}
    </section>
  );
}

/**
 * Renders the two groups.
 *
 * @returns "The pitch" and "Getting it out", 32 px apart
 */
export function MarketingFields({ slug, notes, saveNote }: MarketingFieldsProps) {
  const { t, i18n } = useAtlasTranslation();
  const numbers = new Intl.NumberFormat(i18n.language);
  // The blurb's line counts what is typed against the story page's limit (board E32).
  const blurbHint = (value: string) =>
    t('marketing.hints.back_cover_blurb', {
      count: value.length,
      countText: numbers.format(value.length),
      max: numbers.format(storyPageBlurbLength),
    });
  const fields = { notes, saveNote };
  return (
    <div className="flex min-w-0 flex-col gap-8">
      <FieldGroup id="atlas-marketing-pitch-heading" heading={t('marketing.pitchHeading')}>
        <p className="m-0 max-w-none type-meta text-ink-muted">{t('marketing.sharedHint')}</p>
        {/* Board E32 (.afg): two columns 24 px apart from 600 px, the long notes across both. */}
        <div className="grid min-w-0 grid-cols-1 gap-x-6 gap-y-4 sm:grid-cols-2">
          <div className="min-w-0 sm:col-span-2">
            <NoteField field="back_cover_blurb" hint={blurbHint} {...fields} />
            {/* Under the text it copies, not under the query pitch (S1-E17-36). */}
            <UseBlurbOnStoryPage slug={slug} blurb={notes.back_cover_blurb} />
          </div>
          <NoteField field="comparable_titles" {...fields} />
          <NoteField field="hooks_keywords" {...fields} />
          <div className="min-w-0 sm:col-span-2">
            <NoteField
              field="query_pitch"
              hint=""
              placeholder={t('marketing.placeholders.query_pitch')}
              {...fields}
            />
          </div>
        </div>
      </FieldGroup>
      <FieldGroup id="atlas-marketing-launch-heading" heading={t('marketing.launchHeading')}>
        <NoteField field="launch_notes" {...fields} />
        <MarketingDetails slug={slug} />
      </FieldGroup>
    </div>
  );
}
