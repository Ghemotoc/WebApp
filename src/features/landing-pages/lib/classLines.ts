/**
 * classLines: reads the lines of the Classes page's own blocks (S1-E11-96), which staff type in the
 * page editor's plain text boxes:
 *   class_room    student_lines  "pen name | what they did"
 *   class_points  point_lines    "chapter | pen name | points given at first"
 * and the two limits of class points, the same as the live ones (S1-E8-13: 10 a week each, at most
 * 3 for a chapter). landing_class_problems() checks the same formats before publishing. A line in
 * the wrong format is left out here, so a draft's preview never breaks.
 * Who calls it: ClassRoomBlock, ClassPointsBlock and server/landing-words.ts. What it calls:
 * planLines.
 */
import { planLines } from './planBlocks';

/** How many points a student has to give in a week. */
export const weeklyPoints = 10;

/** The most points a student may give one chapter. */
export const mostPointsPerChapter = 3;

/** One student of the sample class. */
export interface SampleStudent {
  name: string;
  state: string;
}

/** One chapter that can get points. */
export interface PointedChapter {
  title: string;
  writer: string;
  points: number;
}

/**
 * Splits a line at every "|".
 *
 * @param line - one trimmed line
 * @returns its parts, trimmed
 */
function partsOf(line: string): string[] {
  return line.split('|').map((part) => part.trim());
}

/**
 * Reads the class's students.
 *
 * @param words - the student_lines field
 * @returns the students in order
 */
export function parseStudents(words: string): SampleStudent[] {
  return planLines(words)
    .map(partsOf)
    .map(([name = '', state = '']) => ({ name, state }))
    .filter((student) => student.name !== '');
}

/**
 * Reads the chapters and the points they start with.
 *
 * @param words - the point_lines field
 * @returns the chapters in order; an unreadable number counts as 0
 */
export function parsePointedChapters(words: string): PointedChapter[] {
  return planLines(words)
    .map(partsOf)
    .map(([title = '', writer = '', points = '']) => ({
      title,
      writer,
      points: Math.min(mostPointsPerChapter, Number.parseInt(points, 10) || 0),
    }))
    .filter((chapter) => chapter.title !== '');
}

/**
 * The points left to give this week.
 *
 * @param given - the points each chapter got
 * @returns what is left of the week's points
 */
export function pointsLeft(given: readonly number[]): number {
  return weeklyPoints - given.reduce((sum, points) => sum + points, 0);
}
