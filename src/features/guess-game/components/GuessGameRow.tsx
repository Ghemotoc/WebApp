/**
 * GuessGameRow: "Guess the title" in Story settings, in "Comments and sharing" (S1-E11-114; board D24b
 * by Sasha, 25 Dec 2026).
 *
 * The row says what of this story is in the game on the home page, and leads to the page where the
 * writer picks the paragraphs. "Stop showing" works at once, apart from the form's Save changes, because
 * taking a yes back must be as easy as giving it (GDPR art. 7(3)). The row isn't there while the
 * guess_game_members switch is off, for a writer under 18, or for a story that can't be in the game.
 * Who shows it: StorySettingsPage. What it calls: useGuessGame.
 */
import { useRef } from 'react';
import { Trans } from 'react-i18next';
import { Link } from 'react-router';

import { Button } from '@/components/ui/Button';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { SettingsRow } from '@/features/writing/components/SettingsRow';
import { formatLocalDate } from '@/lib/local-time';

import type { GuessGameStory } from '../api/guessGame';
import { useGuessGame } from '../hooks/useGuessGame';
import { useGuessGameTranslation } from '../registerGuessGameTranslations';

/** The line under the row's name, for each state on the board. */
function RowLine({ story }: { story: GuessGameStory }) {
  const { t, i18n } = useGuessGameTranslation();
  const bold = { b: <b className="font-semibold text-ink-heading" /> };
  if (story.state === 'not_now') return t('row.notNow');
  if (story.state === 'too_short') return t('row.tooShort');
  if (story.since === null) return t('row.before');
  if (story.left > 0) {
    return (
      <>
        <Trans t={t} i18nKey="row.shown" count={story.picked} components={bold} />{' '}
        {t('row.left', { count: story.left })}
      </>
    );
  }
  const day = formatLocalDate(new Date(story.since), i18n.language);
  return (
    <Trans t={t} i18nKey="row.since" count={story.picked} values={{ day }} components={bold} />
  );
}

/** The words of the link to the page: the first time, to change, or after a chapter changed. */
function pickWords(story: GuessGameStory): 'row.pick' | 'row.again' | 'row.change' {
  if (story.since === null) return 'row.pick';
  return story.left > 0 ? 'row.again' : 'row.change';
}

/**
 * Renders the row.
 *
 * @param props.slug - the writer's story
 * @returns the row, or nothing when the choice isn't there
 */
export function GuessGameRow({ slug }: { slug: string }) {
  const { t } = useGuessGameTranslation();
  const { story, stop } = useGuessGame(slug);
  const rowRef = useRef<HTMLDivElement>(null);
  if (story === null) return null;
  // The button goes away once it worked, so the focus moves to the row, which reads its new line.
  const stopShowing = () => stop.mutate(undefined, { onSuccess: () => rowRef.current?.focus() });
  return (
    <div
      ref={rowRef}
      tabIndex={-1}
      role="group"
      aria-labelledby="guess-game-label"
      aria-describedby="guess-game-hint"
      className="flex flex-col gap-3"
    >
      <SettingsRow id="guess-game" label={t('row.label')} hint={<RowLine story={story} />}>
        {story.state === 'ready' && (
          <Link
            to={`/write/s/${slug}/settings/guess-the-title`}
            className={buttonClassName({ variant: 'secondary' })}
          >
            {t(pickWords(story))}
          </Link>
        )}
        {story.since !== null && (
          <Button variant="secondary" disabled={stop.isPending} onClick={stopShowing}>
            {t('row.stop')}
          </Button>
        )}
      </SettingsRow>
      {stop.isError && <Notice tone="error">{t('row.stopFailed')}</Notice>}
    </div>
  );
}
