/**
 * asSentence: a capital for words that may begin with a chapter's name in small letters
 * (story S1-E3-24): "the prologue is shared" → "The prologue is shared".
 * Who calls it: FirstReadersPage and StartSharing. What it calls: nothing.
 */
export function asSentence(words: string): string {
  return words.charAt(0).toUpperCase() + words.slice(1);
}
