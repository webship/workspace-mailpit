import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-mailpit.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. A mail
 * demo of this plugin has the builder's .ddev/config.mailpit.yaml; another project is a DDEV project of its platform.
 */
function project(kind: 'mailpit' | 'drupal' | 'other-runtime') {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'mailpit-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  if (kind === 'other-runtime') fs.rmSync(path.join(dir, '.ddev'), { recursive: true });
  else fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'mailpit') fs.writeFileSync(path.join(dir, '.ddev', 'config.mailpit.yaml'), 'web_extra_daemons:\n  - name: mail-demo\n');
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'mailpit');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ ! -t 0 ] ; then cat > /dev/null ; fi ;',
    '  case "$*" in',
    '    *api/v1/messages?limit=*) echo \'{"total":2,"unread":1,"messages":[{"Created":"2026-12-19T10:00:00Z","To":[{"Address":"editor@example.com"}],"Subject":"Reset your password","Attachments":0}]}\' ;;',
    '    *api/v1/info*) echo \'{"Version":"v1.35.1"}\' ;;',
    '  esac',
    '  return 0 ;',
    '}',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the demo\'s accounts: administrator and editor, at example addresses', () => {
  const r = bash('set_mailpit_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; m="user_${u}_mail" ; f="user_${u}_full" ; echo "${!n}|${!m}|${!f}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  const rows = r.stdout.trim().split('\n').map((l) => l.split('|'));
  assert.deepStrictEqual(rows.map((x) => x[0]), ['administrator', 'editor']);
  for (const [name, mail] of rows) assert.strictEqual(mail, `${name}@example.com`);
  assert.deepStrictEqual(rows.map((x) => x[2]), ['Administrator Test', 'Editor Test']);
});

test('adding the accounts writes the demo\'s accounts file; cancelling empties it; no password anywhere', () => {
  const p = project('mailpit');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const add = bash('set_mailpit_users ; add_mailpit_users', env);
  assert.strictEqual(add.status, 0, add.stderr + add.stdout);
  const file = path.join(p.dir, 'site', 'accounts.json');
  assert.deepStrictEqual(JSON.parse(fs.readFileSync(file, 'utf8')), {
    administrator: { email: 'administrator@example.com', name: 'Administrator Test' },
    editor: { email: 'editor@example.com', name: 'Editor Test' },
  });
  assert.doesNotMatch(fs.readFileSync(file, 'utf8') + add.stdout, /dD\.123123ddd/, 'no password in the file or the output');
  const cancel = bash('set_mailpit_users ; cancel_mailpit_users', env);
  assert.strictEqual(cancel.status, 0, cancel.stderr + cancel.stdout);
  assert.deepStrictEqual(JSON.parse(fs.readFileSync(file, 'utf8')), {});
});

test('the accounts tools refuse a project that is not a mail demo, and change nothing', () => {
  const p = project('drupal');
  const r = bash('set_mailpit_users ; add_mailpit_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /is not a mail demo project of this plugin/);
  assert.ok(!fs.existsSync(path.join(p.dir, 'site')));
});

test('the inbox tool reads any DDEV project\'s mail catcher from its web container, and empties only that one', () => {
  const p = project('drupal');
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, ADD_USERS: '', CANCEL_USERS: '' };
  const fn = 'trim_project_name() { : ; } ;';
  const list = bash(`${fn} mailpit_tool`, { ...env, LIST: 'yes', LIMIT: '5' });
  assert.strictEqual(list.status, 0, list.stderr + list.stdout);
  assert.match(list.stdout, /2 emails, 1 unread\./);
  assert.match(list.stdout, /editor@example\.com\s+Reset your password/);
  const clear = bash(`${fn} mailpit_tool`, { ...env, CLEAR: 'yes' });
  assert.match(clear.stdout, /The inbox of site1 is empty now\./);
  const status = bash(`${fn} mailpit_tool`, env);
  assert.match(status.stdout, /the mail catcher v1\.35\.1/);
  assert.match(status.stdout, /https:\/\/site1\.ddev\.site:8026/);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec curl -fsS -X GET 'http:\/\/127\.0\.0\.1:8025\/api\/v1\/messages\?limit=5'/);
  assert.match(recorded, /ddev exec curl -fsS -X DELETE 'http:\/\/127\.0\.0\.1:8025\/api\/v1\/messages'/);
});

