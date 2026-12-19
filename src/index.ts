/**
 * The mail catcher for Webship Workspace: a plugin for the mail every project sends.
 *
 * Every DDEV project runs a mail catcher (Mailpit) in its web container. What the package carries is placed by the
 * installer from the manifest: the mail demo builder and the inbox tool in the sites folders, their functions and
 * argparse under core/scripts/plugins/mailpit/ (with the first feature of a mail demo), and its AI items (ai/ in this
 * package) in the folder of their kind: the agents in AI Agents, the skill in AI Skills, the command in AI Commands, the
 * prompts in AI Prompts. Its testing hook adds the email step pack and the address of the project's inbox to the
 * testing setup of every DDEV project. The dashboard needs nothing drawn for it: the builder is in the Build list
 * because it is a cmd-*-project.sh, the row menus are the core's, the AI items are listed like any other. What
 * register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A mail demo is a generic DDEV project: the plugin claims it with .ddev/config.mailpit.yaml, and
 * the core's tools call its functions under mailpit.
 */
export const PLATFORM = 'mailpit';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-mailpit-project.sh', 'cmd-tools-mailpit.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['mailpit-site-builder', 'mailpit-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['mailpit-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['mailpit-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['mailpit-build-and-test', 'mailpit-email-recipes'];

/** What the assistant is told about the mail catcher in this workspace. */
export function assistantContext(): string {
  return [
    'The mail catcher (a plugin, @webship.co/workspace-mailpit): every DDEV project runs one (Mailpit) in its web container,',
    'so a site\'s mail never leaves the machine; its inbox answers at https://<name>.ddev.site:8026.',
    '`bash cmd-tools-mailpit.sh <name>` from a sites folder (dev, test, sandboxes, demos) says where a project\'s inbox is and what it holds;',
    '`--list` lists the newest emails, `--latest` shows the newest in full, `--clear` empties that project\'s inbox, `--info` names the release.',
    'A mail demo is built with `bash cmd-mailpit-project.sh <name> --install --add-users`: a generic project with no database (512 MB) whose pages',
    'send a sign-up, a password reset, a login code and a report with files to its own inbox; `--add-users` gives it the accounts administrator and editor (@example.com).',
    '`bash cmd-tools-testing.sh <name>` adds the email step pack @webship-js/mailpit-steps and the address of the inbox to the tests of every DDEV project; `--run` runs the suite.',
    `For mail work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Made-up addresses only: never an outside mail server, a real mailbox or an account anywhere.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
