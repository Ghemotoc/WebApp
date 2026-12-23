/**
 * Turns the database's generated TypeScript types into the apps' Kotlin types (APPS-2a, ADR 0017;
 * CLAUDE.md rule 14: never hand-write a type that mirrors the database).
 *
 * Who runs it: `npm run apps:database` writes the files; `npm run apps:database:check` (CI, job
 * "checks") fails when the committed files no longer match their sources.
 * What it reads: src/lib/database.types.ts (written by `npm run types:gen` from the migrations)
 * and contracts/app-database-allowlist.json, the member tables and functions the apps may use.
 * The enums and tables those point at come along on their own.
 * What it writes, in apps/kotlin/shared/core, package tech.ghemotoc.core.database:
 * - DatabaseEnums.kt: one @Serializable enum class per enum, entries named in capitals, each
 *   with its database value as @SerialName.
 * - DatabaseTables.kt: one @Serializable `<Table>Row` data class per table (the row a select
 *   returns), properties in camel case with the column name as @SerialName.
 * - DatabaseFunctions.kt: one `<Function>Rpc` object per function, with NAME (the name to call),
 *   Args (when it takes any), any Row classes its result needs and `result`, the serializer that
 *   reads what it returns.
 * Staff stay on the website (Robert, 1 Dec 2026): an allowlisted or pulled-in name with admin or
 * staff in it stops the generator, and staff columns are left out of rows (decoding ignores them).
 * Postgres numbers all arrive as TypeScript `number`, so they become Double: whole numbers read
 * into it too, and nothing breaks when a column is numeric.
 */
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import ts from 'typescript';

/** The generated database types the website uses. */
export const databaseTypesFile = 'src/lib/database.types.ts';

/** The member tables and functions the apps may use. */
export const allowlistFile = 'contracts/app-database-allowlist.json';

/** Where the Kotlin files go. */
export const databaseFolder =
  'apps/kotlin/shared/core/src/commonMain/kotlin/tech/ghemotoc/core/database';

/** A name that means staff work: never generated (CLAUDE.md, section Apps). */
const staffNamePattern = /(^|_)admin(_|$)|staff/;

/** Kotlin words a property can't be called without backticks. */
const kotlinKeywords = new Set([
  'as',
  'break',
  'class',
  'continue',
  'do',
  'else',
  'false',
  'for',
  'fun',
  'if',
  'in',
  'interface',
  'is',
  'null',
  'object',
  'package',
  'return',
  'super',
  'this',
  'throw',
  'true',
  'try',
  'typealias',
  'typeof',
  'val',
  'var',
  'when',
  'while',
]);

/** The public schema's sections, as the TypeScript file has them. */
export type DatabaseSections = {
  tables: Map<string, ts.TypeLiteralNode>;
  functions: Map<string, ts.TypeNode>;
  enums: Map<string, string[]>;
};

/** The names the apps may use. */
export type Allowlist = { tables: string[]; functions: string[] };

/** A Kotlin type and the expression that gives its serializer. */
export type KotlinType = { type: string; serializer: string; nullable: boolean };

/** One Kotlin data class to write: its name and its properties. */
export type KotlinClass = { name: string; properties: KotlinProperty[] };

/** One property of a data class. */
export type KotlinProperty = { column: string; type: KotlinType; optional: boolean };

/** What one generation run collects: the classes and the enums and tables they point at. */
export type GenerationState = {
  sections: DatabaseSections;
  enumsUsed: Set<string>;
  tablesUsed: Set<string>;
};

/**
 * Says whether a name means staff work.
 *
 * @returns true for admin_… names and anything with staff in it.
 */
export function isStaffName(name: string): boolean {
  return staffNamePattern.test(name);
}

/**
 * Makes a Kotlin class name from a database name: reading_list becomes ReadingList.
 *
 * @returns the Pascal-case name.
 */
export function pascalName(name: string): string {
  return name
    .split(/[^A-Za-z0-9]+/)
    .filter((part) => part.length > 0)
    .map((part) => part[0]?.toUpperCase() + part.slice(1))
    .join('');
}

/**
 * Makes a Kotlin property name from a column name: story_slug becomes storySlug.
 *
 * @returns the camel-case name, in backticks when it is a Kotlin keyword.
 */
export function propertyName(column: string): string {
  const pascal = pascalName(column);
  const camel = pascal.charAt(0).toLowerCase() + pascal.slice(1);
  return kotlinKeywords.has(camel) ? `\`${camel}\`` : camel;
}

