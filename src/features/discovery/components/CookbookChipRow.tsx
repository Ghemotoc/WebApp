/**
 * CookbookChipRow: the chips on the genre pages of Cookery, Crafts and making, Home and garden
 * and Food and drink (COOK-4e, board K06b): Recipes, How-to, Vegetarian and Under 30 min.
 *
 * Each chip switches on and off (aria-pressed and a tick, never colour alone; the Chip rule).
 * With any chip on, the page lists only books with a published recipe or how-to chapter that
 * passes every chip; Recipes and How-to together take either kind. The sort stays in the filter
 * bar beside it (Newest, Most read and the rest).
 * Who shows it: StoryListPage (ListBody), only on those four genre pages. What it calls:
 * lib/cookbookChips.ts; the page's onChange writes the chips into the address (?cook=).
 */
import { Chip } from '@/components/ui/Chip';

import type { ListRequest } from '../api/storyLists';
import { cookbookChips, toggledCookbookChip } from '../lib/cookbookChips';
import { useDiscoveryTranslation } from '../registerDiscoveryTranslations';

/** What the row needs. */
export interface CookbookChipRowProps {
  request: ListRequest;
  onChange: (next: ListRequest) => void;
}

/**
 * Renders the chips as one labelled group that wraps on a narrow screen.
 *
 * @returns the group
 */
export function CookbookChipRow({ request, onChange }: CookbookChipRowProps) {
  const { t } = useDiscoveryTranslation();
  const current = request.cookbookChips ?? [];
  return (
    <div role="group" aria-label={t('cookbooks.chipsLabel')} className="flex flex-wrap gap-2">
      {cookbookChips.map((chip) => (
        <Chip
          key={chip}
          isPressed={current.includes(chip)}
          onPressedChange={() =>
            onChange({ ...request, cookbookChips: toggledCookbookChip(current, chip) })
          }
        >
          {t(`cookbooks.chips.${chip}`)}
        </Chip>
      ))}
    </div>
  );
}
