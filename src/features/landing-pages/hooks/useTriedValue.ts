/**
 * useTriedValue: what a visitor typed in a try box, kept while the page is open (S1-E11-92). The
 * English and the Romanian page are two addresses, so changing the language draws the box again;
 * the visitor's own text comes back, while an untouched box shows the new language's example.
 *
 * Nothing is stored or sent: the text lives in this tab's memory and is gone after a reload.
 * Who calls it: TryPlayBlock and RenameCastBlock. What it calls: nothing.
 */
import { useState } from 'react';

/** The typed texts, by the box's own key. */
const triedValues = new Map<string, string>();

/**
 * The box's value: what the visitor typed, else the example.
 *
 * @param key - the box's key, the same in both languages (the block's id and the field)
 * @param example - the example in the language on screen
 * @returns the value and the function that changes it
 */
export function useTriedValue(key: string, example: string): [string, (value: string) => void] {
  const [typed, setTyped] = useState(() => triedValues.get(key));
  /** Keeps the text for this tab and draws it. */
  function change(value: string) {
    triedValues.set(key, value);
    setTyped(value);
  }
  return [typed ?? example, change];
}
