/**
 * GuessGamePage: /write/s/:storySlug/settings/guess-the-title, where a writer picks up to three
 * paragraphs of a story for the game on the home page (S1-E11-114; Robert, 25 Dec 2026; board D24 by
 * Sasha).
 *
 * "Show in the game" is the writer's yes, for this story and these paragraphs (GDPR art. 6(1)(a)), so
 * the words that say what happens stand straight above it (Laura, 25 Dec 2026). While the
 * guess_game_members switch is off, or for a writer or a story the game can't have, the page says that
 * there is nothing to pick.
 * Who shows it: the router; GuessGameRow in Story settings leads here. What it calls: useGuessGame,
 * useMyStories, PageHeader, ParagraphPicker and GuessPreview.
 */
import { useState } from 'react';
import { Link, useNavigate, useParams } from 'react-router';

import { Button } from '@/components/ui/Button';
import { ButtonRow } from '@/components/ui/ButtonRow';
import { buttonClassName } from '@/components/ui/buttonStyles';
import { Notice } from '@/components/ui/Notice';
import { PageContainer } from '@/components/ui/PageContainer';
import { PageHeader } from '@/components/ui/PageHeader';
import { PagePlaceholder } from '@/components/ui/PagePlaceholder';
import { SignInRedirect } from '@/features/auth/components/SignInRedirect';
import type { MyStory } from '@/features/writing/api/stories';
import { WritingBreadcrumb } from '@/features/writing/components/WritingBreadcrumb';
import { useMyStories } from '@/features/writing/hooks/useMyStories';

import type { GuessGameStory } from '../api/guessGame';
import { useGuessGame } from '../hooks/useGuessGame';
import { togglePick } from '../lib/picks';
import { useGuessGameTranslation } from '../registerGuessGameTranslations';

import { GuessPreview } from './GuessPreview';
import { ParagraphPicker } from './ParagraphPicker';

/** The address of the story's settings, where the page comes from and goes back to. */
const settingsAddress = (slug: string) => `/write/s/${slug}/settings`;

/** What the yes needs: whether something is picked, the save and its answer. */
interface SayYesProps {
  slug: string;
  canSave: boolean;
  save: ReturnType<typeof useGuessGame>['save'];
  onSave: () => void;
}

/** What happens with the paragraphs, then "Show in the game" and Cancel. */
function SayYes({ slug, canSave, save, onSave }: SayYesProps) {
  const { t } = useGuessGameTranslation();
  const problem = save.isError ? 'failed' : (save.data ?? null);
  return (
    <div className="flex flex-col items-start gap-4">
      <p className="m-0 type-body text-ink">{t('page.why')}</p>
      {/* Notice is an alert itself, so a screen reader says it once. */}
      {problem !== null && <Notice tone="error">{t(`page.problems.${problem}`)}</Notice>}
      <ButtonRow>
        <Button disabled={!canSave || save.isPending} onClick={onSave}>
          {save.isPending ? t('page.saving') : t('page.save')}
        </Button>
        <Link to={settingsAddress(slug)} className={buttonClassName({ variant: 'secondary' })}>
          {t('page.cancel')}
        </Link>
      </ButtonRow>
    </div>
  );
}

/** The two sides of the page, with the picks the writer makes before the yes. */
function PickAndPreview({
  story,
  game,
  save,
}: {
  story: MyStory;
  game: GuessGameStory;
  save: ReturnType<typeof useGuessGame>['save'];
}) {
  const navigate = useNavigate();
  // The picks start from what is in the game now; nothing is sent before the yes.
  const [picks, setPicks] = useState(game.picks);
  const [wantedChapter, setChapter] = useState<string | null>(null);
  const chapterCode = wantedChapter ?? game.chapters[0]?.code ?? '';
  const sayYes = () =>
    save.mutate(picks, {
      onSuccess: (refusal) => {
        if (refusal === null) void navigate(settingsAddress(story.slug));
        // The words the writer picked are gone from the chapter, so the pick starts again.
        if (refusal === 'paragraph_changed') setPicks([]);
      },
    });
  return (
    <div className="grid grid-cols-1 items-start gap-10 min-[1024px]:grid-cols-[minmax(0,1fr)_440px] min-[1024px]:gap-14">
      <ParagraphPicker
        story={story}
        chapters={game.chapters}
        chapterCode={chapterCode}
        onChapter={setChapter}
        picks={picks}
        onToggle={(paragraph) => setPicks((now) => togglePick(now, paragraph))}
      />
      <div className="flex min-w-0 flex-col gap-6 min-[1024px]:sticky min-[1024px]:top-24">
        <GuessPreview picks={picks} />
        <SayYes slug={story.slug} canSave={picks.length > 0} save={save} onSave={sayYes} />
      </div>
    </div>
  );
}

/** The heading with its way back, and the line under it while there is something to pick. */
function PageHead({ story, canPick }: { story: MyStory | undefined; canPick: boolean }) {
  const { t } = useGuessGameTranslation();
  return (
    <PageHeader
      path={
        story !== undefined && (
          <WritingBreadcrumb
            crumbs={[
              {
                label: story.title,
                to: `/write/s/${story.slug}/chapters`,
                lang: story.languageCode,
              },
              { label: t('page.settings'), to: settingsAddress(story.slug) },
              { label: t('page.heading') },
            ]}
          />
        )
      }
      title={t('page.heading')}
      line={canPick ? t('page.lead') : undefined}
    />
  );
}

/** What stands under the heading: the picking, or why there is nothing to pick. */
function PageBody({ story, state }: { story?: MyStory; state: ReturnType<typeof useGuessGame> }) {
  const { t } = useGuessGameTranslation();
  if (state.loadFailed) return <Notice tone="error">{t('page.problems.failed')}</Notice>;
  if (story === undefined || state.story?.state !== 'ready')
    return <Notice tone="info">{t('page.notFound')}</Notice>;
  return <PickAndPreview story={story} game={state.story} save={state.save} />;
}

/**
 * Renders the page.
 *
 * @returns the page, a wait, a plain message, or the log-in page for a visitor
 */
export function GuessGamePage() {
  const { t } = useGuessGameTranslation();
  const { storySlug = '' } = useParams();
  const state = useGuessGame(storySlug);
  const writing = useMyStories();
  if (!state.isKnown || !writing.isKnown) return <PagePlaceholder shape="text" />;
  if (!state.isSignedIn) return <SignInRedirect />;
  const story = writing.stories.find((one) => one.slug === storySlug);
  return (
    <PageContainer className="tmc-rise flex flex-col gap-10 pt-6 pb-16 lg:pt-12 lg:pb-20">
      <title>
        {story === undefined ? t('page.heading') : t('page.documentTitle', { story: story.title })}
      </title>
      <PageHead story={story} canPick={state.story?.state === 'ready'} />
      <PageBody story={story} state={state} />
    </PageContainer>
  );
}
