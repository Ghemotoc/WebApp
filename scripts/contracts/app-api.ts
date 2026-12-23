/**
 * Turns the zod schemas the apps share with the website into JSON Schemas and Kotlin classes
 * (APPS-2d, ADR 0017; CLAUDE.md, section Apps: the apps' types are generated, never
 * hand-written).
 *
 * Who runs it: `npm run apps:api` writes the files; `npm run apps:api:check` (CI, job "checks")
 * fails when the committed files no longer match their sources.
 * What it reads: contracts/app-api-allowlist.json, which names the schemas in src/schemas/ the
 * apps use (the bodies and answers of /api calls, and JSON kept in the database such as a
 * story's cover or an avatar recipe), and those schema files themselves.
 * What it writes:
 * - contracts/api-schemas/<Name>.schema.json: each schema as JSON Schema (draft 2020-12), the
 *   language-neutral copy any other client can read.
 * - apps/kotlin/shared/core, package tech.ghemotoc.core.api: one <File>Api.kt per schema file,
 *   with a @Serializable class for each schema. Its property names are the JSON names; limits
 *   (lengths, patterns, ranges) are listed in the class's doc comment so a screen can show them,
 *   and the server checks them again whatever the app sends.
 * Staff stay on the website (Robert, 1 Dec 2026): a staff schema name stops the generator.
 * The shapes it understands are the ones the allowlisted schemas use; anything else stops it
 * with a plain message rather than writing a class that reads the wrong thing.
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';
import { format, resolveConfig } from 'prettier';
import { z } from 'zod';
import { enumEntryName, isStaffName, pascalName, propertyName } from './app-database';

/** The schemas the apps may use. */
export const apiAllowlistFile = 'contracts/app-api-allowlist.json';

/** Where the JSON Schemas go. */
export const apiSchemaFolder = 'contracts/api-schemas';

/** Where the Kotlin files go. */
export const apiKotlinFolder =
  'apps/kotlin/shared/core/src/commonMain/kotlin/tech/ghemotoc/core/api';

/** The largest and smallest whole numbers a Kotlin Int holds. */
const largestInt = 2147483647;
const smallestInt = -largestInt - 1;

/** The parts of a JSON Schema the generator reads. */
export type JsonSchema = {
  $schema?: string;
  type?: string | string[];
  properties?: Record<string, JsonSchema>;
  required?: string[];
  /** false for a closed object; a schema for a map (z.record), the type of every value. */
  additionalProperties?: boolean | JsonSchema;
  items?: JsonSchema;
  oneOf?: JsonSchema[];
  anyOf?: JsonSchema[];
  enum?: unknown[];
  const?: unknown;
  default?: unknown;
  format?: string;
  pattern?: string;
  minLength?: number;
  maxLength?: number;
  minimum?: number;
  maximum?: number;
  exclusiveMinimum?: number;
  minItems?: number;
  maxItems?: number;
};

/** The allowlist: schema file name to the exported schema names the apps use. */
export type ApiAllowlist = Record<string, string[]>;

/** One schema to generate. */
export type NamedSchema = {
  file: string;
  exportName: string;
  className: string;
  schema: JsonSchema;
};

/** A Kotlin type for one property. */
type PropertyType = { type: string; nullable: boolean; enumName?: string };

/** What a run shares: the top-level classes, so a nested copy of one points at it. */
type Generation = { knownShapes: Map<string, string>; currentClass: string };

/**
 * Makes the Kotlin class name for an exported schema: contactRequestSchema becomes
 * ContactRequest.
 *
 * @returns the class name.
 */
export function schemaClassName(exportName: string): string {
  return pascalName(exportName.replace(/Schema$/, ''));
}

/**
 * Reads the allowlist and checks it.
 *
 * @param text the allowlist file's text.
 * @returns the schema names per file.
 * @throws Error when a name is staff work, appears twice or doesn't end in Schema.
 */
