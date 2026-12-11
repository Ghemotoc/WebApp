/**
 * DownloadStoriesFirst: the "Download stories first" row of Settings › Delete account
 * (bundle IDEAS-2, part a; idea IDEA-20261101-2; redrawn as board J16's first row, NEWLOOK-12b).
 *
 * A writer leaving in a hurry can save every story before deleting the account, without leaving
 * the page: "Download first" opens a line saying what the files hold, and "Download stories" makes
 * the same files as Download my stories' defaults (every story, its chapters and its plan, as Word
 * files), shows "Making the files…" and then the ready line with Download. The rest of Delete
 * account stays as it was. Someone with no stories sees no row.
 * Who shows it: DeleteAccountSection (features/account-deletion). What it calls: useMyStories
 * (features/writing), SettingsRow (features/writing), the Download my stories hooks and
 * StoriesExportReady.
 */
import { useState } from 'react';

import { ActionIcon } from '@/components/icons/ActionIcon';
import { Button } from '@/components/ui/Button';
import { Notice } from '@/components/ui/Notice';
import { SettingsRow } from '@/features/writing/components/SettingsRow';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import type { StoriesExportChoices } from '../api/dataExport';
import {
  useLatestStoriesExport,
  useStartStoriesExport,
  useStoriesExportRun,
} from '../hooks/useStoriesExport';
import { useDataExportTranslation } from '../registerDataExportTranslations';

import { StoriesExportReady } from './StoriesExportReady';

/** Download my stories' defaults: every story, its chapters and its plan, as Word files. */
const everyStory: StoriesExportChoices = {
  storyId: null,
  chapterIds: null,
  includeChapters: true,
  includePlan: true,
  includeData: false,
  documentFormat: 'word',
};

/** The line under the button: making, failed, or the files of every story once ready. */
function FirstDownloadStatus({ hasAsked, wasReused }: { hasAsked: boolean; wasReused: boolean }) {
  const { t } = useDataExportTranslation();
  const run = useStoriesExportRun();
  const latest = useLatestStoriesExport();
  if (run.phase === 'running') {
    return (
      <p role="status" className="m-0 type-body text-ink-muted">
        {t('stories.preparing')}
      </p>
    );
  }
  if (run.phase === 'failed') return <Notice tone="error">{t('stories.failed')}</Notice>;
  // Only a copy of every story counts here, and only once asked, so an older copy of one story
  // isn't offered as "your stories".
  const copy = latest.data ?? null;
  if (!hasAsked || copy === null || copy.story_id !== null) return null;
  return <StoriesExportReady copy={copy} story={null} wasReused={wasReused} />;
}

/**
 * Renders the row, or nothing for someone without stories.
 *
 * @returns the row with its "Download first" line
 */
export function DownloadStoriesFirst() {
  const { t } = useDataExportTranslation();
  const { stories } = useMyStories();
  const { start } = useStartStoriesExport();
  const isRunning = useStoriesExportRun().phase === 'running';
  const [isOpen, setIsOpen] = useState(false);
  const [hasAsked, setHasAsked] = useState(false);
  const [wasReused, setWasReused] = useState(false);
  // Step 1: deleted stories don't count; with none left there is nothing to save.
  const hasStories = stories.some((story) => story.deletedAt === null);
  if (!hasStories) return null;

  /** Step 2: makes every story's files, or finds the unchanged ones from the last 24 hours. */
  async function downloadStories() {
    setHasAsked(true);
    setWasReused(false);
    const outcome = await start(everyStory);
    setWasReused(outcome === 'reused');
  }

  return (
    <div className="flex flex-col gap-3">
      <SettingsRow id="download-stories-first" label={t('first.heading')} hint={t('first.body')}>
        {/* The kit's quiet button opens the line under the row (board J16, .setdet). */}
        <Button
          variant="secondary"
          aria-expanded={isOpen}
          aria-controls="download-stories-first-details"
          onClick={() => setIsOpen(!isOpen)}
        >
          {t('first.button')}
        </Button>
      </SettingsRow>
      {isOpen && (
        <div id="download-stories-first-details" className="flex flex-col gap-3">
          <p className="m-0 type-body text-ink-muted">{t('first.details')}</p>
          <Button
            variant="secondary"
            className="w-fit"
            disabled={isRunning}
            onClick={() => void downloadStories()}
          >
            <ActionIcon name="download" size={20} />
            {t('first.start')}
          </Button>
          <div aria-live="polite">
            <FirstDownloadStatus hasAsked={hasAsked} wasReused={wasReused} />
          </div>
        </div>
      )}
    </div>
  );
}
