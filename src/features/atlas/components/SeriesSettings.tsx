/**
 * SeriesSettings: "Series settings" on the series Atlas (story PREMIUM-2a, board E40): rename the
 * series, show its page to readers or not, take a book out (the story keeps its own Atlas) and
 * delete the series (the books stay, each a story of its own; asked twice). Every setting works
 * after a downgrade too: only making a series and adding a book are premium.
 * Who uses it: SeriesAtlasPage. What it calls: the page's change(), TextInput, SwitchRow,
 * TwoStepDelete.
 */
import { useState } from 'react';
import { useNavigate } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { Notice } from '@/components/ui/Notice';
import { SwitchRow } from '@/components/ui/SwitchRow';
import { TextInput } from '@/components/ui/TextInput';

import type { SeriesAtlas, seriesChangers } from '../api/series';
import { useAtlasTranslation } from '../registerAtlasTranslations';

import { TwoStepDelete } from './TwoStepDelete';

/** The changes the page offers, as useSeriesAtlas() gives them. */
type Change = (
  apply: (changers: ReturnType<typeof seriesChangers>) => Promise<void>,
) => Promise<void>;

/** What happened to the last change: nothing yet, saved, or a failure. */
type ChangeState = 'idle' | 'saved' | 'failed';

/** The name box with Save name. */
function RenameForm({ atlas, change }: { atlas: SeriesAtlas; change: Change }) {
  const { t } = useAtlasTranslation();
  const [name, setName] = useState(atlas.series.name);
  const [state, setState] = useState<ChangeState>('idle');
  return (
    <form
      className="flex flex-col gap-3"
      onSubmit={(event) => {
        event.preventDefault();
        setState('idle');
        change((changers) => changers.rename(name))
          .then(() => setState('saved'))
          .catch(() => setState('failed'));
      }}
    >
      <TextInput
        id="series-settings-name"
        label={t('series.dialog.name')}
        maxLength={120}
        value={name}
        onChange={(event) => setName(event.target.value)}
      />
      <ButtonRow>
        <Button type="submit" variant="secondary">
          {t('series.settingsPanel.save')}
        </Button>
      </ButtonRow>
      <div aria-live="polite">
        {state === 'saved' && <Notice tone="success">{t('series.settingsPanel.saved')}</Notice>}
        {state === 'failed' && <Notice tone="error">{t('series.changeFailed')}</Notice>}
      </div>
    </form>
  );
}

/** One "Take out" per book, with the line that the story keeps its own Atlas. */
function TakeOutBooks({ atlas, change }: { atlas: SeriesAtlas; change: Change }) {
  const { t } = useAtlasTranslation();
  return (
    <div className="flex flex-col gap-2">
      <ul className="m-0 flex list-none flex-col gap-2 p-0">
        {atlas.books.map((book) => (
          <li key={book.storyId} className="flex min-w-0 items-center gap-3">
            <span className="min-w-0 flex-1 type-body break-words">{book.title}</span>
            <Button
              variant="text"
              aria-label={t('series.settingsPanel.removeLabel', { title: book.title })}
              onClick={() => void change((changers) => changers.removeStory(book.storyId))}
            >
              {t('series.settingsPanel.remove')}
            </Button>
          </li>
        ))}
      </ul>
      <p className="m-0 type-meta">{t('series.settingsPanel.removeNote')}</p>
    </div>
  );
}

/**
 * Renders the settings.
 *
 * @param props.atlas - the series and its books
 * @param props.change - runs one change and refreshes the page
 * @returns the settings box
 */
export function SeriesSettings({ atlas, change }: { atlas: SeriesAtlas; change: Change }) {
  const { t } = useAtlasTranslation();
  const navigate = useNavigate();
  return (
    <section
      id="series-settings"
      aria-labelledby="series-settings-heading"
      className="flex max-w-xl flex-col gap-6 rounded-card border border-border bg-surface p-6"
    >
      <h2 id="series-settings-heading" className="m-0 type-heading text-ink-heading">
        {t('series.atlas.settings')}
      </h2>
      <RenameForm atlas={atlas} change={change} />
      <SwitchRow
        label={t('series.settingsPanel.showToReaders')}
        isOn={atlas.series.showsOnReaderPage}
        onToggle={() =>
          void change((changers) => changers.setShownToReaders(!atlas.series.showsOnReaderPage))
        }
      />
      {atlas.books.length > 0 && <TakeOutBooks atlas={atlas} change={change} />}
      <TwoStepDelete
        buttonLabel={t('series.settingsPanel.delete')}
        question={t('series.settingsPanel.deleteConfirm', { name: atlas.series.name })}
        yesLabel={t('series.settingsPanel.deleteYes')}
        keepLabel={t('series.settingsPanel.deleteNo')}
        failedMessage={t('series.changeFailed')}
        onDelete={async () => {
          await change((changers) => changers.remove());
          await navigate('/plan');
          return null;
        }}
      />
    </section>
  );
}
