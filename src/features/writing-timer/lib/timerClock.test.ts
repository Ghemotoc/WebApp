/**
 * The writing timer's clock, words and fields (story S1-E3-30).
 *
 * Who runs it: `npm test`.
 */
import { describe, expect, it } from 'vitest';

import { clockText, wordsAroundTime } from './clockText';
import { noteWords, wordsWritten } from './timedWords';
import {
  continueClock,
  endClock,
  hasRunOut,
  minutesRun,
  pauseClock,
  secondsShown,
  startClock,
  type TimerSettings,
} from './timerClock';
import { readMinutes, readWordTarget } from './timerFields';

const minute = 60_000;
const countdown: TimerSettings = {
  kind: 'countdown',
  minutes: 25,
  wordTarget: null,
  hasSound: false,
};
const stopwatch: TimerSettings = { ...countdown, kind: 'stopwatch' };

describe('the clock', () => {
  it('counts a countdown down from its minutes and a stopwatch up from zero', () => {
    expect(secondsShown(startClock(countdown, 1000), 1000)).toBe(25 * 60);
    expect(secondsShown(startClock(countdown, 1000), 1000 + 6 * minute)).toBe(19 * 60);
    expect(secondsShown(startClock(stopwatch, 1000), 1000 + 6 * minute)).toBe(6 * 60);
  });

  it('is right after the computer slept past the end, and never counts more than was set', () => {
    const clock = startClock(countdown, 0);
    expect(hasRunOut(clock, 25 * minute - 1)).toBe(false);
    expect(hasRunOut(clock, 300 * minute)).toBe(true);
    const ended = endClock(clock, 300 * minute);
    expect(ended.ranOut).toBe(true);
    expect(minutesRun(ended)).toBe(25);
  });

  it('leaves the pauses out', () => {
    const paused = pauseClock(startClock(stopwatch, 0), 4 * minute);
    expect(secondsShown(paused, 60 * minute)).toBe(4 * 60);
    const goingOn = continueClock(paused, 60 * minute);
    const ended = endClock(goingOn, 63 * minute);
    expect(minutesRun(ended)).toBe(7);
    expect(ended.ranOut).toBe(false);
  });

  it('can be stopped while it is paused', () => {
    const paused = pauseClock(startClock(countdown, 0), 4 * minute);
    expect(minutesRun(endClock(paused, 90 * minute))).toBe(4);
  });

  it('never shows less than zero when the computer’s clock is set back', () => {
    expect(secondsShown(startClock(stopwatch, 10 * minute), 0)).toBe(0);
    expect(secondsShown(startClock(countdown, 10 * minute), 0)).toBe(25 * 60);
  });
});

describe('the words', () => {
  it('counts only the words added since the start', () => {
    const atStart = noteWords({}, 'one', 1240);
    expect(wordsWritten(atStart)).toBe(0);
    expect(wordsWritten(noteWords(atStart, 'one', 1452))).toBe(212);
  });

  it('never goes under zero when words are deleted', () => {
    expect(wordsWritten(noteWords(noteWords({}, 'one', 100), 'one', 40))).toBe(0);
  });

  it('adds up the chapters, also after going back to the first one', () => {
    let chapters = noteWords(noteWords({}, 'one', 100), 'one', 150);
    chapters = noteWords(noteWords(chapters, 'two', 900), 'two', 910);
    expect(wordsWritten(chapters)).toBe(60);
    chapters = noteWords(noteWords(chapters, 'one', 150), 'one', 155);
    expect(wordsWritten(chapters)).toBe(65);
  });

  it('keeps the same record while nothing changes, so nothing is drawn again', () => {
    const chapters = noteWords({}, 'one', 100);
    expect(noteWords(chapters, 'one', 100)).toBe(chapters);
  });
});

describe('the fields', () => {
  it('takes whole minutes from 1 to 180', () => {
    expect(readMinutes(' 25 ')).toBe(25);
    expect(readMinutes('180')).toBe(180);
    for (const wrong of ['', '0', '181', '2.5', '-5', 'ten']) expect(readMinutes(wrong)).toBeNull();
  });

  it('takes an empty word target as no target', () => {
    expect(readWordTarget('  ')).toBeNull();
    expect(readWordTarget('500')).toBe(500);
    for (const wrong of ['0', '1.5', 'many']) expect(readWordTarget(wrong)).toBe('wrong');
  });
});

describe('the time as text', () => {
  it('writes minutes and seconds with two digits, and hours only when there are any', () => {
    expect(clockText(0)).toBe('00:00');
    expect(clockText(378)).toBe('06:18');
    expect(clockText(3909)).toBe('1:05:09');
  });

  it('finds the words on either side of the time', () => {
    expect(wordsAroundTime((time) => `${time} left`)).toEqual({ before: '', after: 'left' });
    expect(wordsAroundTime((time) => `Noch ${time}`)).toEqual({ before: 'Noch', after: '' });
  });
});
