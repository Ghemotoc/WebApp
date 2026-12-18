/**
 * Tests for the rule-case copier (APPS-2d): the Kotlin names, the raw-string escaping and that the
 * committed RuleCases.kt still matches contracts/rule-cases/.
 *
 * Who runs it: Vitest (npm test). What it calls: scripts/contracts/app-rule-cases.ts.
 */
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

import {
  buildRuleCasesSource,
  constantName,
  kotlinRawString,
  ruleCasesKotlinFile,
} from './app-rule-cases';

const root = process.cwd();

describe('app rule cases', () => {
  it('names each case file in Kotlin constant style', () => {
    expect(constantName('age-rules.json')).toBe('AGE_RULES');
    expect(constantName('cover-title.json')).toBe('COVER_TITLE');
  });

  it('writes a case file on one line as a Kotlin raw string', () => {
    expect(kotlinRawString('{\n  "a": 1\n}')).toBe('"""{"a":1}"""');
  });

  it('writes a dollar sign so Kotlin does not read it as a template', () => {
    expect(kotlinRawString('{"$comment":"x"}')).toBe(`"""{"\${'$'}comment":"x"}"""`);
  });

  it('keeps the committed RuleCases.kt in step with the case files', () => {
    const committed = readFileSync(join(root, ruleCasesKotlinFile), 'utf8');
    expect(committed).toBe(buildRuleCasesSource(root));
  });
});
