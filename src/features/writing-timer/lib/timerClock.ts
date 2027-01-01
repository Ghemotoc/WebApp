/**
 * The writing timer's clock as plain values (story S1-E3-30; boards D29 to D32).
 *
 * Every time is worked out from the computer's clock (Date.now()), never by counting ticks, so the
 * timer is right when a tab or the whole computer slept in between (rule 10 of the drawing).
 * Nothing here is saved: the clock lives in the page's memory and goes with it.
 * Who uses it: useWritingTimer and useTimerSeconds. What it calls: nothing.
 */

/** What the writer set in the panel. */
export interface TimerSettings {
  kind: 'countdown' | 'stopwatch';
  /** The countdown's length, 1 to 180; the stopwatch ignores it. */
  minutes: number;
  /** Words to write, or null without a target. */
  wordTarget: number | null;
  /** A short tone when a countdown ends. Off unless the writer switches it on. */
  hasSound: boolean;
}

/** A timer that was started. */
export interface TimerClock {
  settings: TimerSettings;
  status: 'running' | 'paused' | 'ended';
  /** When the current stretch started, in clock milliseconds; read only while running. */
  runningSince: number;
  /** The milliseconds of the stretches before it. */
  earlierMilliseconds: number;
  /** True when a countdown ran out, false when the writer pressed Stop; read only once ended. */
  ranOut: boolean;
}

const MILLISECONDS_IN_A_MINUTE = 60_000;

/** Starts a clock. */
export function startClock(settings: TimerSettings, now: number): TimerClock {
  return { settings, status: 'running', runningSince: now, earlierMilliseconds: 0, ranOut: false };
}

/** A countdown's whole length in milliseconds; a stopwatch has no end. */
function lengthOf({ kind, minutes }: TimerSettings): number {
  return kind === 'countdown' ? minutes * MILLISECONDS_IN_A_MINUTE : Infinity;
}

/**
 * The time that ran, pauses left out.
 *
 * @param clock - the clock
 * @param now - the computer's time in milliseconds
 * @returns milliseconds, from 0 to the countdown's length
 */
export function millisecondsRun(clock: TimerClock, now: number): number {
  const currentStretch = clock.status === 'running' ? now - clock.runningSince : 0;
  // Never under 0: somebody may set the computer's clock back while the timer runs.
  const run = Math.max(0, clock.earlierMilliseconds + currentStretch);
  return Math.min(run, lengthOf(clock.settings));
}

/** True once a running countdown has no time left. */
export function hasRunOut(clock: TimerClock, now: number): boolean {
  return clock.status === 'running' && millisecondsRun(clock, now) >= lengthOf(clock.settings);
}

/** Stops the clock for a pause, or for good. */
function halt(clock: TimerClock, now: number, status: 'paused' | 'ended'): TimerClock {
  return { ...clock, status, earlierMilliseconds: millisecondsRun(clock, now) };
}

/** Pauses a running clock. */
export function pauseClock(clock: TimerClock, now: number): TimerClock {
  return halt(clock, now, 'paused');
}

/** Lets a paused clock go on. */
export function continueClock(clock: TimerClock, now: number): TimerClock {
  return { ...clock, status: 'running', runningSince: now };
}

/** Ends the clock: the time ran out, or the writer pressed Stop. */
export function endClock(clock: TimerClock, now: number): TimerClock {
  return { ...halt(clock, now, 'ended'), ranOut: hasRunOut(clock, now) };
}

/**
 * The seconds the row shows: what is left of a countdown, what ran on a stopwatch.
 *
 * @returns whole seconds; a countdown of 25 minutes starts at 25:00 and a stopwatch at 00:00
 */
export function secondsShown(clock: TimerClock, now: number): number {
  const run = millisecondsRun(clock, now);
  if (clock.settings.kind === 'stopwatch') return Math.floor(run / 1000);
  return Math.ceil((lengthOf(clock.settings) - run) / 1000);
}

/** The whole minutes that ran, for the result: 0 means "Less than a minute". */
export function minutesRun(clock: TimerClock): number {
  return Math.floor(clock.earlierMilliseconds / MILLISECONDS_IN_A_MINUTE);
}
