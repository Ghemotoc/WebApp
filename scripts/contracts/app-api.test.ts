/**
 * Tests for the app API generator (APPS-2d): how a zod schema becomes JSON Schema and Kotlin,
 * that nothing staff reaches an app and that the committed files match their sources.
 */
import { describe, expect, it } from 'vitest';
import { z } from 'zod';
import {
  discriminatorOf,
  limitsOf,
  mergedChoices,
  readApiAllowlist,
  schemaClassName,
  schemaLines,
  shapeKey,
  staleApiFiles,
  toJsonSchema,
  type NamedSchema,
} from './app-api';

const root = process.cwd();

/** Wraps a zod schema the way the generator loads one. */
function named(exportName: string, schema: z.ZodType): NamedSchema {
  return {
    file: 'sample',
    exportName,
    className: schemaClassName(exportName),
    schema: toJsonSchema(schema),
  };
}

describe('the app API allowlist', () => {
  it('refuses a staff schema, because staff never reach an app', () => {
    const text = JSON.stringify({ schemas: { sponsors: ['staffCampaignSchema'] } });
    expect(() => readApiAllowlist(text)).toThrow(/staff/);
  });

  it('refuses a name that is not a schema', () => {
    const text = JSON.stringify({ schemas: { contact: ['contactTopics'] } });
    expect(() => readApiAllowlist(text)).toThrow(/isn't a schema/);
  });

  it('refuses the same class twice', () => {
    const text = JSON.stringify({ schemas: { a: ['noteSchema'], b: ['noteSchema'] } });
    expect(() => readApiAllowlist(text)).toThrow(/twice/);
  });
});

describe('a zod schema in Kotlin', () => {
  it('names the class after the export without Schema', () => {
    expect(schemaClassName('contactRequestSchema')).toBe('ContactRequest');
  });

  it('writes required, optional, defaulted and constant fields the way the server reads them', () => {
    const schema = z.object({
      title: z.string().min(1).max(40),
      note: z.string().default(''),
      handle: z.string().optional(),
      acceptsTerms: z.literal(true),
    });
    const kotlin = schemaLines(named('noteSchema', schema), new Map()).join('\n');
    expect(kotlin).toContain('data class Note(');
    expect(kotlin).toContain('    val title: String,');
    expect(kotlin).toContain('    val note: String = "",');
    expect(kotlin).toContain('    val handle: String? = null,');
    expect(kotlin).toContain('    @EncodeDefault val acceptsTerms: Boolean = true,');
    expect(kotlin).toContain('@property title at least 1 character, at most 40 characters.');
  });

  it('turns a choice of values into a nested enum with the JSON values kept', () => {
    const schema = z.object({ rating: z.enum(['all_ages', '13_plus']) });
    const kotlin = schemaLines(named('pickSchema', schema), new Map()).join('\n');
    expect(kotlin).toContain('enum class Rating {');
    expect(kotlin).toContain('@SerialName("13_plus") V13_PLUS,');
  });

  it('turns a choice of shapes into a sealed interface told apart by their kind', () => {
    const schema = z.discriminatedUnion('kind', [
      z.object({ kind: z.literal('automatic') }),
      z.object({ kind: z.literal('upload'), path: z.string() }),
    ]);
    const kotlin = schemaLines(named('coverSchema', schema), new Map()).join('\n');
    expect(kotlin).toContain('@JsonClassDiscriminator("kind")');
    expect(kotlin).toContain('sealed interface Cover {');
    expect(kotlin).toContain('data object Automatic : Cover');
    expect(kotlin).toContain('@SerialName("upload")');
    expect(kotlin).not.toContain('val kind');
  });

  it('points a nested copy of a listed schema at its class instead of writing it again', () => {
    const page = z.object({ path: z.string() });
    const known = new Map([[shapeKey(toJsonSchema(page)), 'Page']]);
    const kotlin = schemaLines(named('visitSchema', z.object({ page })), known).join('\n');
    expect(kotlin).toContain('val page: Page,');
    expect(kotlin).not.toContain('data class Page(');
  });

  it('reads a nullable enum as an enum that may be null', () => {
    const schema = z.object({ pause: z.enum(['24h', 'off']).nullable() });
    const kotlin = schemaLines(named('pauseSchema', schema), new Map()).join('\n');
    expect(kotlin).toContain('val pause: Pause? = null,');
  });

  it('stops on a choice of shapes with no field naming the choice', () => {
    expect(() => discriminatorOf([{ properties: {} }, { properties: {} }])).toThrow(
      /share a field/,
    );
  });

  it('reads a map, an open field and an empty default so an older app still opens the answer', () => {
    const schema = z.object({
      pictures: z.record(z.string(), z.object({ path: z.string() })).default({}),
      editions: z.array(z.string()).default([]),
      layout_fields: z.unknown().optional(),
      number: z.int32(),
    });
    const kotlin = schemaLines(named('answerSchema', schema), new Map()).join('\n');
    expect(kotlin).toContain('val pictures: Map<String, PicturesValue> = emptyMap(),');
    expect(kotlin).toContain('val editions: List<String> = emptyList(),');
    expect(kotlin).toContain('val layoutFields: JsonElement? = null,');
    expect(kotlin).toContain('val number: Int,');
    expect(kotlin).not.toContain('@property number');
  });

  it('joins shapes no field tells apart into one class where every field may be missing', () => {
    const row = z.union([z.object({ heading: z.string() }), z.object({ item: z.string() })]);
    const schema = z.object({ rows: z.array(row) });
    const kotlin = schemaLines(named('listSchema', schema), new Map()).join('\n');
    expect(kotlin).toContain('val rows: List<RowsItem>,');
    expect(kotlin).toContain('val heading: String? = null,');
    expect(kotlin).toContain('val item: String? = null,');
  });

  it('stops when two joined shapes give one field different types', () => {
    const text = { properties: { size: { type: 'string' } } };
    const count = { properties: { size: { type: 'integer' } } };
    expect(() => mergedChoices([text, count])).toThrow(/different types/);
  });

  it('never lets a pattern close the doc comment early', () => {
    expect(limitsOf({ pattern: 'a*/b' })).toBe('pattern a*\\/b');
  });
});

describe('the committed app API files', () => {
  it('match the zod schemas and the allowlist', async () => {
    expect(await staleApiFiles(root)).toEqual([]);
  }, 60_000);
});
