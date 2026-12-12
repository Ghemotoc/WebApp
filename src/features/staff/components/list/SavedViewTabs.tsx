/**
 * SavedViewTabs: the row of view tabs above a staff list (story S1-E11-54, STAFF-6; staff
 * redesign approved by Robert, 27 Nov 2026).
 *
 * Every list starts with two shared views that everyone sees (the queue: "Open" and "Claimed by
 * me"); after them come the person's own saved views. A tab applies its filters; the tab whose
 * filters match the list's is pressed (aria-pressed), so a screen reader hears which view is on.
 * "Save view" names the current filters as a new tab for this person only. While one of their
 * own views is on, Rename and Delete sit beside it; Delete happens at once with "Deleted. Undo".
 * Who shows it: a staff list page, above its filters. What it calls: useSavedViews.
 */
import { useState } from 'react';
import { useTranslation } from 'react-i18next';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';

import type { SavedView, SavedViewList } from '../../api/staffPreferences';
import { useSavedViews } from '../../hooks/useSavedViews';
import { viewMatches } from '../../lib/savedViews';

import { SavedViewNameForm } from './SavedViewNameForm';

/** What the tabs need. */
export interface SavedViewTabsProps {
  /** Which list this is, which keys the saved views. */
  list: SavedViewList;
  /** The two shared views, names already translated. */
  sharedViews: SavedView[];
  /** The list's choices now, as texts. */
  current: Record<string, string>;
  /** Puts a view's choices on the list. */
  onApply: (filters: Record<string, string>) => void;
}

/**
 * The tabs themselves: one pressed button per view.
 *
 * @returns the list of views
 */
function ViewButtons({
  views,
  current,
  onApply,
}: { views: SavedView[] } & Pick<SavedViewTabsProps, 'current' | 'onApply'>) {
  const { t } = useTranslation('staff');
  return (
    <nav aria-label={t('list.views.label')}>
      <ul className="m-0 flex list-none flex-wrap gap-2 p-0">
        {views.map((view) => (
          <li key={view.id}>
            {/* Board S02 (NEWLOOK-14): a small tab-like button; the view on is the selected fill. */}
            <Button
              variant="secondary"
              size="small"
              aria-pressed={viewMatches(view, current)}
              onClick={() => onApply(view.filters)}
            >
              {view.name}
            </Button>
          </li>
        ))}
      </ul>
    </nav>
  );
}

/** Which form is open under the tabs, if any. */
type OpenForm = 'none' | 'save' | 'rename';

/**
 * Renders the tabs, the Save view button and, for an own view, Rename and Delete.
 *
 * @returns the views row
 */
export function SavedViewTabs({ list, sharedViews, current, onApply }: SavedViewTabsProps) {
  const { t } = useTranslation('staff');
  const saved = useSavedViews(list);
  const [openForm, setOpenForm] = useState<OpenForm>('none');
  const ownOn = saved.views.find((view) => viewMatches(view, current)) ?? null;
  return (
    <div className="flex flex-col gap-3">
      {/* Step 1: shared views first, then the person's own; the matching one is pressed. */}
      <ViewButtons views={[...sharedViews, ...saved.views]} current={current} onApply={onApply} />
      {/* Step 2: save, and for an own view, rename and delete. */}
      {openForm === 'none' && (
        <ButtonRow>
          {!saved.isFull && (
            <Button variant="text" onClick={() => setOpenForm('save')}>
              {t('list.views.save')}
            </Button>
          )}
          {ownOn !== null && (
            <>
              <Button variant="text" onClick={() => setOpenForm('rename')}>
                {t('list.views.rename', { name: ownOn.name })}
              </Button>
              <Button variant="text" onClick={() => void saved.deleteView(ownOn.id)}>
                {t('list.views.delete', { name: ownOn.name })}
              </Button>
            </>
          )}
        </ButtonRow>
      )}
      {/* Step 3: the name form, in place. */}
      {openForm !== 'none' && (
        <SavedViewNameForm
          startName={openForm === 'rename' && ownOn !== null ? ownOn.name : ''}
          submitLabel={
            openForm === 'save' ? t('list.views.saveSubmit') : t('list.views.renameSubmit')
          }
          onCancel={() => setOpenForm('none')}
          onSubmit={(name) => {
            setOpenForm('none');
            if (openForm === 'rename' && ownOn !== null) void saved.renameView(ownOn.id, name);
            else void saved.saveView(name, current);
          }}
        />
      )}
      {saved.saveFailed && <Notice tone="error">{t('list.views.saveFailed')}</Notice>}
    </div>
  );
}
