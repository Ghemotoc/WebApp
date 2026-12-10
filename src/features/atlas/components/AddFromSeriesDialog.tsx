/**
 * AddFromSeriesDialog: "Add from the series" on a book's Characters and Story world pages (story
 * PREMIUM-2b, board E42: "Add from the series picks series items this book does not use yet").
 *
 * A quiet button beside the page's main one opens a dialog in the middle of the screen. It lists
 * the series characters (or Story world entries) this book doesn't use yet, each with its name,
 * a meta line (the role or the start of the text, and the book it was made in) and Add. Added,
 * the item leaves the list and joins the book's list behind the dialog. Once premium closes, a
 * free writer pressing Add sees the Premium note (board E44), as the database refuses with the
 * hint "premium".
 * Who uses it: CharactersPage and BiblePage, only for a book in a series. What it calls: Sheet,
 * useSeriesItemsToAdd and useSeriesItemChangers (series_items_to_add(), use_series_item()).
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { MetaLine } from '@/components/ui/MetaLine';
import { Notice } from '@/components/ui/Notice';
import { Sheet } from '@/components/ui/Sheet';
import { PremiumNote } from '@/features/premium/components/PremiumNote';

import { refusalHintOf } from '../api/checkedAnswer';
import type { SeriesItemToAdd } from '../api/seriesItems';
import { useSeriesItemChangers, useSeriesItemsToAdd } from '../hooks/useSeriesItems';
import { useAtlasTranslation } from '../registerAtlasTranslations';

/** Which items the dialog offers. */
type AddKind = 'character' | 'entry';

/** What went wrong with the last Add, if anything. */
type Refusal = 'none' | 'premium' | 'other';

/** One item's row: the name, the meta line and Add. */
function ItemRow({ item, onAdd }: { item: SeriesItemToAdd; onAdd: () => void }) {
  const { t } = useAtlasTranslation();
  // A character's role comes first in bold; an entry has no role, only the start of its text.
  const roleFacts =
    item.role === null ? [] : [{ text: t(`characters.role.${item.role}`), kind: 'state' as const }];
  return (
    <li className="flex min-w-0 items-center gap-3 border-t border-hairline py-3 first:border-t-0">
      <div className="flex min-w-0 flex-1 flex-col gap-1">
        <span className="type-body font-semibold wrap-anywhere text-ink-heading">{item.name}</span>
        <MetaLine
          facts={[
            ...roleFacts,
            { text: item.summary },
            { text: t('series.items.add.madeIn', { title: item.bookTitle }) },
          ]}
        />
      </div>
      <Button
        variant="secondary"
        aria-label={t('series.items.add.addLabel', { name: item.name })}
        onClick={onAdd}
      >
        {t('series.items.add.add')}
      </Button>
    </li>
  );
}

/** The list inside the dialog, read when the dialog opens. */
function ItemsToAdd({ storySlug, kind }: { storySlug: string; kind: AddKind }) {
  const { t } = useAtlasTranslation();
  const { items, loadFailed } = useSeriesItemsToAdd(storySlug, true);
  const { addToBook } = useSeriesItemChangers(storySlug);
  const [refusal, setRefusal] = useState<Refusal>('none');

  /** Adds one item, or says why it couldn't. */
  async function add(itemId: string) {
    setRefusal('none');
    try {
      await addToBook(kind, itemId);
    } catch (error: unknown) {
      setRefusal(refusalHintOf(error) === 'premium' ? 'premium' : 'other');
    }
  }

  // Step 1: a failed read, then the wait.
  if (loadFailed) return <Notice tone="error">{t('series.items.add.loadFailed')}</Notice>;
  if (items === undefined) return null;
  // Step 2: only the kind this page lists.
  const offered = items.filter((item) => item.kind === kind);
  return (
    <div className="flex min-w-0 flex-col gap-3">
      <p className="m-0 type-meta">{t('series.items.add.lead')}</p>
      {offered.length === 0 ? (
        <p className="m-0 type-body text-ink-muted">{t('series.items.add.none')}</p>
      ) : (
        <ul
          aria-label={
            kind === 'character' ? t('series.items.add.characters') : t('series.items.add.entries')
          }
          className="m-0 list-none p-0"
        >
          {offered.map((item) => (
            <ItemRow key={item.id} item={item} onAdd={() => void add(item.id)} />
          ))}
        </ul>
      )}
      <div aria-live="polite">
        {refusal === 'premium' && <PremiumNote sentence={t('series.premiumNote')} />}
        {refusal === 'other' && <Notice tone="error">{t('series.items.add.failed')}</Notice>}
      </div>
    </div>
  );
}

/**
 * Renders "Add from the series" and its dialog.
 *
 * @param props.storySlug - the book open now
 * @param props.kind - 'character' on Characters, 'entry' on Story world
 * @returns the quiet button, and the dialog while it is open
 */
export function AddFromSeriesButton({ storySlug, kind }: { storySlug: string; kind: AddKind }) {
  const { t } = useAtlasTranslation();
  const [isOpen, setIsOpen] = useState(false);
  return (
    <>
      <Button variant="secondary" onClick={() => setIsOpen(true)}>
        <ActionIcon name="folder" />
        {t('series.items.add.button')}
      </Button>
      <Sheet
        isOpen={isOpen}
        onClose={() => setIsOpen(false)}
        title={t('series.items.add.button')}
        placement="centre"
      >
        {isOpen && <ItemsToAdd storySlug={storySlug} kind={kind} />}
      </Sheet>
    </>
  );
}