/**
 * Makes a Kotlin enum entry name from a database value: "13+" becomes V13_PLUS, "all ages"
 * becomes ALL_AGES.
 *
 * @returns the entry name.
 */
export function enumEntryName(value: string): string {
  const words = value
    .replace(/\+/g, ' plus ')
    .replace(/([a-z0-9])([A-Z])/g, '$1 $2')
    .split(/[^A-Za-z0-9]+/)
    .filter((word) => word.length > 0)
    .map((word) => word.toUpperCase());
  const name = words.join('_');
  if (name.length === 0) return 'EMPTY';
  return /^[0-9]/.test(name) ? `V${name}` : name;
}

/** Reads the name of a type member, whether written as an identifier or a quoted string. */
function memberName(member: ts.TypeElement): string {
  const name = member.name;
  if (!name) return '';
  if (ts.isIdentifier(name) || ts.isStringLiteral(name)) return name.text;
  return name.getText();
}

/** Finds a member of a type literal by name. */
function memberType(literal: ts.TypeLiteralNode, name: string): ts.TypeNode | undefined {
  const member = literal.members.find((candidate) => memberName(candidate) === name);
  return member && ts.isPropertySignature(member) ? member.type : undefined;
}

/**
 * Finds the `public` schema's type literal in the source.
 *
 * @throws Error when the file has no `Database` type with a `public` schema.
 */
function publicSchema(source: ts.SourceFile): ts.TypeLiteralNode {
  for (const statement of source.statements) {
    if (!ts.isTypeAliasDeclaration(statement) || statement.name.text !== 'Database') continue;
    if (!ts.isTypeLiteralNode(statement.type)) break;
    const schema = memberType(statement.type, 'public');
    if (schema && ts.isTypeLiteralNode(schema)) return schema;
  }
  throw new Error(`${databaseTypesFile} has no Database['public'] type.`);
}

/** Reads one section of the schema as a map from name to its type. */
function sectionMembers(schema: ts.TypeLiteralNode, section: string): Map<string, ts.TypeNode> {
  const members = new Map<string, ts.TypeNode>();
  const sectionType = memberType(schema, section);
  if (!sectionType || !ts.isTypeLiteralNode(sectionType)) return members;
  for (const member of sectionType.members) {
    if (ts.isPropertySignature(member) && member.type) members.set(memberName(member), member.type);
  }
  return members;
}

/** Reads an enum's values from its union of string literals. */
function enumValues(name: string, type: ts.TypeNode): string[] {
  const parts = ts.isUnionTypeNode(type) ? type.types : [type];
  return parts.map((part) => {
    if (ts.isLiteralTypeNode(part) && ts.isStringLiteral(part.literal)) return part.literal.text;
    throw new Error(`The enum ${name} has a value that is not a string.`);
  });
}

/**
 * Reads the public schema's tables (their Row types), functions and enums.
 *
 * @param text the contents of database.types.ts.
 * @returns the three sections.
 */
export function readDatabaseSections(text: string): DatabaseSections {
  const source = ts.createSourceFile(databaseTypesFile, text, ts.ScriptTarget.Latest, true);
  const schema = publicSchema(source);
  const tables = new Map<string, ts.TypeLiteralNode>();
  for (const [name, table] of sectionMembers(schema, 'Tables')) {
    const row = ts.isTypeLiteralNode(table) ? memberType(table, 'Row') : undefined;
    if (row && ts.isTypeLiteralNode(row)) tables.set(name, row);
  }
  const enums = new Map<string, string[]>();
  for (const [name, type] of sectionMembers(schema, 'Enums'))
    enums.set(name, enumValues(name, type));
  return { tables, functions: sectionMembers(schema, 'Functions'), enums };
}

/** A plain Kotlin type with its serializer. */
function plainType(type: string): KotlinType {
  return { type, serializer: `${type}.serializer()`, nullable: false };
}

/**
 * Reads `Database['public']['Enums']['x']` (or Tables, Row) as its path of names.
 *
 * @returns the names after Database, or undefined when the node is no such path.
 */
export function databasePath(node: ts.TypeNode): string[] | undefined {
  const names: string[] = [];
  let current: ts.TypeNode = node;
  while (ts.isIndexedAccessTypeNode(current)) {
    const index = current.indexType;
    if (!ts.isLiteralTypeNode(index) || !ts.isStringLiteral(index.literal)) return undefined;
    names.unshift(index.literal.text);
    current = current.objectType;
  }
  const isDatabase =
    ts.isTypeReferenceNode(current) && current.typeName.getText() === 'Database' && names.length;
  return isDatabase ? names : undefined;
}

