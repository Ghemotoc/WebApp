/**
 * The CI guard that keeps staff out of the apps (APPS-2e, ADR 0017; CLAUDE.md, section Apps).
 *
 * Rule (Robert, 1 Dec 2026): staff stay on the website. No staff screen, staff route, `admin_*`
 * function, staff table, staff text file or staff colour may reach an app, desktop included.
 * The generators already leave staff out (APPS-2a to 2d); this guard checks what actually sits
 * under `apps/`, so a hand-written screen or a generator bug can't slip one in.
 *
 * Who runs it: `npm run apps:staff-guard` (CI, job "checks", and scripts/run-all-checks.sh).
 * What it reads: every text file under apps/ except build output and Markdown (the README may
 * explain the rule). What it reports: each file and name that breaks the rule; it exits with 1.
 *
 * What counts as staff, file by file:
 * - Code (Kotlin, Swift, Gradle, JSON, plists, Xcode files): every name with "staff" or "admin" in
 *   it, comments left out. Four kinds are allowed: a generated text name whose keys pass
 *   `isStaffPath()` (a member's notice that staff changed their story), a database enum value
 *   naming a staff action on a member's things (`story_changed_by_staff`), the one answer that
 *   turns down a member's username (`looks_like_staff`, APPS-3f), and the one part of a member's
 *   own notice that says what changed about their story (`staff_change`, S1-E16-23).
 * - Compose text files: each text's name must pass `isStaffPath()`, a staff locale file must have
 *   no text file at all, and no page title may end in the staff site's "· Staff" or "· Admin".
 */
import { existsSync, readdirSync, readFileSync, statSync } from 'node:fs';
import { extname, join, relative } from 'node:path';
import { fileURLToPath } from 'node:url';

import { isStaffPath, staffFiles } from './staff-texts';

/** The folder the guard checks. */
export const appsFolder = 'apps';

/** Folders never checked: build output, caches and editor settings. */
const skippedFolders = new Set([
  '.gradle',
  '.idea',
  '.kotlin',
  'build',
  'DerivedData',
  'node_modules',
  'xcuserdata',
]);

/** Files read as code. Markdown and pictures are left out. */
const codeExtensions = new Set([
  '.entitlements',
  '.gradle',
  '.json',
  '.kt',
  '.kts',
  '.pbxproj',
  '.plist',
  '.properties',
  '.strings',
  '.swift',
  '.toml',
  '.xcconfig',
  '.xcprivacy',
  '.xcstrings',
  '.xml',
  '.yaml',
  '.yml',
]);

/** Database enum values naming what staff did to a member's things, which members are told. */
const memberNoticeOfStaffAction = /^[a-z0-9_]+_by_staff$/i;

/** What check_handle() answers when a member picks a username that would pass for one of ours. */
const memberUsernameAnswer = 'looks_like_staff';

/** The part of my_notifications() that tells a writer what changed about their story, and why. */
const memberNoticeDetail = 'staff_change';

/** A name with staff or admin in it. */
const staffLikeName = /[A-Za-z0-9_]*(?:staff|admin)[A-Za-z0-9_]*/gi;

/** A page title of the staff site, in English or Romanian. */
const staffPageTitle = /·\s*(?:Staff|Admin|Administrare|Echipă)\s*$/;

/** One rule broken in one file. */
export interface StaffFinding {
  /** The file, from the repository root. */
  file: string;
  /** The name or text that broke the rule. */
  name: string;
  /** Why it isn't allowed. */
  reason: string;
}

/**
 * Takes the comments out of Kotlin, Swift or Gradle code, keeping strings, so a comment that
 * explains the staff rule doesn't trip the guard while a "/staff" route in a string still does.
 *
 * @param code the source text.
 * @returns the code with `//` and `/* *\/` comments replaced by spaces.
 */
export function withoutComments(code: string): string {
  // One pattern finds, from left to right, a string (double or single quotes, with escapes), a
  // line comment or a block comment. Strings come first in the pattern, so "//" inside a string
  // stays part of the string.
  const stringOrComment = /"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|\/\/[^\n]*|\/\*[\s\S]*?(?:\*\/|$)/g;
  // Strings are kept as they are; each comment becomes one space.
  return code.replace(stringOrComment, (match) => (match.startsWith('/') ? ' ' : match));
}

