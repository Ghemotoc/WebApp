/**
 * PlayCastList: a play's characters as a list, "MARA sings alto, sixteen" (bundle LAYOUTS-3;
 * board B16-ReaderPlay, the Characters box).
 *
 * Each name is drawn like a speaker's name in the text (Inter 600, small capitals, the heading
 * colour) with its note after it in the story's font. It is a description list, so a screen reader
 * pairs each name with its note. The names are in the story's language (WCAG 3.1.2). With
 * `columns`, the list runs in two columns from 600 px, filled down then across as the board draws
 * it; in the panel it stays one column.
 * Who uses it: PlayCastBox (at the start of the chapter) and ChapterCharactersPlace (the panel).
 */
import type { CastMember } from '@/schemas/playCast';
import { cn } from '@/lib/utils';
import { languageAttributes } from '@/lib/text-direction';

/** What the list needs. */
export interface PlayCastListProps {
  /** The characters, in the writer's order. */
  cast: CastMember[];
  /** The story's language. */
  language: string;
  /** True for two columns from 600 px. */
  columns?: boolean;
}

/**
 * Renders the list.
 *
 * @param props - the cast, the story's language and the column choice
 * @returns the description list
 */
export function PlayCastList({ cast, language, columns = false }: PlayCastListProps) {
  return (
    <dl
      {...languageAttributes(language)}
      className={cn('m-0 grid gap-x-8 gap-y-2', columns && 'sm:grid-flow-col sm:grid-cols-2')}
      style={
        columns ? { gridTemplateRows: `repeat(${Math.ceil(cast.length / 2)}, auto)` } : undefined
      }
    >
      {cast.map((member) => (
        <div key={member.name} className="flex min-w-0 flex-wrap items-baseline gap-x-2">
          <dt className="tmc-play-cast-name">{member.name}</dt>
          {member.note !== '' && (
            <dd className="m-0 min-w-0 font-story type-body text-ink">{member.note}</dd>
          )}
        </div>
      ))}
    </dl>
  );
}
