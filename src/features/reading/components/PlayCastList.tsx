/**
 * PlayCastList: a play's characters as a list, "MARA sings alto, sixteen" (bundle LAYOUTS-3;
 * board B16-ReaderPlay, the Characters box).
 *
 * Each row is the name, drawn like a speaker's name in the text (Inter 600, small capitals, the
 * heading colour), in its own column, then the note in Inter 15/24, muted, with a line between rows
 * (the kit's `.cast`, NEWLOOK-5b). It is a description list, so a screen reader pairs each name
 * with its note. The names are in the story's language (WCAG 3.1.2). With `columns` (the box at
 * the start of the chapter) the names' column is 160 px from 600 px; in the panel it is 112 px.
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
    <dl {...languageAttributes(language)} className="m-0 flex flex-col">
      {cast.map((member) => (
        <div
          key={member.name}
          className="flex min-w-0 gap-4 border-b border-border py-2 last:border-b-0"
        >
          <dt className={cn('tmc-play-cast-name w-28 shrink-0', columns && 'sm:w-40')}>
            {member.name}
          </dt>
          <dd className="m-0 min-w-0 type-body text-ink-muted">{member.note}</dd>
        </div>
      ))}
    </dl>
  );
}
