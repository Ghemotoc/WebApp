/**
 * A text field in the apps gets each typed letter back before the next drawing (S1-E16-77). That works
 * when a page reads the words with collectTyped(). A new form that reads them with the plain collector
 * looks the same on Android, and on an iPhone the keyboard is told about a change twice.
 *
 * Who calls it: `npm test`. What it reads: the shared pages of the apps.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { describe, expect, it } from 'vitest';

const pagesFolder = 'apps/kotlin/shared/ui/src/commonMain/kotlin/tech/ghemotoc/ui';

/** States that a field only looks at, to lock itself or to show a problem. Nobody types in them. */
const withoutTypedWords = ['AtlasSaving', 'JoiningClass', 'NewStoryFacts', 'Int'];

/** Words that a button sets, and nobody types. */
const setByAButton = ['pickedCountry', 'pickedTopic', 'suggestion'];

const files = new Map(
  readdirSync(pagesFolder, { recursive: true, encoding: 'utf8' })
    .filter((file) => file.endsWith('.kt'))
    .map((file) => [file, readFileSync(join(pagesFolder, file), 'utf8')] as const),
);

/** What stands between the bracket at `start` and the one that closes it. */
function insideBrackets(text: string, start: number): string {
  let depth = 0;
  for (let at = start; at < text.length; at += 1) {
    if (text[at] === '(') depth += 1;
    if (text[at] === ')') depth -= 1;
    if (depth === 0) return text.slice(start + 1, at);
  }
  return '';
}

/** The types of the values that a page hands to its fields: `state` in `EmailField(state.email)`. */
function typesInFields(text: string): string[] {
  return [...text.matchAll(/(?<![\w.]|fun )\w*(?:Field|FieldBox)\(/g)].flatMap((field) => {
    const before = text.slice(0, field.index);
    const values = insideBrackets(text, field.index + field[0].length - 1).matchAll(
      /(?<![\w.])(\w+)\.\w+/g,
    );
    return [...values].flatMap(([, name]) => {
      const type = [...before.matchAll(new RegExp(`(?<!\\w)${name}: ([A-Z]\\w*)`, 'g'))].at(-1);
      return type?.[1] ?? [];
    });
  });
}

/** The states that hold typed words: the folder, and the name under which a page reads them. */
const typedStates = (() => {
  const types = new Set([...files.values()].flatMap(typesInFields));
  return [...files].flatMap(([file, text]) =>
    [...text.matchAll(/val (\w+): StateFlow<(?:ScreenState<)?(\w+)/g)]
      .map(([, name = '', type = '']) => ({ folder: dirname(file), name, type }))
      .filter(
        ({ name, type }) =>
          types.has(type) && !withoutTypedWords.includes(type) && !setByAButton.includes(name),
      ),
  );
})();

describe('words that somebody types in the apps', () => {
  it('finds the forms, so that the next test checks something', () => {
    expect(typedStates.map((state) => state.type)).toEqual(
      expect.arrayContaining(['LogInState', 'JoinState', 'ChatWriting', 'CommentActing']),
    );
  });

  it('every form reads its typed words with collectTyped()', () => {
    const late = typedStates.filter(({ folder, name }) => {
      const pages = [...files].filter(([file]) => dirname(file) === folder).map(([, text]) => text);
      return !pages.some((text) => text.includes(`.${name}.collectTyped()`));
    });
    expect(late).toEqual([]);
  });
});