export function readApiAllowlist(text: string): ApiAllowlist {
  const parsed = JSON.parse(text) as { schemas?: ApiAllowlist };
  const schemas = parsed.schemas ?? {};
  const seen = new Set<string>();
  for (const [file, names] of Object.entries(schemas)) {
    for (const name of names) {
      // Staff never reach an app (Robert, 1 Dec 2026).
      if (isStaffName(name.toLowerCase())) throw new Error(`${file}.${name} is staff work.`);
      if (!name.endsWith('Schema')) throw new Error(`${file}.${name} isn't a schema name.`);
      const className = schemaClassName(name);
      if (seen.has(className)) throw new Error(`${className} is listed twice.`);
      seen.add(className);
    }
  }
  return schemas;
}

/** The shape of a schema without its $schema line, used to spot the same shape twice. */
export function shapeKey(schema: JsonSchema): string {
  return JSON.stringify(withoutKey(schema, '$schema'));
}

/** Copies an object without one of its keys. */
function withoutKey<Value>(object: Record<string, Value>, key: string): Record<string, Value> {
  return Object.fromEntries(Object.entries(object).filter(([name]) => name !== key));
}

/**
 * Turns one zod schema into JSON Schema, as the server reads input: a field with a default may
 * be left out.
 *
 * @throws Error when zod can't express the schema.
 */
export function toJsonSchema(schema: z.ZodType): JsonSchema {
  return z.toJSONSchema(schema, { io: 'input' }) as JsonSchema;
}

/**
 * Loads every allowlisted schema from src/schemas/.
 *
 * @param root the repository root.
 * @param allowlist the names to load.
 * @returns the schemas, in allowlist order.
 * @throws Error when a file or export is missing or isn't a zod schema.
 */
export async function loadSchemas(root: string, allowlist: ApiAllowlist): Promise<NamedSchema[]> {
  const loaded: NamedSchema[] = [];
  for (const [file, names] of Object.entries(allowlist)) {
    const module = (await import(
      pathToFileURL(join(root, 'src/schemas', `${file}.ts`)).href
    )) as Record<string, unknown>;
    for (const exportName of names) {
      const value = module[exportName];
      if (!(value instanceof z.ZodType))
        throw new Error(`src/schemas/${file}.ts has no schema ${exportName}.`);
      loaded.push({
        file,
        exportName,
        className: schemaClassName(exportName),
        schema: toJsonSchema(value),
      });
    }
  }
  return loaded;
}

/** Writes a Kotlin string literal. */
function kotlinString(value: string): string {
  return `"${value.replace(/\\/g, '\\\\').replace(/"/g, '\\"').replace(/\$/g, '\\$')}"`;
}

/** Says whether a number fits a Kotlin Int. */
function fitsInt(schema: JsonSchema): boolean {
  const largest = schema.maximum ?? Number.POSITIVE_INFINITY;
  const smallest = schema.minimum ?? schema.exclusiveMinimum ?? Number.NEGATIVE_INFINITY;
  return largest <= largestInt && smallest >= smallestInt;
}

/** The plain JSON type of a schema, leaving out "null". */
function plainTypeName(schema: JsonSchema): string | undefined {
  if (!Array.isArray(schema.type)) return schema.type;
  const others = schema.type.filter((type) => type !== 'null');
  if (others.length !== 1)
    throw new Error(`The apps can't read the type ${schema.type.join(' or ')}.`);
  return others[0];
}

/** The Kotlin type of a constant: what a field that must hold one value is read as. */
function constType(value: unknown): string {
  if (typeof value === 'string') return 'String';
  if (typeof value === 'boolean') return 'Boolean';
  if (typeof value === 'number') return Number.isInteger(value) ? 'Int' : 'Double';
  throw new Error(`The apps can't read the constant ${JSON.stringify(value)}.`);
}

/** The Kotlin type of a plain JSON type. */
function scalarType(typeName: string | undefined, schema: JsonSchema): string | undefined {
  if (typeName === 'string') return 'String';
  if (typeName === 'boolean') return 'Boolean';
  if (typeName === 'number') return 'Double';
  if (typeName === 'integer') return fitsInt(schema) ? 'Int' : 'Long';
  return undefined;
}

/**
 * Writes an enum class for a field that takes one of a few strings.
 *
 * @returns the Kotlin lines.
 * @throws Error when two values give the same entry name.
 */
