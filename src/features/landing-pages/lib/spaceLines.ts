/**
 * spaceLines: reads the threads of the Book clubs page's space (S1-E11-98), which staff type in the
 * page editor's plain text box, one a line: "title | pen name | what stands beside it" ("pinned",
 * "last reply today"). The space's rules are plain lines (planLines).
 * landing_space_problems() checks the same format before publishing. A line in the wrong format is
 * left out here, so a draft's preview never breaks.
 * Who calls it: TrySpaceBlock and server/landing-words.ts. What it calls: planLines.
 */
import { planLines } from './planBlocks';

/** One thread of the sample space. */
export interface SampleThread {
  title: string;
  starter: string;
  state: string;
}

/**
 * Reads the threads.
 *
 * @param words - the thread_lines field
 * @returns the threads in order
 */
export function parseSampleThreads(words: string): SampleThread[] {
  return planLines(words)
    .map((line) => line.split('|').map((part) => part.trim()))
    .map(([title = '', starter = '', state = '']) => ({ title, starter, state }))
    .filter((thread) => thread.title !== '' && thread.starter !== '');
}
