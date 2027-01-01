/**
 * Checks the repository settings that hosting and CI depend on (story S1-E1-01).
 * Each test names the decision it protects, so a change that breaks one is easy to trace.
 */
import { existsSync, readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

import { describe, expect, it } from 'vitest';

/**
 * Reads a file from the repository root.
 *
 * @param relativePath - path from the repository root
 * @returns the file's text
 */
function readRepositoryFile(relativePath: string): string {
  return readFileSync(fileURLToPath(new URL(`../${relativePath}`, import.meta.url)), 'utf8');
}

describe('repository setup', () => {
  it('pins Node.js 24 in .nvmrc and package.json (decided 17 Oct 2026, 13:18)', () => {
    const packageJson = JSON.parse(readRepositoryFile('package.json')) as {
      engines?: { node?: string };
    };

    expect(readRepositoryFile('.nvmrc').trim()).toBe('24');
    expect(packageJson.engines?.node).toBe('>=24 <25');
  });

  it('uses the Node version from .nvmrc in every GitHub Actions job that sets up Node', () => {
    const workflows = ['ci.yml', 'release-production.yml', 'sync-story-issues.yml'].map((name) =>
      readRepositoryFile(`.github/workflows/${name}`),
    );

    for (const workflow of workflows) {
      const setupNodeSteps = workflow.match(/uses: actions\/setup-node@/g) ?? [];
      const nvmrcSettings = workflow.match(/node-version-file: \.nvmrc/g) ?? [];
      expect(nvmrcSettings.length).toBe(setupNodeSteps.length);
    }
  });

  it('loads the bulk classics only when a person presses Run and types LOAD, ATLAS or REPORT (Robert, 26 Nov 2026)', () => {
    // The load writes to a real database, so it must never start on a push or a pull request.
    // ATLAS (fill classics' Story Atlases) and REPORT (list classics with no source) are typed the
    // same way; any other word stops the run (CLASSICS, 12 Dec 2026).
    const workflow = readRepositoryFile('.github/workflows/load-classics.yml');
    const triggers = workflow.slice(workflow.indexOf('\non:'), workflow.indexOf('\npermissions:'));

    expect(triggers).toContain('workflow_dispatch:');
    expect(triggers).not.toMatch(/\b(push|pull_request|schedule):/);
    expect(workflow).toContain(
      'if [ "$CONFIRM" != "LOAD" ] && [ "$CONFIRM" != "ATLAS" ] && [ "$CONFIRM" != "REPORT" ]; then',
    );
    expect(workflow).toContain('ON_ERROR_STOP=1');
  });

  it('sends every address to index.html on Cloudflare Pages, so reloading any page works', () => {
    // Read the rules, leaving out comments and blank lines.
    const rules = readRepositoryFile('public/_redirects')
      .split('\n')
      .map((line) => line.trim())
      .filter((line) => line !== '' && !line.startsWith('#'));
    // Cloudflare applies the first rule that matches, so the catch-all must come last: a short
    // address above it (such as /about, bundle ABOUT-1) still works, and every other address
    // still reaches the app.
    expect(rules.at(-1)).toBe('/* /index.html 200');
  });

  it('keeps the file Pinterest checks and answers it at its exact address', () => {
    expect(readRepositoryFile('public/pinterest-d2b95.html')).toMatch(
      /<meta content="[0-9a-f]{32}" name="p:domain_verify"\/>/,
    );
    expect(readRepositoryFile('public/_redirects')).toContain(
      '\n/pinterest-d2b95.html /pinterest-d2b95 200\n',
    );
  });

  it('answers 404 for a missing script or style, never the app’s own page (S1-E1-12)', () => {
    // Cloudflare Pages uses the nearest 404.html: this one covers only /assets/, whose files
    // browsers keep for a year. Cloudflare sends every 404 with "no-store".
    expect(readRepositoryFile('public/assets/404.html')).toContain('<title>404</title>');
    // One at the top would answer 404 for every address of the app, such as /library.
    expect(existsSync(new URL('../public/404.html', import.meta.url))).toBe(false);
  });

  it('has no GitHub Actions job that deploys staging or pushes migrations (Cloudflare and Supabase integrations do that)', () => {
    const ciWorkflow = readRepositoryFile('.github/workflows/ci.yml');

    expect(ciWorkflow).not.toMatch(/supabase db push|wrangler|pages deploy/);
  });

  it('never filters the CI workflow by paths or branches on pull requests, which would leave required checks pending', () => {
    // GitHub docs, "Skip workflow runs": a workflow skipped by path or branch filtering leaves its
    // checks "Pending" and blocks the merge. Skip single jobs with `if:` instead (24 Oct 2026).
    const ciWorkflow = readRepositoryFile('.github/workflows/ci.yml');

    expect(ciWorkflow).not.toMatch(/^\s*(paths|paths-ignore|branches-ignore):/m);
    expect(ciWorkflow).not.toMatch(/^ {2}pull_request:\n(?:\s+#.*\n)*\s+branches:/m);
  });

  it('runs the database and browser tests on every pull request, and the browser tests on main once a night', () => {
    // Robert, 8 Nov 2026: the repository is public, so the full suite runs in CI on every pull
    // request (replaces "only after the merge", 1 Nov 2026, which saved Actions minutes).
    const ciWorkflow = readRepositoryFile('.github/workflows/ci.yml');
    const gate = 'needs: [checks]\n';
    // S1-E1-28 (Quinn, 1 Jan 2027): after a merge the browser tests don't repeat what the pull
    // request ran. Only "push" is left out, so a pull request can never skip them.
    const databaseCondition = "if: '!cancelled()'";
    const browserCondition = "if: ${{ !cancelled() && github.event_name != 'push' }}";
    const answerCondition = "if: ${{ always() && github.event_name != 'push' }}";

    // NOTICE-1: marking a draft ready doesn't repeat the checks its commit already had.
    expect(ciWorkflow).toContain('types: [opened, synchronize, reopened]\n');
    expect(ciWorkflow.split(gate)).toHaveLength(3);
    expect(ciWorkflow.split(databaseCondition)).toHaveLength(2);
    expect(ciWorkflow.split(browserCondition)).toHaveLength(2);
    expect(ciWorkflow.split(answerCondition)).toHaveLength(2);
    expect(ciWorkflow).toContain("- cron: '20 1 * * *'");
    expect(ciWorkflow).toContain('test "$SHARDS_RESULT" = "success"');
    expect(ciWorkflow).not.toContain('only-docs-changed');
  });

  it("lets the checks on main finish, and cancels only a pull request's older run (NOTICE-1)", () => {
    for (const workflow of ['ci.yml', 'apps.yml']) {
      const text = readRepositoryFile(`.github/workflows/${workflow}`);
      expect(text).toContain("cancel-in-progress: ${{ github.ref != 'refs/heads/main' }}");
    }
  });

  it('skips the iPhone job, on a pull request and on main, only when surely no app code changed (S1-E1-08, S1-E1-26)', () => {
    const appsWorkflow = readRepositoryFile('.github/workflows/apps.yml');
    // The comparison runs for both. When it fails, the answer is empty and the iPhone job runs.
    expect(appsWorkflow).not.toContain("if: github.event_name == 'pull_request'");
    expect(appsWorkflow).toContain(
      "if: ${{ !cancelled() && needs.app-changes.outputs.changed != 'false' }}",
    );
    // On main the comparison starts at the commit before the push, so no commit of it is missed.
    expect(appsWorkflow).toContain(
      "MAIN_BEFORE_PUSH: ${{ github.event_name == 'push' && github.event.before || '' }}",
    );
    // Each merge to main has its own group, so no merge pushes out another one's waiting check.
    expect(appsWorkflow).toContain(
      "group: apps-${{ github.event_name == 'push' && github.sha || github.ref }}",
    );
    // The workflow itself always starts, so its checks are never left waiting.
    expect(appsWorkflow).not.toMatch(/^\s*(paths|paths-ignore|branches-ignore):/m);
  });

  it('fails the quick checks on a high or critical package hole and keeps packages updated weekly (architecture 1.9)', () => {
    const ciWorkflow = readRepositoryFile('.github/workflows/ci.yml');
    expect(ciWorkflow).toContain('npm audit --audit-level=high');
    const dependabot = readRepositoryFile('.github/dependabot.yml');
    expect(dependabot).toContain('package-ecosystem: npm');
    expect(dependabot).toContain('interval: weekly');
  });

  it('starts the local Supabase in CI through the three-try script, so a busy image registry does not fail a job (QA-9)', () => {
    const ciWorkflow = readRepositoryFile('.github/workflows/ci.yml');
    expect(ciWorkflow).toContain('scripts/ci/start-supabase.sh db start');
    expect(ciWorkflow).toContain('scripts/ci/start-supabase.sh start -x');
    expect(ciWorkflow).not.toMatch(/run: npx supabase (db )?start/);
    const startScript = readRepositoryFile('scripts/ci/start-supabase.sh');
    expect(startScript).toContain('npx supabase stop --no-backup');
  });

  it('has a code tour that covers where the app starts, how a click travels, where things live and where to start reading', () => {
    const codeTour = readRepositoryFile('docs/code-tour.md');

    expect(codeTour).toMatch(/^## Where the app starts$/m);
    expect(codeTour).toMatch(/^## How a click travels$/m);
    expect(codeTour).toMatch(/^## Where things live$/m);
    expect(codeTour).toMatch(/^## Start here\b/m);
  });
});
