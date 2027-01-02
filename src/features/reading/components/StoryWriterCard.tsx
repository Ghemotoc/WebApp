/**
 * StoryWriterCard: the writer's box at the top of the story page's side column (story S1-E5-05;
 * redrawn to board B01 in NEWLOOK-5a, kit `.wbox`).
 *
 * In the board's order, in one box: the 56 px face beside the name (a link to the profile) and
 * "Writes mystery and fantasy" (the categories of the writer's stories, the most used first); the
 * bio; "1,284 followers · 19.5k reads" (the same public totals the profile shows); the rank chip
 * "Writing rank: Storyteller" (IDEAS-3a); the 36 px Follow (S1-E6-05; not on one's own story) and
 * "See profile"; then the line on who can see the followers. "The writer" stays as a heading for
 * screen readers.
 * Who uses it: StorySideColumn. What it calls: useWriterProfile → get_writer_profile() for the
 * reads and the categories, useFollow → follow_state() for the follower total, useProfileRank →
 * profile_rank() for the rank. Each part waits quietly for its answer and is left out on an error.
 */
import { useTranslation } from 'react-i18next';
import { Link } from 'react-router';

import { MetaLine, type MetaFact } from '@/components/ui/MetaLine';
import { PersonAvatar } from '@/features/avatars/components/PersonAvatar';
import { useForumsTranslation } from '@/features/forums/registerForumsTranslations';
import { useProfileRank } from '@/features/forums/hooks/useWriterRank';
import { FollowButton } from '@/features/people/components/FollowButton';
import { useFollow } from '@/features/people/hooks/useFollow';
import { useWriterProfile } from '@/features/people/hooks/useWriterProfile';
import { hasSome } from '@/lib/publicCounts';

import type { StoryPageData } from '../api/storyPage';
import { writesLine } from '../lib/writerCategories';

/** The writer as the story page knows them. */
type StoryWriter = StoryPageData['writer'];

/**
 * "1,284 followers · 19.5k reads": the public totals, each once its answer is in
 * and from the first one on (S1-E20-02).
 *
 * @returns the line
 */
function WriterTotals({ handle, reads }: { handle: string; reads: number | null }) {
  const { t, i18n } = useTranslation('reading');
  const follow = useFollow({ kind: 'writer', handle });
  const compact = new Intl.NumberFormat(i18n.language, { notation: 'compact' });
  const whole = new Intl.NumberFormat(i18n.language);
  const facts: MetaFact[] = [];
  const followers = follow.state?.followerCount ?? null;
  if (hasSome(followers)) {
    facts.push({
      text: t('storyPage.writerFollowers', { count: followers, value: whole.format(followers) }),
    });
  }
  if (hasSome(reads)) {
    facts.push({
      text: t('storyPage.writerReads', { count: reads, value: compact.format(reads) }),
    });
  }
  return <MetaLine facts={facts} />;
}

/**
 * "Writing rank: Storyteller", in words (board B01), once the writer has a rank to show.
 *
 * @returns the line, or nothing
 */
function WritingRankLine({ handle }: { handle: string }) {
  const { t } = useTranslation('reading');
  const { t: forumsText } = useForumsTranslation();
  const rank = useProfileRank(handle).data ?? null;
  if (rank === null) return null;
  return (
    // The rank chip (kit `.rk`): 28 px, the hero fill and its line, Inter 600 13/18.
    <p
      data-testid="rank-chip"
      className="m-0 inline-flex h-7 items-center self-start rounded-field border border-hero-line bg-hero px-3 type-meta font-semibold whitespace-nowrap text-ink"
      title={forumsText('rank.chipTitle')}
    >
      {t('storyPage.writingRankLabel')} {forumsText(`rank.names.${rank.rank}`)}
    </p>
  );
}

/**
 * The picture beside the name and the "Writes …" line.
 *
 * @returns the row
 */
function WriterIdentity(props: { writer: StoryWriter; writes: string | null }) {
  const { writer, writes } = props;
  return (
    <div className="flex items-center gap-3">
      <PersonAvatar name={writer.displayName} handle={writer.handle} size="spotlight" />
      <div className="flex min-w-0 flex-col">
        <Link
          to={`/u/${encodeURIComponent(writer.handle)}`}
          className="font-heading type-subheading break-words text-ink-heading no-underline hover:underline"
        >
          {writer.displayName}
        </Link>
        {writes !== null && <p className="m-0 type-meta text-ink-muted">{writes}</p>}
      </div>
    </div>
  );
}

/**
 * Renders the card.
 *
 * @param props.writer - the story's writer
 * @param props.isOwner - true on the writer's own story, which has no Follow
 * @returns the section
 */
export function StoryWriterCard({ writer, isOwner }: { writer: StoryWriter; isOwner: boolean }) {
  const { t, i18n } = useTranslation('reading');
  const { profile } = useWriterProfile(writer.handle);
  const writes = profile === null ? null : writesLine(profile.stories, t, i18n.language);
  return (
    // The writer's box (kit `.wbox`): the box fill, 16 px round, 24 px inside. The board names
    // the writer in the box's first line, so "The writer" is a heading for screen readers only.
    <section
      aria-labelledby="story-writer-heading"
      // min-w-0 and overflow-wrap:anywhere (inherited by every line inside): a very long name,
      // bio or category with no space still breaks, so the box never pushes the page sideways
      // at 320 px (size and fit rules, rule 21; break test).
      className="flex min-w-0 flex-col gap-3 rounded-card border border-border bg-surface p-6 wrap-anywhere"
    >
      <h2 id="story-writer-heading" className="sr-only">
        {t('storyPage.writerHeading')}
      </h2>
      <WriterIdentity writer={writer} writes={writes} />
      {writer.bio !== '' && <p className="m-0 type-body break-words text-ink">{writer.bio}</p>}
      <WriterTotals handle={writer.handle} reads={profile?.counts.reads ?? null} />
      <WritingRankLine handle={writer.handle} />
      <div className="flex flex-wrap items-center gap-4">
        {!isOwner && (
          <FollowButton
            target={{ kind: 'writer', handle: writer.handle }}
            targetLabel={writer.displayName}
            size="small"
          />
        )}
        <Link
          to={`/u/${encodeURIComponent(writer.handle)}`}
          className="hit-target font-semibold text-link underline underline-offset-[3px]"
        >
          {t('storyPage.seeProfile')}
        </Link>
      </div>
      {/* Followers are counted in public, but only the writer sees who (board B01). */}
      <p className="m-0 type-meta text-ink-muted">
        {t('storyPage.followersPublicNote', { name: writer.displayName })}
      </p>
    </section>
  );
}