export function enumLines(name: string, values: unknown[], indent: string): string[] {
  const lines = [
    `${indent}/** The values ${name} takes. */`,
    `${indent}@Serializable`,
    `${indent}enum class ${name} {`,
  ];
  const entries = new Set<string>();
  for (const value of values) {
    if (typeof value !== 'string') throw new Error(`The enum ${name} has a value that isn't text.`);
    const entry = enumEntryName(value);
    if (entries.has(entry)) throw new Error(`The enum ${name} has two values named ${entry}.`);
    entries.add(entry);
    lines.push(`${indent}    @SerialName(${kotlinString(value)}) ${entry},`);
  }
  lines.push(`${indent}}`);
  return lines;
}

/**
 * Works out the Kotlin type of one property, adding any class it needs to `nested`.
 *
 * @param name the property's Kotlin type name hint (Pascal case).
 * @param schema the property's schema.
 * @param nested where nested declarations go.
 * @param run the run.
 * @returns the type, whether it may be null and, for an enum, its class name.
 * @throws Error on a shape the apps can't read.
 */
export function propertyType(
  name: string,
  schema: JsonSchema,
  nested: string[],
  run: Generation,
): PropertyType {
  // zod writes `x.nullable()` on an enum or object as "anyOf: [x, null]": read it as x that may be null.
  const orNull = nullableInner(schema);
  if (orNull !== undefined) return { ...propertyType(name, orNull, nested, run), nullable: true };
  const nullable = Array.isArray(schema.type) && schema.type.includes('null');
  // The same shape as a top-level schema: point at that class instead of a copy.
  const known = run.knownShapes.get(shapeKey(schema));
  if (known !== undefined && known !== run.currentClass) return { type: known, nullable };
  if (schema.enum !== undefined) {
    addNested(nested, enumLines(name, schema.enum, '    '));
    return { type: name, nullable, enumName: name };
  }
  if (schema.const !== undefined) return { type: constType(schema.const), nullable };
  return { type: structuredType(name, schema, nested, run), nullable };
}

/** For "anyOf: [x, null]", returns x; for anything else, nothing. */
function nullableInner(schema: JsonSchema): JsonSchema | undefined {
  const choices = schema.anyOf;
  if (choices === undefined || choices.length !== 2) return undefined;
  const others = choices.filter((choice) => choice.type !== 'null');
  return others.length === 1 ? others[0] : undefined;
}

/** The Kotlin type of a list, an object, a choice of shapes or a plain value. */
function structuredType(
  name: string,
  schema: JsonSchema,
  nested: string[],
  run: Generation,
): string {
  const typeName = plainTypeName(schema);
  const scalar = scalarType(typeName, schema);
  if (scalar !== undefined) return scalar;
  if (typeName === 'array' && schema.items !== undefined) {
    const item = propertyType(`${name}Item`, schema.items, nested, run);
    return `List<${item.nullable ? `${item.type}?` : item.type}>`;
  }
  const valueSchema = mapValueSchema(schema);
  if (valueSchema !== undefined) {
    const value = propertyType(`${name}Value`, valueSchema, nested, run);
    return `Map<String, ${value.nullable ? `${value.type}?` : value.type}>`;
  }
  if (typeName === 'object' && schema.properties !== undefined) {
    addNested(
      nested,
      indentLines(
        objectClassLines(name, schema, run, { summary: `${name} in ${run.currentClass}.` }),
        '    ',
      ),
    );
    return name;
  }
  return choiceType(name, schema, nested, run);
}

