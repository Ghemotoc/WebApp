/**
 * How short a username can be (story S1-E18-48): two characters in Chinese, Japanese and Korean,
 * where two characters are a whole name (作者), and three everywhere else.
 *
 * Who calls it: the sign-up rules (src/schemas/signUp.ts) and the username fields
 * (src/features/account/lib/nameRules.ts). The database decides again with the same characters, in
 * shortest_handle() (supabase/migrations/…_s1_e18_48_short_usernames.sql): keep the two in step.
 */

/** Chinese characters (々 and 〇 included), hiragana, katakana and whole Korean syllables. */
const wholeNameInTwoCharacters =
  /^[\u3005\u3007\u3041-\u3096\u30A1-\u30FA\u30FC\u3400-\u4DBF\u4E00-\u9FFF\uAC00-\uD7A3\uF900-\uFAFF\u{20000}-\u{323AF}]+$/u;

/**
 * The fewest characters this username may have.
 *
 * @param candidate - the username as typed
 * @returns 2 when every character is Chinese, Japanese or Korean, otherwise 3
 */
export function shortestHandle(candidate: string): number {
  return wholeNameInTwoCharacters.test(candidate) ? 2 : 3;
}