/** Turns a path into the schema (an enum or a table row) into a Kotlin type. */
function pathType(path: string[], state: GenerationState): KotlinType {
  const [schema, section, name = '', part] = path;
  if (schema !== 'public') throw new Error(`Only the public schema is read, not ${schema}.`);
  if (isStaffName(name)) throw new Error(`The apps never get the staff type ${name}.`);
  if (section === 'Enums' && state.sections.enums.has(name)) {
    state.enumsUsed.add(name);
    return plainType(pascalName(name));
  }
  if (section === 'Tables' && part === 'Row' && state.sections.tables.has(name)) {
    state.tablesUsed.add(name);
    return plainType(`${pascalName(name)}Row`);
  }
  throw new Error(`The apps can't read Database['${path.join("']['")}'] yet.`);
}

/** Reads a type reference: Json, or Omit<Row, …> of a table. */
function referenceType(node: ts.TypeReferenceNode, state: GenerationState): KotlinType {
  const name = node.typeName.getText();
  if (name === 'Json') return plainType('JsonElement');
  const first = node.typeArguments?.[0];
  if (name === 'Omit' && first) return kotlinType(first, state, 'Row');
  if (name === 'NonNullable' && first)
    return { ...kotlinType(first, state, 'Row'), nullable: false };
  throw new Error(`The apps can't read the type ${node.getText()}.`);
}

/** Reads a union: T | null becomes a nullable T, string literals become String. */
function unionType(node: ts.UnionTypeNode, state: GenerationState, hint: string): KotlinType {
  const isNull = (part: ts.TypeNode) =>
    ts.isLiteralTypeNode(part) && part.literal.kind === ts.SyntaxKind.NullKeyword;
  const rest = node.types.filter((part) => !isNull(part));
  const nullable = rest.length < node.types.length;
  const allStrings = rest.every(
    (part) => ts.isLiteralTypeNode(part) && ts.isStringLiteral(part.literal),
  );
  let inner: KotlinType;
  if (allStrings && rest.length > 1) inner = plainType('String');
  else if (rest.length === 1) inner = kotlinType(rest[0] as ts.TypeNode, state, hint);
  else throw new Error(`The apps can't read the union ${node.getText()}.`);
  return nullable ? { ...inner, nullable: true } : inner;
}

/** Reads an array: T[] becomes List<T>. */
function arrayType(node: ts.ArrayTypeNode, state: GenerationState, hint: string): KotlinType {
  const element = kotlinType(node.elementType, state, hint);
  const elementType = element.nullable ? `${element.type}?` : element.type;
  const elementSerializer = element.nullable
    ? `${element.serializer}.nullable`
    : element.serializer;
  return {
    type: `List<${elementType}>`,
    serializer: `ListSerializer(${elementSerializer})`,
    nullable: false,
  };
}

/** The classes written inline for function results, collected while reading a function. */
const inlineClasses: KotlinClass[] = [];

/** Reads a keyword type: string, number, boolean, unknown and the empty ones. */
function keywordType(node: ts.TypeNode): KotlinType | undefined {
  switch (node.kind) {
    case ts.SyntaxKind.StringKeyword:
      return plainType('String');
    case ts.SyntaxKind.NumberKeyword:
      return plainType('Double');
    case ts.SyntaxKind.BooleanKeyword:
      return plainType('Boolean');
    case ts.SyntaxKind.UnknownKeyword:
    case ts.SyntaxKind.AnyKeyword:
      return plainType('JsonElement');
    case ts.SyntaxKind.UndefinedKeyword:
    case ts.SyntaxKind.VoidKeyword:
      return plainType('Unit');
    default:
      return undefined;
  }
}

/**
 * Turns one TypeScript type into a Kotlin type.
 *
 * @param node the TypeScript type.
 * @param state what this run has collected; enums, tables and inline classes are added to it.
 * @param hint the name for a class written for an inline object type.
 * @returns the Kotlin type.
 * @throws Error on a type the apps can't read, so nothing is ever guessed.
 */
