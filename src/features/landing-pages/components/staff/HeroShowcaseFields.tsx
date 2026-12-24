/**
 * HeroShowcaseFields: the hero's product picture and its direct button in the landing page
 * editor (bundle LANDING-CTA; boards A10d to A10g).
 *
 * The picture is one of the four we draw (the editor, the reader at night, a forum thread or a
 * class space), or none; once staff pick one, the language columns show the picture's words
 * (showcase_alt and the rest), and the database asks for its description in both languages
 * before publishing (landing_block_extra_problems()). A product page picks "Try box" instead: the
 * page's first try box moves into the hero (S1-E11-92). "The button opens the link for visitors
 * too" skips Sign up first, for a page whose next step needs no account (Start reading, Write to
 * us).
 * Who shows it: BlockSharedFields, under the hero's link. What it calls: Select and the problem
 * labels; nothing on the server.
 */
import { Select } from '@/components/ui/Select';
import type { FieldProblem } from '@/features/website/api/websiteContentStore';
import { landingShowcaseKinds, type LandingBlock } from '@/schemas/landingPages';

import { problemFor } from '../../lib/problemLabels';
import { useLandingPageTranslation } from '../../registerLandingPageTranslations';

/** What the fields need. */
interface HeroShowcaseFieldsProps {
  block: LandingBlock;
  index: number;
  problems: readonly FieldProblem[];
  onChange: (block: LandingBlock) => void;
}

/** The drop-down's value for "no picture". */
const noShowcase = 'none';

/**
 * Turns the drop-down's value into the block's field: one of the four kinds, or left out.
 *
 * @param block - the hero as it is now
 * @param value - the chosen option
 * @returns the hero with its new picture kind
 */
function withShowcase(block: LandingBlock, value: string): LandingBlock {
  const kind = landingShowcaseKinds.find((each) => each === value);
  // "No picture" takes the field off the block, so the saved content stays as it was before.
  const next: LandingBlock = { ...block };
  delete next.showcase;
  if (kind !== undefined) next.showcase = kind;
  return next;
}

/**
 * Renders the picture drop-down and the direct button switch.
 *
 * @returns the two fields
 */
export function HeroShowcaseFields({ block, index, problems, onChange }: HeroShowcaseFieldsProps) {
  const { t } = useLandingPageTranslation();
  const switchId = `landing-b${index}-button-direct`;
  const problem = problemFor(problems, `blocks.${index}.showcase`);
  // Step 1: the options, "No picture" first, then the four drawings.
  const options = [
    { value: noShowcase, label: t('editor.showcase.none') },
    ...landingShowcaseKinds.map((kind) => ({ value: kind, label: t(`editor.showcase.${kind}`) })),
  ];
  return (
    <div className="flex flex-col gap-3">
      <Select
        id={`landing-b${index}-showcase`}
        label={t('editor.fields.showcase')}
        isLabelAbove
        placement="form"
        value={block.showcase ?? noShowcase}
        options={options}
        isInvalid={problem !== null}
        onChange={(value) => onChange(withShowcase(block, value))}
      />
      {problem !== null && (
        <p className="m-0 type-body text-destructive">{t('editor.problems.showcase_unknown')}</p>
      )}
      {/* Step 2: whether visitors go straight to the link instead of Sign up first. */}
      <label
        htmlFor={switchId}
        className="inline-flex min-h-6 items-center gap-2 type-body text-ink"
      >
        <input
          id={switchId}
          type="checkbox"
          className="h-5 w-5"
          checked={block.button_direct === true}
          onChange={(event) => onChange({ ...block, button_direct: event.target.checked })}
        />
        {t('editor.buttonDirect')}
      </label>
    </div>
  );
}
