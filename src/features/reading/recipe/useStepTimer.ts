/**
 * useStepTimer: one step's timer in the recipe reader (COOK-2b, board K01: "Start 12 min"). It
 * counts down from the step's minutes, can pause and carry on, and when it ends it says
 * "12 min done", plays one short calm tone where the browser allows sound, and stops: it never
 * moves on by itself (board K03's rule, kept here too).
 *
 * The end is worked out from the clock, not by counting ticks, so a timer stays right when the
 * browser slows a background tab.
 * Who calls it: RecipeStepTimer. What it calls: setInterval and the Web Audio API.
 */
import { useEffect, useState } from 'react';

/** Where a timer is. */
export type StepTimerPhase = 'idle' | 'running' | 'paused' | 'done';

/** The timer's state and its one action. */
export interface StepTimer {
  phase: StepTimerPhase;
  /** Seconds left (the whole time before it starts, 0 when done). */
  secondsLeft: number;
  /** Starts, pauses or carries on, depending on the phase; after the end it starts again. */
  press: () => void;
}

/** One short, quiet tone (0.4 s at 660 Hz). Silent where the browser has no sound or blocks it. */
function playEndTone(): void {
  try {
    const context = new AudioContext();
    const tone = context.createOscillator();
    const volume = context.createGain();
    tone.frequency.value = 660;
    volume.gain.value = 0.08;
    tone.connect(volume).connect(context.destination);
    tone.start();
    tone.stop(context.currentTime + 0.4);
    tone.onended = () => void context.close();
  } catch {
    // No sound here: the words "12 min done" still show and are announced.
  }
}

/**
 * The timer for a step.
 *
 * @param minutes - the step's time in whole minutes
 * @returns the phase, the seconds left and press()
 */
export function useStepTimer(minutes: number): StepTimer {
  const wholeSeconds = minutes * 60;
  const [phase, setPhase] = useState<StepTimerPhase>('idle');
  const [secondsLeft, setSecondsLeft] = useState(wholeSeconds);
  const [endsAt, setEndsAt] = useState<number | null>(null);
  // While running, check the clock every half second and stop at the end.
  useEffect(() => {
    if (phase !== 'running' || endsAt === null) return;
    const interval = window.setInterval(() => {
      const left = Math.max(0, Math.ceil((endsAt - Date.now()) / 1000));
      setSecondsLeft(left);
      if (left === 0) {
        setPhase('done');
        playEndTone();
      }
    }, 500);
    return () => window.clearInterval(interval);
  }, [phase, endsAt]);
  /** One press: start, pause, carry on, or start again after the end. */
  function press() {
    if (phase === 'running') {
      setPhase('paused');
      return;
    }
    const from = phase === 'paused' ? secondsLeft : wholeSeconds;
    setSecondsLeft(from);
    setEndsAt(Date.now() + from * 1000);
    setPhase('running');
  }
  return { phase, secondsLeft, press };
}
