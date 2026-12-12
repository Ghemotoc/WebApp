/**
 * coverWriterName: the writer as a cover's label writes it (canvas V92 and V94, Robert,
 * 12 Dec 2026): the pen name when the writer chose one, otherwise the username with its @
 * ("@inkwolf"), and a classic's author as the database gives it. Never a real name.
 *
 * The database's display_name() gives the pen name or the bare handle, and story_writer_name()
 * gives a classic's author instead, so a name equal to the handle is the username and takes the @.
 * Who calls it: StoryCard's callers (ListedStoryCard, LibraryShelves), LandingCovers,
 * JoinPromptCovers, BookshelfBook and StoryCoverArt's Picture label. What it calls: nothing.
 */

/** The two names a story list gives for its writer. */
export interface WriterNames {
  handle?: string;
  displayName: string;
}

/**
 * Works out the writer's name for a cover.
 *
 * @param writer - the writer's handle and display name, as the story lists give them
 * @returns "Pen Name", or "@handle" when the writer has no pen name
 */
export function coverWriterName(writer: WriterNames): string {
  const name = writer.displayName.trim();
  // Step 1: a name that already starts with @ is written as it is.
  if (name.startsWith('@')) return name;
  // Step 2: the bare username (no pen name chosen) takes its @, so it reads as a username.
  if (writer.handle !== undefined && name === writer.handle) return `@${name}`;
  // Step 3: a pen name, or a classic's author.
  return name;
}
