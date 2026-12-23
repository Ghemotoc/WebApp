/**
 * Tests for the staff guard (APPS-2e): nothing staff reaches an app (Robert, 1 Dec 2026). They
 * check each part of the guard on small samples, then run it on the real apps/ folder.
 */
import { describe, expect, it } from 'vitest';
import {
  checkApps,
  checkCode,
  checkTextFile,
  isAllowedName,
  withoutComments,
} from './app-staff-guard';

describe('staff guard', () => {
  it('ignores comments but keeps strings', () => {
    const code = 'val a = 1 // staff note\n/* admin\n block */ val b = "/staff"';
    const result = withoutComments(code);
    expect(result).not.toContain('staff note');
    expect(result).not.toContain('admin');
    expect(result).toContain('"/staff"');
  });

  it('allows member names that only mention staff', () => {
    expect(isAllowedName('story_changed_by_staff')).toBe(true);
    expect(isAllowedName('staff_change')).toBe(true);
    expect(isAllowedName('staff_changes')).toBe(false);
    expect(isAllowedName('looks_like_staff')).toBe(true);
    expect(isAllowedName('looks_like_staff_member')).toBe(false);
    expect(isAllowedName('notifications__what__pictureOpenedByStaff')).toBe(true);
  });

  it('refuses staff names', () => {
    expect(isAllowedName('hub__hubStaff__title')).toBe(false);
    expect(isAllowedName('settings__documentTitle')).toBe(false);
    expect(isAllowedName('admin_delete_story')).toBe(false);
    expect(isAllowedName('isStaff')).toBe(false);
  });

  it('finds a staff function or route in app code', () => {
    const findings = checkCode('Example.kt', 'fun load() = rpc("admin_delete_story", "/staff")');
    expect(findings.map((finding) => finding.name)).toEqual(['admin_delete_story', 'staff']);
  });

  it('passes code that names staff only in a comment or an allowed enum value', () => {
    const code = '// staff never sign in here\nval reason = "story_changed_by_staff"';
    expect(checkCode('Example.kt', code)).toEqual([]);
  });

  it('finds staff texts and staff page titles in a text file', () => {
    const xml = [
      '<resources>',
      '  <string name="hub__hubStaff__title">Hub</string>',
      '  <string name="reports__documentTitle">Reports · Admin</string>',
      '  <string name="reports__title">Reports</string>',
      '</resources>',
    ].join('\n');
    const findings = checkTextFile('values/text_reports.xml', xml);
    expect(findings.map((finding) => finding.name)).toEqual([
      'hub__hubStaff__title',
      'reports__documentTitle',
    ]);
  });

  it('finds a staff locale file copied into the apps', () => {
    const findings = checkTextFile('values/text_staff.xml', '<resources></resources>');
    expect(findings).toHaveLength(1);
  });

  it('finds nothing staff under apps/ today', () => {
    expect(checkApps(process.cwd())).toEqual([]);
  });
});