/** The Kotlin type of a field zod leaves open or of a choice of shapes. */
function choiceType(name: string, schema: JsonSchema, nested: string[], run: Generation): string {
  // A field zod doesn't check (z.unknown()): the screen that needs it reads the raw JSON.
  if (Object.keys(schema).length === 0) return 'JsonElement';
  if (schema.anyOf?.every((choice) => choice.properties !== undefined) === true) {
    const merged = mergedChoices(schema.anyOf);
    const summary = `${name} in ${run.currentClass}: one of a few shapes, so a field the shape lacks is null.`;
    addNested(nested, indentLines(objectClassLines(name, merged, run, { summary }), '    '));
    return name;
  }
  if (schema.oneOf !== undefined) {
    addNested(
      nested,
      indentLines(choiceLines(name, schema, run, `${name} in ${run.currentClass}.`), '    '),
    );
    return name;
  }
  throw new Error(
    `The apps can't read the shape of ${name} in ${run.currentClass}: ${JSON.stringify(schema)}`,
  );
}

/** For a map (z.record: an object whose keys aren't known), the schema of its values. */
function mapValueSchema(schema: JsonSchema): JsonSchema | undefined {
  const values = schema.additionalProperties;
  return typeof values === 'object' && schema.properties === undefined ? values : undefined;
}

/**
 * Joins a choice of shapes that no field tells apart (a recipe's heading row or ingredient row)
 * into one object where every field may be missing: the reader looks at which fields are there.
 *
 * @throws Error when two shapes give the same field different types.
 */
export function mergedChoices(choices: JsonSchema[]): JsonSchema {
  const properties: Record<string, JsonSchema> = {};
  for (const choice of choices) {
    for (const [key, schema] of Object.entries(choice.properties ?? {})) {
      const earlier = properties[key];
      if (earlier !== undefined && shapeKey(earlier) !== shapeKey(schema))
        throw new Error(`Two shapes give ${key} different types.`);
      properties[key] = schema;
    }
  }
  return { type: 'object', properties };
}

/** Adds a nested declaration, with a blank line between it and the one before. */
function addNested(nested: string[], lines: string[]): void {
  if (nested.length > 0) nested.push('');
  nested.push(...lines);
}

/** Moves every line right by the given indent. */
function indentLines(lines: string[], indent: string): string[] {
  return lines.map((line) => (line.length > 0 ? `${indent}${line}` : line));
}

/** True for `[]` and `{}`, the only list and map defaults the schemas use. */
function isEmpty(value: unknown): boolean {
  return typeof value === 'object' && value !== null && Object.keys(value).length === 0;
}

/** Writes the Kotlin literal of a default value. */
function defaultLiteral(value: unknown, type: PropertyType): string {
  if (isEmpty(value)) return type.type.startsWith('Map<') ? 'emptyMap()' : 'emptyList()';
  if (type.enumName !== undefined && typeof value === 'string')
    return `${type.enumName}.${enumEntryName(value)}`;
  if (typeof value === 'string') return kotlinString(value);
  if (typeof value === 'boolean') return String(value);
  if (typeof value === 'number')
    return type.type === 'Double' ? String(value.toFixed(1)) : String(value);
  throw new Error(`The apps can't write the default ${JSON.stringify(value)}.`);
}

/**
 * Writes one property line.
 *
 * A field that must hold one value (a const) defaults to it and is always sent (@EncodeDefault),
 * because the server checks for it. A field with a zod default defaults to it and may be left
 * out. Any other optional or nullable field defaults to null and is left out when null.
 */
function propertyLine(
  key: string,
  schema: JsonSchema,
  required: boolean,
  type: PropertyType,
): string {
  const name = propertyName(key);
  const serialName = name === key ? '' : `@SerialName(${kotlinString(key)}) `;
  if (schema.const !== undefined) {
    const encode = required ? '@EncodeDefault ' : '';
    return `    ${serialName}${encode}val ${name}: ${type.type} = ${defaultLiteral(schema.const, type)},`;
  }
  if (schema.default !== undefined) {
    return `    ${serialName}val ${name}: ${type.type} = ${defaultLiteral(schema.default, type)},`;
  }
  if (!required || type.nullable) return `    ${serialName}val ${name}: ${type.type}? = null,`;
  return `    ${serialName}val ${name}: ${type.type},`;
}

/** Writes a count with its word: 1 character, 40 characters. */
function counted(count: number, word: string): string {
  return count === 1 ? `1 ${word}` : `${count} ${word}s`;
}

