/**
 * ShowcaseForum: a forum thread drawn small for the Together page's hero (bundle LANDING-CTA;
 * board A10f, kit `.pq`, `.pcm`): the forum's path and the number of replies, the thread's title,
 * the quoted line everyone is talking about in Literata, the replies as bubbles (the writer's own
 * reply on the right in raspberry) and the thread's actions in the meta type.
 * Every word comes from the hero's showcase_* fields.
 * Who shows it: LandingShowcase. What it calls: showcaseLinesOf and ShowcaseBubble.
 */
import { showcaseLinesOf, type ShowcaseWords } from '../../lib/showcaseLines';

import { ShowcaseBubble } from './ShowcaseBubble';

/**
 * Renders the forum drawing.
 *
 * @param props.words - the picture's words
 * @returns the drawing
 */
export function ShowcaseForum({ words }: { words: ShowcaseWords }) {
  const replies = showcaseLinesOf(words.lines);
  return (
    <div className="flex flex-col gap-3 bg-surface-inner p-6">
      {/* Step 1: where the thread is and how many replies it has. */}
      <div className="flex flex-wrap items-center gap-2 border-b border-hairline pb-3">
        <span className="min-w-0 flex-1 type-meta text-ink-muted wrap-anywhere">{words.label}</span>
        {words.status !== '' && (
          <span className="type-meta font-semibold text-ink-heading">{words.status}</span>
        )}
      </div>
      {/* Step 2: the thread's title and the line it quotes. */}
      {words.title !== '' && (
        <p className="m-0 type-card-title text-ink-heading wrap-anywhere">{words.title}</p>
      )}
      {words.text !== '' && (
        <p className="m-0 rounded-field bg-tint px-4 py-3 font-story type-long text-ink-heading wrap-anywhere">
          {words.text}
        </p>
      )}
      {/* Step 3: the replies, then the thread's actions. */}
      {replies.map((reply, position) => (
        <ShowcaseBubble key={`${String(position)}-${reply.name}`} line={reply} />
      ))}
      {words.meta !== '' && (
        <p className="m-0 border-t border-hairline pt-3 type-meta text-ink-muted">{words.meta}</p>
      )}
    </div>
  );
}
