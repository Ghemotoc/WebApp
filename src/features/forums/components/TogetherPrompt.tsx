/**
 * TogetherPrompt: the prompt of the week in Together's side column, in the yellow box of board
 * F01 (kit .foprompt; NEWLOOK-9b; approved engagement idea, 4 Dec 2026).
 *
 * The small capital line ("Prompt of the week · ends in 3 days"), the prompt in the reader's
 * language in Literata 20/28, how many writers tried it, then "Talk about the prompt", which opens
 * the Contests forum where prompts are talked about. The board's "38 talking about it in Contests"
 * needs a thread per prompt, which the database doesn't keep yet (docs/board-fixes.md), so the
 * line names only the writers. At night the box turns grey #26262B with white words (the
 * card-yellow and on-card tokens).
 * It shows only while a prompt of the week runs, and only to a signed-in member: the prompts are
 * read for members (hub_writing_prompts()), as on the Writers' hub.
 * Who shows it: ForumsPage. What it calls: useHubPrompts and daysUntilClose from the hub feature.
 */
import { Link } from 'react-router';

import { useHubPrompts } from '@/features/hub/hooks/useHubPrompts';
import { daysUntilClose } from '@/features/hub/lib/hubDates';

import { useForumsTranslation } from '../registerForumsTranslations';

/** Where prompts are talked about: the Contests forum (seeded in FORUMS-1a). */
const contestsForumAddress = '/forums/contests';

/**
 * Renders the yellow box.
 *
 * @param props.now - today, for the days left
 * @returns the box, or nothing when no prompt of the week runs or the prompts can't be read
 */
export function TogetherPrompt({ now }: { now: Date }) {
  const { t } = useForumsTranslation();
  const { prompts } = useHubPrompts();
  // Step 1: only this week's prompt belongs here; earlier ones stay on the Writers' hub.
  const prompt = prompts.find((candidate) => candidate.isCurrent);
  if (prompt === undefined) return null;
  // Step 2: the small line says how long it still runs.
  const daysLeft = daysUntilClose(prompt.endsOn, now);
  const ends = daysLeft === 0 ? t('prompt.endsToday') : t('prompt.endsIn', { count: daysLeft });
  return (
    <section
      aria-labelledby="together-prompt-heading"
      className="flex flex-col gap-2 rounded-card bg-card-yellow px-6 py-5 text-on-card"
    >
      <h2 id="together-prompt-heading" className="eyebrow m-0 text-on-card">
        {`${t('prompt.eyebrow')} · ${ends}`}
      </h2>
      <blockquote className="m-0">
        <p
          lang={prompt.wordsLanguage}
          className="m-0 type-subheading leading-7 font-normal text-on-card"
        >
          {prompt.words}
        </p>
      </blockquote>
      {/* From the first writer, so a new prompt never reads "0 writers". */}
      {prompt.writerCount > 0 && (
        <p className="m-0 type-meta text-on-card">
          {t('prompt.tried', { count: prompt.writerCount })}
        </p>
      )}
      <Link
        to={contestsForumAddress}
        className="inline-flex min-h-6 self-start type-label text-on-card underline"
      >
        {t('prompt.talk')}
      </Link>
    </section>
  );
}
