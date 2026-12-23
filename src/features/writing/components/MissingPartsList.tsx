/**
 * MissingPartsList: "Before publishing, fill in:" at the top of a recipe or a guide, after a
 * refused publish (COOK-2a and COOK-3a, boards K04 and K02; one shared list since COOK-QA).
 *
 * The Publish dialog closes on a refusal and focus comes here (useMissingPartsFocus), so the
 * writer lands on the list instead of on a dialog that covers it. The list takes focus but is
 * not a tab stop (tabIndex -1).
 * Who uses it: RecipeFieldsEditor and HowToFieldsEditor. What it calls: Notice.
 */
import { Notice } from '@/components/ui/Notice';

import { MISSING_PARTS_LIST_ID } from '../lib/missingPartsList';

/** What the list needs. */
export interface MissingPartsListProps {
  /** The lead, such as "Before publishing, fill in:". */
  title: string;
  /** One line for each missing part and each empty step, already translated. */
  parts: string[];
}

/**
 * Renders the list.
 *
 * @returns the notice, or nothing once every part is filled in
 */
export function MissingPartsList({ title, parts }: MissingPartsListProps) {
  if (parts.length === 0) return null;
  return (
    // The margin keeps the list clear of the sticky bar when focus scrolls to it.
    <div id={MISSING_PARTS_LIST_ID} tabIndex={-1} className="scroll-mt-24 rounded-card">
      <Notice tone="error" title={title}>
        <ul className="m-0 mt-2 pl-6">
          {parts.map((part) => (
            <li key={part}>{part}</li>
          ))}
        </ul>
      </Notice>
    </div>
  );
}