export function kotlinType(node: ts.TypeNode, state: GenerationState, hint: string): KotlinType {
  const keyword = keywordType(node);
  if (keyword) return keyword;
  if (ts.isParenthesizedTypeNode(node)) return kotlinType(node.type, state, hint);
  if (ts.isUnionTypeNode(node)) return unionType(node, state, hint);
  if (ts.isArrayTypeNode(node)) return arrayType(node, state, hint);
  if (ts.isTypeLiteralNode(node)) {
    inlineClasses.push({ name: hint, properties: classProperties(node, state, hint) });
    return plainType(hint);
  }
  const path = databasePath(node);
  if (path) return pathType(path, state);
  if (ts.isTypeReferenceNode(node)) return referenceType(node, state);
  throw new Error(`The apps can't read the type ${node.getText()}.`);
}

/**
 * Reads the properties of an object type, leaving staff columns out.
 *
 * @param literal the object type.
 * @param state what this run has collected.
 * @param owner the class name, so nested objects get names of their own.
 * @returns the properties, in the order the file has them.
 */
export function classProperties(
  literal: ts.TypeLiteralNode,
  state: GenerationState,
  owner: string,
): KotlinProperty[] {
  const properties: KotlinProperty[] = [];
  for (const member of literal.members) {
    if (!ts.isPropertySignature(member) || !member.type) continue;
    const column = memberName(member);
    if (isStaffName(column)) continue;
    const type = kotlinType(member.type, state, `${owner}${pascalName(column)}`);
    properties.push({ column, type, optional: member.questionToken !== undefined });
  }
  return properties;
}

/**
 * Takes the inline classes collected so far, emptying the list for the next function.
 *
 * @returns the classes.
 */
export function takeInlineClasses(): KotlinClass[] {
  return inlineClasses.splice(0, inlineClasses.length);
}

/** The Kotlin type of a property, with ? when it can be null. */
function propertyType(property: KotlinProperty): string {
  const nullable = property.type.nullable || property.optional;
  return nullable ? `${property.type.type}?` : property.type.type;
}

/**
 * Writes one property line. A nullable or optional property defaults to null, so a missing
 * column still decodes and an optional argument is left out of the call (Postgres then uses
 * its own default).
 */
function propertyLine(property: KotlinProperty, indent: string): string {
  const type = propertyType(property);
  const fallback = type.endsWith('?') ? ' = null' : '';
  const name = propertyName(property.column);
  return `${indent}@SerialName("${property.column}") val ${name}: ${type}${fallback},`;
}

/**
 * Writes one @Serializable data class.
 *
 * @param kotlinClass the class.
 * @param indent the indent of the class line.
 * @param summary the one-line doc comment.
 * @returns the Kotlin lines.
 */
export function dataClassLines(
  kotlinClass: KotlinClass,
  indent: string,
  summary: string,
): string[] {
  const lines = [`${indent}/** ${summary} */`, `${indent}@Serializable`];
  if (kotlinClass.properties.length === 0) {
    // A class with no properties can't be a data class; an object reads `{}` just as well.
    lines.push(`${indent}@Serializable data object ${kotlinClass.name}`);
    lines.splice(1, 1);
    return lines;
  }
  lines.push(`${indent}data class ${kotlinClass.name}(`);
  for (const property of kotlinClass.properties)
    lines.push(propertyLine(property, `${indent}    `));
  lines.push(`${indent})`);
  return lines;
}

/** The header every generated file starts with. */
function fileHeader(what: string, imports: string[]): string[] {
  return [
    `// Generated by scripts/contracts/app-database.ts from ${databaseTypesFile} and`,
    `// ${allowlistFile} (APPS-2a). Don't edit: change the migration or the allowlist,`,
    '// then run npm run types:gen and npm run apps:database.',
    `// ${what}`,
    '@file:Suppress("unused")',
    '',
    'package tech.ghemotoc.core.database',
    '',
    ...imports.map((line) => `import ${line}`),
    '',
  ];
}

/**
 * Writes the enums file.
 *
 * @param state the run, whose enumsUsed lists the enums to write.
 * @returns the Kotlin source.
 * @throws Error when two values of one enum give the same entry name.
 */
export function enumsSource(state: GenerationState): string {
  const lines = fileHeader('Every database enum the allowlisted tables and functions use.', [
    'kotlinx.serialization.SerialName',
    'kotlinx.serialization.Serializable',
  ]);
  for (const name of [...state.enumsUsed].sort()) {
    const values = state.sections.enums.get(name) ?? [];
    const entries = values.map((value) => ({ value, entry: enumEntryName(value) }));
    if (new Set(entries.map((item) => item.entry)).size !== entries.length)
      throw new Error(`Two values of the enum ${name} give the same Kotlin name.`);
    lines.push(
      `/** The database enum ${name}. */`,
      '@Serializable',
      `enum class ${pascalName(name)} {`,
    );
    for (const item of entries) lines.push(`    @SerialName("${item.value}") ${item.entry},`);
    lines.push('}', '');
  }
  return `${lines.join('\n').trimEnd()}\n`;
}

