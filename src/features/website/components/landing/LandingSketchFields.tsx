/**
 * LandingSketchFields: the boxes of the Recipe and How-to layouts in the home page's try-it
 * editor (S1-E11-85; the drawing Robert approved on 23 Dec 2026): Serves, Ingredients and Steps,
 * or Materials, Tools and Steps. Each line in a list box is one ingredient, tool or step.
 * Who uses it: LandingWriteSketch. What it calls: sketchFieldSpecs.
 */
import type { SketchFieldKind } from '../../lib/sketchChoices';
import { sketchFieldSpecs, type SketchFieldValues } from '../../lib/sketchFields';
import { useSketchTranslation } from '../../registerSketchTranslations';

/** A box's look: a quiet fill with no edge, on the editor's one paper color. */
const boxClass =
  'landing-field w-full resize-none rounded-field border-0 px-3 py-2 font-story type-long text-ink-heading';

/**
 * Renders the boxes.
 *
 * @param props.kind - recipe or howTo
 * @param props.values - what is typed so far
 * @param props.onChange - called with every box after each change
 * @returns the labelled boxes
 */
export function LandingSketchFields({
  kind,
  values,
  onChange,
}: {
  kind: SketchFieldKind;
  values: SketchFieldValues;
  onChange: (values: SketchFieldValues) => void;
}) {
  const { t } = useSketchTranslation();
  return (
    <div className="flex flex-col gap-3">
      {sketchFieldSpecs[kind].map(({ name, shape }) => (
        <label key={name} className="flex flex-col gap-1">
          <span className="type-meta font-semibold text-ink-muted">{t(`fields.${name}`)}</span>
          <textarea
            rows={shape === 'words' ? 1 : 2}
            value={values[name] ?? ''}
            onChange={(event) => onChange({ ...values, [name]: event.target.value })}
            className={boxClass}
          />
        </label>
      ))}
    </div>
  );
}