/**
 * Says whether a staff-like name in code is one of the four allowed kinds.
 *
 * @param name the name found.
 * @returns true for a member text name that passes `isStaffPath()`, a `…_by_staff` value,
 *   the username answer and the detail of a member's notice.
 */
export function isAllowedName(name: string): boolean {
  if (memberNoticeOfStaffAction.test(name)) return true;
  if (name === memberUsernameAnswer || name === memberNoticeDetail) return true;
  // Generated text names join the file name and keys with two underscores.
  const parts = name.split('__');
  if (parts.length < 2) return false;
  return !isStaffPath(parts) && !staffFiles.includes(parts[0] ?? '');
}

/**
 * Checks one code file.
 *
 * @param file the file's path from the repository root.
 * @param text its contents.
 * @returns the names that break the rule.
 */
export function checkCode(file: string, text: string): StaffFinding[] {
  const isSource = ['.kt', '.kts', '.swift', '.gradle'].includes(extname(file));
  const code = isSource ? withoutComments(text) : text;
  const findings: StaffFinding[] = [];
  for (const name of new Set(code.match(staffLikeName) ?? [])) {
    if (isAllowedName(name)) continue;
    findings.push({ file, name, reason: 'a staff or admin name in app code' });
  }
  return findings;
}

/**
 * Checks one generated Compose text file (`values*\/text_<file>.xml`).
 *
 * @param file the file's path from the repository root.
 * @param text its contents.
 * @returns the texts that break the rule.
 */
export function checkTextFile(file: string, text: string): StaffFinding[] {
  const findings: StaffFinding[] = [];
  // Step 1: a staff locale file never gets a text file.
  const localeFile = /text_([A-Za-z0-9]+)\.xml$/.exec(file)?.[1] ?? '';
  if (staffFiles.includes(localeFile)) {
    findings.push({ file, name: localeFile, reason: 'a staff locale file in the apps' });
  }
  // Step 2: each text's name must pass the staff check, and no title may be a staff page's.
  const entries = text.matchAll(/<(?:string|plurals|string-array) name="([^"]+)"[^>]*>([^<]*)/g);
  for (const [, name = '', value = ''] of entries) {
    if (isStaffPath(name.split('__'))) {
      findings.push({ file, name, reason: 'a staff text in the apps' });
    } else if (name.endsWith('documentTitle') && staffPageTitle.test(value.trim())) {
      findings.push({ file, name, reason: 'the title of a staff page' });
    }
  }
  return findings;
}

/**
 * Lists the files the guard reads.
 *
 * @param folder the folder to walk.
 * @returns every code file under it, skipping build output.
 */
export function filesToCheck(folder: string): string[] {
  const found: string[] = [];
  for (const entry of readdirSync(folder)) {
    if (skippedFolders.has(entry)) continue;
    const path = join(folder, entry);
    if (statSync(path).isDirectory()) found.push(...filesToCheck(path));
    else if (codeExtensions.has(extname(entry))) found.push(path);
  }
  return found.sort();
}

/**
 * Checks everything under apps/.
 *
 * @param root the repository root.
 * @returns every finding, empty when the apps hold nothing staff.
 */
export function checkApps(root: string): StaffFinding[] {
  const folder = join(root, appsFolder);
  if (!existsSync(folder)) return [];
  const findings: StaffFinding[] = [];
  for (const path of filesToCheck(folder)) {
    const file = relative(root, path);
    const text = readFileSync(path, 'utf8');
    const isComposeText = file.includes('composeResources') && /\/text_[^/]+\.xml$/.test(file);
    findings.push(...(isComposeText ? checkTextFile(file, text) : checkCode(file, text)));
  }
  return findings;
}

/** Runs from the command line and fails when anything staff is found. */
function main(): void {
  const findings = checkApps(process.cwd());
  if (findings.length === 0) {
    console.log('Nothing staff under apps/.');
    return;
  }
  for (const finding of findings) {
    console.error(`${finding.file}: ${finding.name} (${finding.reason})`);
  }
  console.error('Staff stay on the website (CLAUDE.md, section Apps). Take these out of apps/.');
  process.exit(1);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