/** Imports every file with properties needs. */
const classImports = [
  'kotlinx.serialization.SerialName',
  'kotlinx.serialization.Serializable',
  'kotlinx.serialization.json.JsonElement',
];

/**
 * Writes the tables file: one Row class per table, plus any classes its columns need.
 *
 * @param state the run; tablesUsed lists the tables (it can grow while writing, as one table's
 *   column can point at another's row).
 * @returns the Kotlin source.
 */
export function tablesSource(state: GenerationState): string {
  const blocks = new Map<string, string[]>();
  // Keep going until no new table was pulled in by the ones already written.
  while (blocks.size < state.tablesUsed.size) {
    for (const name of [...state.tablesUsed].filter((table) => !blocks.has(table))) {
      const row = state.sections.tables.get(name) as ts.TypeLiteralNode;
      const className = `${pascalName(name)}Row`;
      const properties = classProperties(row, state, className);
      const block = takeInlineClasses().flatMap((inline) =>
        dataClassLines(inline, '', `A value inside a ${name} row.`),
      );
      block.push(
        ...dataClassLines({ name: className, properties }, '', `A row of the ${name} table.`),
      );
      blocks.set(name, block);
    }
  }
  const lines = fileHeader('One Row class per table the apps read.', classImports);
  for (const name of [...blocks.keys()].sort()) lines.push(...(blocks.get(name) ?? []), '');
  return `${lines.join('\n').trimEnd()}\n`;
}

/** Says whether a function's Args type means "no arguments". */
function hasNoArguments(args: ts.TypeNode | undefined): boolean {
  if (!args || args.kind === ts.SyntaxKind.NeverKeyword) return true;
  return ts.isTypeReferenceNode(args) && args.typeName.getText() === 'Record';
}

/**
 * Reads a function's Args class, refusing staff arguments (a call can't leave one out).
 *
 * @returns the class, or undefined when the function takes no arguments.
 * @throws Error when an argument is a staff one or the arguments aren't an object.
 */
function argumentsClass(name: string, args: ts.TypeNode | undefined, state: GenerationState) {
  if (hasNoArguments(args)) return undefined;
  if (!args || !ts.isTypeLiteralNode(args))
    throw new Error(`The function ${name} has arguments the apps can't read.`);
  for (const member of args.members) {
    if (isStaffName(memberName(member)))
      throw new Error(`The function ${name} takes a staff argument, so the apps can't call it.`);
  }
  return { name: 'Args', properties: classProperties(args, state, 'Args') };
}

/** Wraps a nullable result's serializer. */
function resultSerializer(result: KotlinType): string {
  return result.nullable ? `${result.serializer}.nullable` : result.serializer;
}

/**
 * Marks every column of a function's answer as one that may be null. Supabase writes the columns
 * of a function that returns a table as never null, because Postgres doesn't say; an app that
 * believed it would fail to read the whole answer on the first empty phone number (APPS-3d).
 *
 * @param answer the class of one returned row.
 * @returns the same class with every property optional.
 */
function withColumnsThatMayBeNull(answer: KotlinClass): KotlinClass {
  const properties = answer.properties.map((property) => ({ ...property, optional: true }));
  return { ...answer, properties };
}

/**
 * Writes one function's object: NAME, Args, the classes its result needs and `result`.
 *
 * @param name the database function.
 * @param state the run.
 * @returns the Kotlin lines.
 * @throws Error when the function is overloaded or its types can't be read.
 */
