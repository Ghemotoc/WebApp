/**
 * AtlasSearchParts: "Search in", the right column of the Story Atlas search page (NEWLOOK-8b,
 * board E34: "The side column narrows the search by part, all ticked to start").
 *
 * A white box, as board E34 draws it: the heading, then a fieldset "Parts of the plan" with a
 * checkbox per part (Characters, Story world, Chapters, Questions and ideas, Timeline,
 * Marketing), every one ticked to start. Unticking a part hides its results at once; the search
 * itself doesn't run again, as every part was already searched.
 * Who uses it: AtlasSearchPage (as AtlasFrame's aside), which holds the ticked parts. What it
 * calls: lib/searchGroups.ts for the parts.
 */
import { searchParts, type SearchPart } from '../lib/searchGroups';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** What the column needs. */
export interface AtlasSearchPartsProps {
  ticked: readonly SearchPart[];
  /** Called with every part that should stay ticked. */
  onChange: (ticked: SearchPart[]) => void;
}

/**
 * Renders the column.
 *
 * @returns the white box with a checkbox per part of the plan
 */
export function AtlasSearchParts({ ticked, onChange }: AtlasSearchPartsProps) {
  const { t } = useAtlasTranslation();

  /** Ticks or unticks one part, keeping the parts in their listed order. */
  function toggle(part: SearchPart, isTicked: boolean) {
    onChange(searchParts.filter((each) => (each === part ? isTicked : ticked.includes(each))));
  }

  return (
    <section
      aria-labelledby="atlas-search-parts-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-editor-paper p-6"
    >
      <h2 id="atlas-search-parts-heading" className="m-0 type-subheading text-ink-heading">
        {t('search.side.heading')}
      </h2>
      <fieldset className="m-0 flex flex-col border-0 border-b border-border p-0 pb-4">
        <legend className="mb-1 p-0 type-label font-semibold text-ink-heading">
          {t('search.side.legend')}
        </legend>
        {searchParts.map((part) => (
          <label
            key={part}
            className="flex min-h-8 cursor-pointer items-center gap-3 type-body text-ink"
          >
            <input
              type="checkbox"
              className="size-5 shrink-0 accent-(--quiet-pressed-bg)"
              checked={ticked.includes(part)}
              onChange={(changed) => toggle(part, changed.target.checked)}
            />
            {t(`search.side.parts.${part}`)}
          </label>
        ))}
      </fieldset>
    </section>
  );
}
