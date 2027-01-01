/**
 * BlockLanguageColumn: one language's text fields of one block, with their counters (story
 * S1-E11-14 criterion 3: Romanian and English side by side; bundle CONTESTS-13a1).
 *
 * The fields and their limits come from landingFieldRules, the same table the database checks
 * before publishing, so the counter and the server agree. Each input carries its language in
 * `lang`, so a screen reader reads the Romanian words in Romanian. A hero's product picture words
 * (showcase_*, LANDING-CTA) show only once a picture is picked, so the column stays short.
 * The Plans page's plan fields carry a hint with their line format (PLANS-1), and so do the About
 * us page's lists (ABOUT-3).
 * Who shows it: BlockCard, once for each language. What it calls: CountedField from the website
 * editors.
 */
import { CountedField } from '@/features/website/components/staff/CountedField';
import type { FieldProblem } from '@/features/website/api/websiteContentStore';
import {
  landingAltLongest,
  landingFieldRules,
  type LandingBlock,
  type LandingLanguage,
} from '@/schemas/landingPages';

import { withWords, wordsOf } from '../../lib/blocks';
import { problemFor } from '../../lib/problemLabels';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';
import { languageOwnName } from '@/lib/language-names';
import { languageAttributes } from '@/lib/text-direction';

/** The longest single-line field; anything longer gets a text area. */
const longestSingleLine = 80;

/** The words of the card with a writer's choice (WhoCanReadCard). */
const whoCanReadFields: readonly string[] = [
  'showcase_alt',
  'showcase_title',
  'showcase_lines',
  'showcase_text',
];

/**
 * Says whether a field shows in the column: a hero's picture words only once it has a picture.
 *
 * @param block - the block
 * @param field - the field's name
 * @returns true when the field is drawn
 */
function isFieldShown(block: LandingBlock, field: string): boolean {
  if (!field.startsWith('showcase_')) return true;
  // The About us cover wall (ABOUT-3) draws real covers, so it needs only its description.
  if (block.showcase === 'cover_wall') return field === 'showcase_alt';
  // A product page's try box (S1-E11-92) is a block of its own with its own words.
  if (block.showcase === 'tool') return false;
  // The card with a writer's choice (S1-E20-22): its title, the choices, the line and what it shows.
  if (block.showcase === 'who_can_read') return whoCanReadFields.includes(field);
  // The Plans page's card (S1-E20-14) is only words; without them the hero has no card.
  if (block.showcase === 'words_card') return field === 'showcase_text';
  // The ball of fluff (S1-E20-16) is decoration, so nothing describes it.
  if (block.showcase === 'fluff') return false;
  return block.showcase !== undefined;
}

/**
 * The line-by-line fields (Plans page, PLANS-1; noticeboard and facts lines, LANDING-FIX-1b): each gets a hint with its format and a taller
 * box, because one line is one card item, plan or row.
 */
const lineFormatFields = new Set([
  'plans',
  'columns',
  'rows',
  'forums',
  'spaces',
  'facts',
  // ABOUT-3 (About us, lib/aboutLines.ts): one item a line, its parts split by "|".
  'values',
  'meanings',
  'fact_lines',
  'numbers',
  'sources',
  'goals',
  'stops',
  'tiles',
  'ways',
  // S1-E11-92 (product pages, lib/pictureCardLines.ts and lib/typedPlay.ts).
  'cards',
  'scene',
  // S1-E11-100 (lib/moreLinkLines.ts).
  'links',
  // S1-E11-93 (lib/atlasSample.ts).
  'areas',
  'people',
  'ties',
  // S1-E11-99 (lib/recipeSample.ts).
  'ingredients',
  'recipe_steps',
  'parts',
  // S1-E11-97 (lib/planSample.ts).
  'cast_lines',
  'sheet_lines',
  'world_names',
  'world_rules',
  'act_chapters',
  'idea_lines',
  'shared_cast',
  // S1-E11-94 (lib/readingSample.ts).
  'passage_lines',
  'classic_lines',
  // S1-E11-95 (lib/talkLines.ts).
  'talk_lines',
  'left_lines',
  'right_lines',
  'left_link',
  'right_link',
  // S1-E11-96 (lib/classLines.ts).
  'student_lines',
  'point_lines',
  // S1-E11-98 (lib/spaceLines.ts).
  'thread_lines',
  'space_rules',
  // S1-E20-22 (Where to post, lib/iconCardLines.ts): one card with an icon a line.
  'icon_lines',
]);

/** What the column needs. */
interface BlockLanguageColumnProps {
  block: LandingBlock;
  index: number;
  language: LandingLanguage;
  problems: readonly FieldProblem[];
  onChange: (block: LandingBlock) => void;
}

/**
 * Renders the column.
 *
 * @returns a fieldset with the language as its legend
 */
export function BlockLanguageColumn({
  block,
  index,
  language,
  problems,
  onChange,
}: BlockLanguageColumnProps) {
  const { t } = useLandingPageTranslation();
  return (
    <fieldset className="m-0 flex min-w-0 flex-col gap-3 border-0 p-0">
      <legend className="mb-2 p-0 type-body font-semibold text-ink">
        {languageOwnName(language)}
      </legend>
      {landingFieldRules[block.kind]
        .filter((rule) => isFieldShown(block, rule.field))
        .map((rule) => {
          // Step 1: the field's path is the one the server uses in its list of fields to fix.
          const path = `blocks.${index}.${language}.${rule.field}`;
          return (
            <CountedField
              key={rule.field}
              id={`landing-b${index}-${language}-${rule.field}`}
              label={t(`editor.fields.${rule.field}`)}
              {...languageAttributes(language)}
              value={wordsOf(block, language, rule.field)}
              limit={rule.longest}
              isMultiline={rule.longest > longestSingleLine}
              hint={
                lineFormatFields.has(rule.field) ? t(`editor.fieldHints.${rule.field}`) : undefined
              }
              rows={lineFormatFields.has(rule.field) ? 12 : undefined}
              serverProblem={problemFor(problems, path)}
              onChange={(value) => onChange(withWords(block, language, rule.field, value))}
            />
          );
        })}
      {/* Part a2a: a block with a picture needs its alt text in this language (criterion 5). */}
      {block.picture_id !== undefined && (
        <CountedField
          id={`landing-b${index}-${language}-alt`}
          label={t('editor.fields.alt')}
          hint={t('editor.picture.altHint')}
          {...languageAttributes(language)}
          value={wordsOf(block, language, 'alt')}
          limit={landingAltLongest}
          serverProblem={problemFor(problems, `blocks.${index}.${language}.alt`)}
          onChange={(value) => onChange(withWords(block, language, 'alt', value))}
        />
      )}
    </fieldset>
  );
}
