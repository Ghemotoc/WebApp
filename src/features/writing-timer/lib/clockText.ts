/**
 * Writes the timer's time (story S1-E3-30, boards D30 and D32).
 *
 * Who uses it: TimerRow. What it calls: nothing.
 */

/**
 * Seconds as a clock: "18:42", and with hours "1:05:09".
 *
 * @param seconds - whole seconds
 * @returns the time with two digits for minutes and seconds
 */
export function clockText(seconds: number): string {
  const twoDigits = (value: number) => String(value).padStart(2, '0');
  const hours = Math.floor(seconds / 3600);
  const minutes = Math.floor((seconds % 3600) / 60);
  const minutesAndSeconds = `${twoDigits(minutes)}:${twoDigits(seconds % 60)}`;
  return hours === 0 ? minutesAndSeconds : `${String(hours)}:${minutesAndSeconds}`;
}

/** Stands in for the time while the sentence around it is cut. */
const TIME_PLACE = '|';

/**
 * The words before and after the time, which is drawn larger than they are. Some languages write
 * "18:42 left", others "Noch 18:42".
 *
 * @param write - writes the sentence with the text it is given in place of the time
 * @returns the words on each side, either of them possibly empty
 */
export function wordsAroundTime(write: (time: string) => string): {
  before: string;
  after: string;
} {
  const [before = '', after = ''] = write(TIME_PLACE).split(TIME_PLACE);
  return { before: before.trim(), after: after.trim() };
}