test('the inbox tool says so for a project that is not a DDEV project', () => {
  const p = project('other-runtime');
  const r = bash('trim_project_name() { : ; } ; mailpit_tool', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stderr, /is not a DDEV project/);
});

test('the builder refuses a bad name and --add-users without --install, before it changes anything', () => {
  const p = project('mailpit');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log') };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const users = bash(`${fn} mailpit_build`, { ...env, PROJECT_NAME: 'site2', ADD_USERS: 'yes', INSTALL: '' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  const name = bash(`${fn} mailpit_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [users, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the builder writes the claim, the memory cap and the demo from a pack tarball or folder', () => {
  const p = project('mailpit');
  const src = fs.mkdtempSync(path.join(os.tmpdir(), 'mailpit-pack-'));
  fs.mkdirSync(path.join(src, 'site', 'files'), { recursive: true });
  fs.writeFileSync(path.join(src, 'site', 'server.js'), '// demo\n');
  fs.writeFileSync(path.join(src, 'site', 'files', 'notes.txt'), 'notes\n');
  const r = bash(`mailpit_write_ddev_config "${p.dir}" site1.ddev.site && MAILPIT_STEPS_SOURCE="${src}" mailpit_fetch_demo "${p.dir}"`);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const claim = fs.readFileSync(path.join(p.dir, '.ddev', 'config.mailpit.yaml'), 'utf8');
  assert.match(claim, /  - APP_URL=https:\/\/site1\.ddev\.site/);
  assert.match(fs.readFileSync(path.join(p.dir, '.ddev', 'docker-compose.mailpit-memory.yaml'), 'utf8'), /mem_limit: 512m/);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'site', 'server.js'), 'utf8'), '// demo\n');
  assert.ok(fs.existsSync(path.join(p.dir, 'site', 'files', 'notes.txt')));
});

test('the testing hook adds the pack and the inbox to any DDEV project, once, and changes nothing else', () => {
  const p = project('drupal');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const first = bash(`testing_configure_mailpit "${p.dir}"`, env);
  assert.strictEqual(first.status, 0, first.stderr + first.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/mailpit-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/mailpit-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /mail: \{ url: process\.env\.MAIL_URL \|\| 'https:\/\/site1\.ddev\.site:8026', wait: 15 \},/);
  assert.doesNotMatch(cucumber, /users:|tags:/, 'the platform\'s own pack keeps its accounts and tags');
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'http:\/\/localhost:8080'/, 'the address is the platform hook\'s to set');
  assert.ok(!fs.existsSync(path.join(p.dir, 'tests', 'features', 'mail.feature')), 'no feature for another platform\'s site');
  const again = bash(`testing_configure_mailpit "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook gives a mail demo its accounts, the tags, its address and a first feature', () => {
  const p = project('mailpit');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const r = bash(`testing_configure_mailpit "${p.dir}"`, env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /editor: \{ username: 'editor', email: 'editor@example\.com', name: 'Editor Test' \},/);
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/);
  assert.match(fs.readFileSync(path.join(p.dir, 'tests', 'features', 'mail.feature'), 'utf8'), /When I follow the link "Reset my password" in the email/);
});

test('the testing hook leaves a project of another runtime alone', () => {
  const p = project('other-runtime');
  const r = bash(`testing_configure_mailpit "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.strictEqual(r.status, 0, r.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
  assert.strictEqual(r.stdout, '');
});
