/**
 * StorySettingsSide: the left column of Story settings (bundle NEWLOOK-7a, board D07): the
 * breadcrumb (Writing / the story / Story settings), the page's heading, the menu of its boxes
 * and a small preview of the story as readers will see it, all staying in view from 1024 px while
 * the boxes scroll.
 *
 * The menu is a list of links to the boxes' ids; the box nearest the top of the window is marked
 * (aria-current and the Revolver fill), followed with an IntersectionObserver. The preview reads
 * the form's answers, so it changes as the writer types, before anything is saved.
 * Who uses it: StorySettingsPage. What it calls: WritingBreadcrumb, DrawnCover,
 * automaticCoverFor().
 */
import { useEffect, useState } from 'react';
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { automaticCoverFor } from '@/components/covers/automaticCover';
import { DrawnCover } from '@/components/covers/DrawnCover';
import { cn } from '@/lib/utils';

import type { MyStory } from '../api/stories';
import type { StoryAnswers } from '../hooks/storyAnswers';

import { WritingBreadcrumb } from './WritingBreadcrumb';

/** The boxes in the board's order: each one's id and the key of its name. */
const SETTINGS_BOXES = [
  { id: 'settings-basics', key: 'basics' },
  { id: 'settings-cover', key: 'cover' },
  { id: 'settings-rating', key: 'rating' },
  { id: 'settings-comments', key: 'comments' },
  { id: 'settings-status', key: 'status' },
  { id: 'settings-where', key: 'where' },
  { id: 'settings-languages', key: 'languages' },
  { id: 'settings-delete', key: 'delete' },
] as const;

/**
 * The id of the box at the top of the window, followed as the page scrolls.
 *
 * @returns the id; the first box's until the observer has answered
 */
function useCurrentBox(): string {
  const [current, setCurrent] = useState<string>(SETTINGS_BOXES[0].id);
  useEffect(() => {
    // A box counts as current while it crosses the band 96 px to 40% down the window.
    const observer = new IntersectionObserver(
      (entries) => {
        const seen = entries.filter((entry) => entry.isIntersecting);
        const first = seen[0];
        if (first !== undefined) setCurrent(first.target.id);
      },
      { rootMargin: '-96px 0px -60% 0px' },
    );
    for (const box of SETTINGS_BOXES) {
      const element = document.getElementById(box.id);
      if (element !== null) observer.observe(element);
    }
    return () => observer.disconnect();
  }, []);
  return current;
}

/** The menu of boxes. */
function SettingsMenu() {
  const { t } = useTranslation('writing');
  const current = useCurrentBox();
  return (
    <nav aria-label={t('settingsNav.label')}>
      <ul className="m-0 flex list-none flex-col gap-1 p-0">
        {SETTINGS_BOXES.map((box) => {
          const isCurrent = box.id === current;
          return (
            <li key={box.id}>
              <a
                href={`#${box.id}`}
                aria-current={isCurrent ? 'location' : undefined}
                className={cn(
                  'flex min-h-11 items-center rounded-field px-4 type-label no-underline',
                  isCurrent
                    ? 'bg-chip-on font-semibold text-chip-on-text'
                    : 'text-ink hover:bg-tint',
                )}
              >
                {t(`settingsNav.${box.key}`)}
              </a>
            </li>
          );
        })}
      </ul>
    </nav>
  );
}

/** The small preview: the cover, the title, "Ongoing · Young Adult · 3 chapters" and a note. */
function SettingsPreview(props: { story: MyStory; answers: StoryAnswers; penName: string }) {
  const { t } = useTranslation('writing');
  const { answers } = props;
  const shownTitle = answers.title.trim() === '' ? t('cover.untitled') : answers.title;
  const facts = [
    t(`status.${answers.completionStatus}`),
    t(`rating.${answers.rating}`),
    t('settingsNav.chapterCount', { count: props.story.chapters.length }),
  ].join(' · ');
  return (
    <aside
      aria-labelledby="settings-preview-heading"
      className="flex flex-col gap-3 rounded-card border border-border bg-page p-6"
    >
      <h2 id="settings-preview-heading" className="m-0 eyebrow">
        {t('settingsNav.preview')}
      </h2>
      <div className="flex items-start gap-3">
        <DrawnCover
          title={shownTitle}
          penName={props.penName}
          choice={
            answers.cover.kind === 'drawn' ? answers.cover : automaticCoverFor(answers.storyId)
          }
          size="tile"
          className="w-20 shrink-0"
        />
        <div className="flex min-w-0 flex-col gap-1">
          <p className="m-0 type-card-title break-words text-ink-heading">{shownTitle}</p>
          <p className="m-0 type-meta text-ink-muted">{facts}</p>
          <p className="m-0 type-meta text-ink">{t('settingsNav.previewNote')}</p>
          <Link to={`/s/${props.story.slug}`} className="type-meta text-link underline">
            {t('storyCard.seePage')}
          </Link>
        </div>
      </div>
    </aside>
  );
}

/** What the column needs. */
export interface StorySettingsSideProps {
  story: MyStory;
  answers: StoryAnswers;
  penName: string;
}

/**
 * Renders the column.
 *
 * @returns the breadcrumb, the heading, the menu and the preview
 */
export function StorySettingsSide({ story, answers, penName }: StorySettingsSideProps) {
  const { t } = useTranslation('writing');
  return (
    <div className="flex min-w-0 flex-col gap-6 min-[1024px]:sticky min-[1024px]:top-24">
      <div className="flex flex-col gap-3">
        <WritingBreadcrumb
          crumbs={[
            { label: t('breadcrumb.writing'), to: '/write' },
            { label: story.title, to: `/write/s/${story.slug}/chapters` },
            { label: t('settings.heading') },
          ]}
        />
        {/* A long German word breaks with a hyphen inside the narrow column (S1-E18-37). */}
        <h1 className="m-0 type-display hyphens-auto wrap-break-word text-ink-heading">
          {t('settings.heading')}
        </h1>
      </div>
      <SettingsMenu />
      <SettingsPreview story={story} answers={answers} penName={penName} />
    </div>
  );
}
