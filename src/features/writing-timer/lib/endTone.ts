/**
 * The short, quiet tone at the end of a countdown, only when the writer ticked "Sound at the end"
 * (story S1-E3-30). The same tone as the recipe reader's step timer.
 *
 * Browsers let a page make a sound only after a press, so the sound is made ready in the press on
 * Start and played when the time ends.
 * Who uses it: useWritingTimer. What it calls: the Web Audio API.
 */

/** A tone that is ready. */
export interface EndTone {
  /** Plays it once. */
  play: () => void;
  /** Lets go of the browser's sound when it isn't needed after all. */
  drop: () => void;
}

const silence: EndTone = { play: () => undefined, drop: () => undefined };

/**
 * Makes the tone ready; call it inside a press.
 *
 * @returns the tone, or silence in a browser without sound (the row and the announcement still say
 *   that the time is up)
 */
export function prepareEndTone(): EndTone {
  let context: AudioContext;
  try {
    context = new AudioContext();
  } catch {
    return silence;
  }
  const drop = () => void context.close().catch(() => undefined);
  /** 0.4 seconds at 660 Hz. */
  function play() {
    const tone = context.createOscillator();
    const volume = context.createGain();
    tone.frequency.value = 660;
    volume.gain.value = 0.08;
    tone.connect(volume).connect(context.destination);
    tone.onended = drop;
    tone.start();
    tone.stop(context.currentTime + 0.4);
  }
  return {
    // A phone may have put the sound to sleep in the meantime, so wake it first.
    play: () => void context.resume().then(play, drop),
    drop,
  };
}
