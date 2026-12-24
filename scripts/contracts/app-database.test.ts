/**
 * Tests for the app database generator (APPS-2a): how database.types.ts becomes Kotlin, that
 * nothing staff reaches an app and that the committed files match their sources.
 */
import { readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import {
  allowlistFile,
  buildDatabaseFiles,
  databaseFolder,
  enumEntryName,
  isStaffName,
  pascalName,
  propertyName,
  readAllowlist,
  readDatabaseSections,
  staleDatabaseFiles,
} from './app-database';

const root = process.cwd();

/** A small database.types.ts with one table, one function and one enum. */
const sample = `
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[];
export type Database = {
  public: {
    Tables: {
      notes: {
        Row: { id: string; body: string | null; mood: Database['public']['Enums']['mood']; is_staff_note: boolean };
        Insert: { id?: string };
        Update: { id?: string };
      };
    };
    Views: { [_ in never]: never };
    Functions: {
      count_notes: { Args: Record<PropertyKey, never>; Returns: number };
      save_note: { Args: { note_body: string; note_mood?: Database['public']['Enums']['mood'] }; Returns: { id: string; saved: boolean }[] };
      admin_delete_note: { Args: { note_id: string }; Returns: undefined };
    };
    Enums: { mood: 'happy' | 'not sure' | '13+' };
    CompositeTypes: { [_ in never]: never };
  };
};`;

describe('app database names', () => {
  it('makes Kotlin names from database names', () => {
    expect(pascalName('reading_list')).toBe('ReadingList');
    expect(propertyName('story_slug')).toBe('storySlug');
    expect(propertyName('in')).toBe('`in`');
    expect(enumEntryName('not sure')).toBe('NOT_SURE');
    expect(enumEntryName('13+')).toBe('V13_PLUS');
  });

  it('treats admin and staff names as staff work', () => {
    expect(isStaffName('admin_delete_note')).toBe(true);
    expect(isStaffName('staff_languages')).toBe(true);
    expect(isStaffName('is_staff_note')).toBe(true);
    expect(isStaffName('report_item')).toBe(false);
    expect(isStaffName('badminton')).toBe(false);
  });
});

describe('app database allowlist', () => {
  const sections = readDatabaseSections(sample);

  it('reads tables, functions and enums from the types file', () => {
    expect([...sections.tables.keys()]).toEqual(['notes']);
    expect([...sections.functions.keys()]).toContain('save_note');
    expect(sections.enums.get('mood')).toEqual(['happy', 'not sure', '13+']);
  });

  it('refuses a staff function, even when the database has it', () => {
    const list = JSON.stringify({ tables: [], functions: ['admin_delete_note'] });
    expect(() => readAllowlist(list, sections)).toThrow(/staff work/);
  });

  it('refuses a name the database does not have', () => {
    const list = JSON.stringify({ tables: ['nothing_here'], functions: [] });
    expect(() => readAllowlist(list, sections)).toThrow(/isn't in/);
  });

  it('lists no staff name in the real allowlist', () => {
    const list = JSON.parse(readFileSync(`${root}/${allowlistFile}`, 'utf8')) as {
      tables: string[];
      functions: string[];
    };
    expect([...list.tables, ...list.functions].filter(isStaffName)).toEqual([]);
  });

  it("leaves the team's totals out of the real allowlist (S1-E1-17)", () => {
    // They are read with a key that no app may ever hold (SECURITY thread, 23 Dec 2026).
    expect(readFileSync(`${root}/${allowlistFile}`, 'utf8')).not.toContain('platform_total');
  });
});

describe('app database Kotlin', () => {
  const files = buildDatabaseFiles(root);
  const functions = files.get(`${databaseFolder}/DatabaseFunctions.kt`) ?? '';
  const tables = files.get(`${databaseFolder}/DatabaseTables.kt`) ?? '';

  it('writes a call object with its name, arguments and result reader', () => {
    expect(functions).toContain('object ReportItemRpc {');
    expect(functions).toContain('const val NAME = "report_item"');
    expect(functions).toContain('@SerialName("item_type") val itemType: ReportableType,');
    expect(functions).toContain('@SerialName("details") val details: String? = null,');
    expect(functions).toContain(
      'val result: KSerializer<List<Row>> = ListSerializer(Row.serializer())',
    );
  });

  it('lets every column a function returns be null, because Postgres never promises more', () => {
    expect(functions).toContain(
      '@SerialName("report_reference") val reportReference: String? = null,',
    );
    expect(functions).toContain('@SerialName("phone_number") val phoneNumber: String? = null,');
  });

  it('leaves staff columns out of rows and staff functions out altogether', () => {
    expect(tables).toContain('data class ProfilesRow(');
    expect(tables).not.toMatch(/SerialName\("[^"]*staff[^"]*"\)/);
    expect(functions).not.toMatch(
      /Rpc \{\n\s+\/\*\* The name to call it by\. \*\/\n\s+const val NAME = "admin_/,
    );
  });

  it('matches the committed files', () => {
    expect(staleDatabaseFiles(root)).toEqual([]);
  });
});