export function functionLines(name: string, state: GenerationState): string[] {
  const definition = state.sections.functions.get(name);
  if (!definition || !ts.isTypeLiteralNode(definition))
    throw new Error(`The function ${name} is overloaded or missing; the apps need one shape.`);
  const args = argumentsClass(name, memberType(definition, 'Args'), state);
  const returns = memberType(definition, 'Returns');
  if (!returns) throw new Error(`The function ${name} has no Returns type.`);
  const result = kotlinType(returns, state, 'Row');
  const answers = takeInlineClasses().map(withColumnsThatMayBeNull);
  const nested = [...(args ? [args] : []), ...answers];
  const resultType = result.nullable ? `${result.type}?` : result.type;
  const lines = [`/** The database function ${name}(). */`, `object ${pascalName(name)}Rpc {`];
  lines.push('    /** The name to call it by. */', `    const val NAME = "${name}"`, '');
  for (const kotlinClass of nested) {
    const summary = kotlinClass.name === 'Args' ? 'What it takes.' : 'Part of what it returns.';
    lines.push(...dataClassLines(kotlinClass, '    ', summary), '');
  }
  lines.push(`    /** Reads what it returns: ${resultType}. */`);
  lines.push(`    val result: KSerializer<${resultType}> = ${resultSerializer(result)}`, '}');
  return lines;
}

/**
 * Writes the functions file.
 *
 * @param state the run.
 * @param functions the allowlisted functions, in order.
 * @returns the Kotlin source.
 */
export function functionsSource(state: GenerationState, functions: string[]): string {
  const lines = fileHeader('One object per database function the apps may call.', [
    ...classImports,
    'kotlinx.serialization.KSerializer',
    'kotlinx.serialization.builtins.ListSerializer',
    'kotlinx.serialization.builtins.nullable',
    'kotlinx.serialization.builtins.serializer',
  ]);
  for (const name of functions) lines.push(...functionLines(name, state), '');
  return `${lines.join('\n').trimEnd()}\n`;
}

/**
 * Reads and checks the allowlist.
 *
 * @throws Error when a name means staff work, appears twice or isn't in the database.
 */
export function readAllowlist(text: string, sections: DatabaseSections): Allowlist {
  const parsed = JSON.parse(text) as Partial<Allowlist>;
  const allowlist = { tables: parsed.tables ?? [], functions: parsed.functions ?? [] };
  for (const [kind, names, known] of [
    ['table', allowlist.tables, sections.tables],
    ['function', allowlist.functions, sections.functions],
  ] as const) {
    if (new Set(names).size !== names.length) throw new Error(`A ${kind} is listed twice.`);
    for (const name of names) {
      if (isStaffName(name)) throw new Error(`The ${kind} ${name} is staff work: never in an app.`);
      if (!known.has(name)) throw new Error(`The ${kind} ${name} isn't in ${databaseTypesFile}.`);
    }
  }
  return allowlist;
}

/**
 * Works out every generated database file.
 *
 * @param root the repository root.
 * @returns a map from path (relative to the root) to contents.
 */
export function buildDatabaseFiles(root: string): Map<string, string> {
  const sections = readDatabaseSections(readFileSync(join(root, databaseTypesFile), 'utf8'));
  const allowlist = readAllowlist(readFileSync(join(root, allowlistFile), 'utf8'), sections);
  const state: GenerationState = {
    sections,
    enumsUsed: new Set(),
    tablesUsed: new Set(allowlist.tables),
  };
  takeInlineClasses();
  // Functions first: their results can pull in more tables, and tables can pull in enums.
  const functions = functionsSource(state, [...allowlist.functions].sort());
  const tables = tablesSource(state);
  return new Map([
    [`${databaseFolder}/DatabaseFunctions.kt`, functions],
    [`${databaseFolder}/DatabaseTables.kt`, tables],
    [`${databaseFolder}/DatabaseEnums.kt`, enumsSource(state)],
  ]);
}

/**
 * Lists the generated files that are missing or differ from what the sources give.
 *
 * @param root the repository root.
 * @returns the stale paths.
 */
export function staleDatabaseFiles(root: string): string[] {
  const stale: string[] = [];
  for (const [path, contents] of buildDatabaseFiles(root)) {
    const full = join(root, path);
    if (!existsSync(full) || readFileSync(full, 'utf8') !== contents) stale.push(path);
  }
  return stale;
}

/** Runs from the command line: `--check` only compares, otherwise it writes. */
function main(): void {
  const root = process.cwd();
  if (process.argv.includes('--check')) {
    const stale = staleDatabaseFiles(root);
    if (stale.length > 0) {
      console.error(
        `The app database types don't match their sources. Run npm run apps:database.\n${stale.join('\n')}`,
      );
      process.exit(1);
    }
    console.log('The app database types match their sources.');
    return;
  }
  const files = buildDatabaseFiles(root);
  mkdirSync(join(root, databaseFolder), { recursive: true });
  for (const [path, contents] of files) writeFileSync(join(root, path), contents);
  console.log(`Wrote ${files.size} app database files.`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