/** The limits of a number; the bounds of a 32-bit number say nothing a screen could use. */
function numberLimits(schema: JsonSchema): string[] {
  const limits: string[] = [];
  if (schema.minimum !== undefined && schema.minimum !== smallestInt)
    limits.push(`at least ${schema.minimum}`);
  if (schema.exclusiveMinimum !== undefined) limits.push(`more than ${schema.exclusiveMinimum}`);
  if (schema.maximum !== undefined && schema.maximum !== largestInt)
    limits.push(`at most ${schema.maximum}`);
  return limits;
}

/** Says, in a few words, what limits a property has, or nothing when it has none. */
export function limitsOf(schema: JsonSchema): string {
  const limits: string[] = [];
  if (schema.minLength !== undefined)
    limits.push(`at least ${counted(schema.minLength, 'character')}`);
  if (schema.maxLength !== undefined)
    limits.push(`at most ${counted(schema.maxLength, 'character')}`);
  limits.push(...numberLimits(schema));
  if (schema.minItems !== undefined) limits.push(`at least ${counted(schema.minItems, 'item')}`);
  if (schema.maxItems !== undefined) limits.push(`at most ${counted(schema.maxItems, 'item')}`);
  if (schema.format !== undefined) limits.push(`format ${schema.format}`);
  if (schema.pattern !== undefined) limits.push(`pattern ${schema.pattern}`);
  // A pattern could close the comment early; break the pair so it can't.
  return limits.join(', ').replace(/\*\//g, '*\\/');
}

/** The doc comment of a class: its summary, then one @property line per limited property. */
function classDocLines(summary: string, properties: Record<string, JsonSchema>): string[] {
  const lines = ['/**', ` * ${summary}`];
  const limited = Object.entries(properties).filter(([, schema]) => limitsOf(schema).length > 0);
  if (limited.length > 0) lines.push(' *');
  for (const [key, schema] of limited)
    lines.push(` * @property ${propertyName(key)} ${limitsOf(schema)}.`);
  lines.push(' */');
  return lines;
}

/**
 * Writes a @Serializable data class for an object schema.
 *
 * @param name the class name.
 * @param schema the object schema.
 * @param run the run.
 * @param doc the first line of its doc comment (summary) and, when it is one choice of
 *   several, the sealed interface it belongs to (supertype, written " : Name").
 * @returns the Kotlin lines, unindented.
 */
export function objectClassLines(
  name: string,
  schema: JsonSchema,
  run: Generation,
  doc: { summary: string; supertype?: string },
): string[] {
  const { summary } = doc;
  const supertype = doc.supertype ?? '';
  const properties = schema.properties ?? {};
  const required = new Set(schema.required ?? []);
  const nested: string[] = [];
  const propertyLines = Object.entries(properties).map(([key, propertySchema]) => {
    const type = propertyType(pascalName(key), propertySchema, nested, run);
    return propertyLine(key, propertySchema, required.has(key), type);
  });
  const lines = [...classDocLines(summary, properties), '@Serializable'];
  // A class with no fields can't be a data class; an object reads `{}` just as well.
  if (propertyLines.length === 0) return [...lines, `data object ${name}${supertype}`];
  lines.push(
    `data class ${name}(`,
    ...propertyLines,
    `)${supertype}${nested.length > 0 ? ' {' : ''}`,
  );
  if (nested.length > 0) lines.push(...nested, '}');
  return lines;
}

/**
 * Finds the field that says which choice an object is (a story cover's `kind`): a required
 * constant text field every choice has.
 *
 * @returns the field name.
 * @throws Error when the choices share none, so the apps couldn't tell them apart.
 */
export function discriminatorOf(choices: JsonSchema[]): string {
  const first = choices[0]?.properties ?? {};
  for (const [key, schema] of Object.entries(first)) {
    if (typeof schema.const !== 'string') continue;
    const everyChoice = choices.every(
      (choice) =>
        typeof choice.properties?.[key]?.const === 'string' &&
        (choice.required ?? []).includes(key),
    );
    if (everyChoice) return key;
  }
  throw new Error(
    'The apps can only read a choice of shapes that share a field naming the choice.',
  );
}

/**
 * Writes a sealed interface for a choice of object shapes, one class per choice, told apart by
 * their discriminator field (kotlinx.serialization's @JsonClassDiscriminator).
 *
 * @returns the Kotlin lines, unindented.
 */
export function choiceLines(
  name: string,
  schema: JsonSchema,
  run: Generation,
  summary: string,
): string[] {
  const choices = schema.oneOf ?? [];
  const discriminator = discriminatorOf(choices);
  const lines = [
    `/** ${summary} Which one it is comes in "${discriminator}". */`,
    '@Serializable',
    `@JsonClassDiscriminator(${kotlinString(discriminator)})`,
    `sealed interface ${name} {`,
  ];
  for (const choice of choices) {
    const value = String(choice.properties?.[discriminator]?.const);
    // The discriminator is written by kotlinx.serialization itself, so the class leaves it out.
    const rest = withoutKey(choice.properties ?? {}, discriminator);
    const withoutDiscriminator = { ...choice, properties: rest };
    const classLines = objectClassLines(pascalName(value), withoutDiscriminator, run, {
      summary: `${discriminator} "${value}".`,
      supertype: ` : ${name}`,
    });
    const annotated = classLines.flatMap((line) =>
      line === '@Serializable' ? [line, `@SerialName(${kotlinString(value)})`] : [line],
    );
    if (lines.length > 4) lines.push('');
    lines.push(...indentLines(annotated, '    '));
  }
  lines.push('}');
  return lines;
}

/**
 * Writes the Kotlin for one top-level schema: a data class, a sealed interface or, for a list,
 * a type alias.
 *
 * @returns the Kotlin lines.
 * @throws Error on a shape the apps can't read.
 */
export function schemaLines(named: NamedSchema, knownShapes: Map<string, string>): string[] {
  const run: Generation = { knownShapes, currentClass: named.className };
  const summary = `From ${named.exportName} in src/schemas/${named.file}.ts.`;
  const { schema, className } = named;
  if (schema.oneOf !== undefined) return choiceLines(className, schema, run, summary);
  if (plainTypeName(schema) === 'object')
    return objectClassLines(className, schema, run, { summary });
  if (plainTypeName(schema) === 'array' && schema.items !== undefined) {
    const nested: string[] = [];
    const item = propertyType(`${className}Item`, schema.items, nested, run);
    // A type alias can't hold nested classes, so a list's item must be a listed schema too.
    if (nested.length > 0)
      throw new Error(`List the item of ${named.exportName} as its own schema.`);
    const limits = limitsOf(schema);
    const doc = limits.length > 0 ? `/** ${summary} Limits: ${limits}. */` : `/** ${summary} */`;
    return [doc, `typealias ${className} = List<${item.type}>`];
  }
  throw new Error(`The apps can't read the shape of ${named.exportName}.`);
}

/** The imports a Kotlin file needs, from what it uses. */
function importsFor(body: string): string[] {
  const imports: string[] = [];
  if (body.includes('@EncodeDefault')) imports.push('kotlinx.serialization.EncodeDefault');
  if (body.includes('@EncodeDefault') || body.includes('@JsonClassDiscriminator'))
    imports.push('kotlinx.serialization.ExperimentalSerializationApi');
  if (body.includes('@SerialName')) imports.push('kotlinx.serialization.SerialName');
  if (body.includes('@Serializable')) imports.push('kotlinx.serialization.Serializable');
  if (body.includes('@JsonClassDiscriminator'))
    imports.push('kotlinx.serialization.json.JsonClassDiscriminator');
  if (body.includes(': JsonElement')) imports.push('kotlinx.serialization.json.JsonElement');
  return imports;
}

/**
 * Writes one Kotlin file for the schemas of one src/schemas/ file.
 *
 * @returns the Kotlin source.
 */
export function kotlinFileSource(
  file: string,
  schemas: NamedSchema[],
  knownShapes: Map<string, string>,
): string {
  const bodyLines: string[] = [];
  for (const named of schemas) bodyLines.push(...schemaLines(named, knownShapes), '');
  const body = bodyLines.join('\n');
  const imports = importsFor(body);
  // @EncodeDefault and @JsonClassDiscriminator are marked experimental in kotlinx.serialization.
  const optIn = imports.includes('kotlinx.serialization.ExperimentalSerializationApi')
    ? ['@file:OptIn(ExperimentalSerializationApi::class)']
    : [];
  const header = [
    `// Generated by scripts/contracts/app-api.ts from src/schemas/${file}.ts and`,
    `// ${apiAllowlistFile} (APPS-2d). Don't edit: change the zod schema or the allowlist,`,
    '// then run npm run apps:api.',
    '@file:Suppress("unused")',
    ...optIn,
    '',
    'package tech.ghemotoc.core.api',
    '',
    ...imports.map((line) => `import ${line}`),
    '',
  ];
  return `${[...header, ...bodyLines].join('\n').trimEnd()}\n`;
}

/** Writes one JSON Schema file, titled with its class name and formatted like the repository. */
async function jsonSchemaSource(named: NamedSchema, path: string): Promise<string> {
  const { $schema, ...rest } = named.schema;
  const document = {
    $schema,
    title: named.className,
    $comment: `Generated by scripts/contracts/app-api.ts from ${named.exportName} in src/schemas/${named.file}.ts (APPS-2d). Don't edit.`,
    ...rest,
  };
  // The repository's own Prettier settings, so `prettier --check` agrees with the file.
  const settings = (await resolveConfig(path)) ?? {};
  return format(JSON.stringify(document), { ...settings, filepath: path });
}

/**
 * Builds every generated file from the allowlist and the zod schemas.
 *
 * @param root the repository root.
 * @returns repository path to file contents.
 * @throws Error when the allowlist names something the apps can't or mustn't read.
 */
export async function buildApiFiles(root: string): Promise<Map<string, string>> {
  const allowlist = readApiAllowlist(readFileSync(join(root, apiAllowlistFile), 'utf8'));
  const schemas = await loadSchemas(root, allowlist);
  // Step 1: remember each top-level shape, so a nested copy (contact's pageContext) reuses it.
  const knownShapes = new Map(schemas.map((named) => [shapeKey(named.schema), named.className]));
  const files = new Map<string, string>();
  // Step 2: one JSON Schema per schema.
  for (const named of schemas) {
    const path = `${apiSchemaFolder}/${named.className}.schema.json`;
    files.set(path, await jsonSchemaSource(named, join(root, path)));
  }
  // Step 3: one Kotlin file per schema file.
  for (const file of Object.keys(allowlist)) {
    const inFile = schemas.filter((named) => named.file === file);
    files.set(
      `${apiKotlinFolder}/${pascalName(file)}Api.kt`,
      kotlinFileSource(file, inFile, knownShapes),
    );
  }
  return files;
}

/**
 * Lists the generated files that are missing or differ from what the sources give.
 *
 * @returns the stale paths; empty when everything matches.
 */
export async function staleApiFiles(root: string): Promise<string[]> {
  const stale: string[] = [];
  for (const [path, contents] of await buildApiFiles(root)) {
    const full = join(root, path);
    if (!existsSync(full) || readFileSync(full, 'utf8') !== contents) stale.push(path);
  }
  return stale;
}

/** Runs from the command line: `--check` only compares, otherwise it writes. */
async function main(): Promise<void> {
  const root = process.cwd();
  if (process.argv.includes('--check')) {
    const stale = await staleApiFiles(root);
    if (stale.length > 0) {
      console.error(
        `The app API types don't match their sources. Run npm run apps:api.\n${stale.join('\n')}`,
      );
      process.exit(1);
    }
    console.log('The app API types match their sources.');
    return;
  }
  const files = await buildApiFiles(root);
  mkdirSync(join(root, apiSchemaFolder), { recursive: true });
  mkdirSync(join(root, apiKotlinFolder), { recursive: true });
  for (const [path, contents] of files) writeFileSync(join(root, path), contents);
  console.log(`Wrote ${files.size} app API files.`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main().catch((error: unknown) => {
    console.error(error instanceof Error ? error.message : error);
    process.exit(1);
  });
}
