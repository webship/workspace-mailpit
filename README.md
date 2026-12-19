# @webship.co/workspace-mailpit

<p align="center"><img src="https://raw.githubusercontent.com/webship/mailpit-steps/2.0.x/assets/logo.svg" alt="Mailpit logo" width="96"></p>

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-mailpit) · [GitHub](https://github.com/webship/workspace-mailpit) · [Issues](https://github.com/webship/workspace-mailpit/issues) · [Releases](https://github.com/webship/workspace-mailpit/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

The mail catcher for the [Webship Workspace](https://github.com/webship/workspace) dashboard. Every DDEV project runs
a mail catcher, [Mailpit](https://github.com/axllent/mailpit), in its web container: the site's mail goes there, never
out, and its inbox answers at `https://<project>.ddev.site:8026`. This plugin makes that inbox a part of the workspace:

- a tool that reads and empties the inbox of **any** project of a sites folder, from its web container;
- the [email step pack](https://github.com/webship/mailpit-steps) wired into the testing setup of **every** DDEV
  project, with the address of its inbox, so the suite of any platform can read the mail its site sends (the confirm
  link of a sign-up, the reset link of a password reset, a login code, the files of an order mail);
- a builder for a mail demo project, whose pages send the mail of those recipes to its own inbox, with its accounts;
- its AI items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a mail demo is a row like any other, so the row menus the core
draws (start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its demos with a file of its
own (`.ddev/config.mailpit.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The demo's accounts](#the-demos-accounts)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its demo the way the
workspace's Node.js plugins do: a generic project whose web container runs the app as a daemon.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-mailpit --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate mailpit --with-needs                        # plugins.mailpit in settings.yml
bash core/scripts/plugins.sh --install mailpit                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure mailpit                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require mailpit --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove mailpit` then takes the package out of
the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-mailpit-project.sh`, `cmd-tools-mailpit.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `mailpit-site-builder`, `mailpit-tester` | `ai-agents/` |
| The skill `mailpit-scenarios` | `ai-skills/` |
| The command `/mailpit-test` | `ai-commands/` |
| The prompts `mailpit-build-and-test`, `mailpit-email-recipes` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate mailpit --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install mailpit
```

Everything runs in containers, through the container tool the workspace already needs: the inbox tool asks the
project's mail catcher with curl in its web container, and the demo is Node.js in the same container (npm fetches it
from the step pack's package). The plugin asks for no command of its own on the machine (python3 formats the inbox
tool's answers, as for the core's own tools). Its projects run on DDEV, the workspace's default runtime; the builder and
the inbox tool do not serve the other runtimes of the workspace yet (a project of another runtime has the mail catcher
of that runtime).

A mail demo is light: one web container capped at 512 MB, no database, about 100 MB of memory in use, on the image the
workspace's generic projects share.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-mailpit-project.sh` | The builder, in the Build list as **Mail catcher (a mail demo, with its inbox)**, installed into every sites folder |
| `commands/cmd-tools-mailpit.sh` | The inbox of any DDEV project of the folder: where it is and what it holds, the newest emails, the newest in full, an empty inbox, the release; a mail demo's accounts |
| `scripts/functions/fun-mailpit.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_mailpit_users`, `add_mailpit_users`, `cancel_mailpit_users`, `testing_configure_mailpit`) |
| `scripts/args/arg-mailpit.sh`, `arg-mailpit-tool.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a mail demo gets when testing is set up (`tests/features/mail.feature`) |
| `ai/agents/mailpit-site-builder.md` | The agent that builds mail demos and reads inboxes with these commands |
| `ai/agents/mailpit-tester.md` | The agent that writes and runs mail scenarios with the email step pack |
| `ai/skills/mailpit-scenarios/` | The skill: the step pack's phrases by area, the traps found in the real mail catcher, three example features |
| `ai/commands/mailpit-test.md` | The slash command `/mailpit-test <site>`: set up, match every step, run, report |
| `ai/prompts/mailpit-build-and-test.md`, `mailpit-email-recipes.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about the mail catcher here |
| `features/mailpit.feature` | Scenarios for the dashboard's own browser suite |

The demo itself (`site/server.js` and `site/files/` of `@webship-js/mailpit-steps`) is not copied here: the builder
takes it from the step pack's package at the release line it pins (`^2.0.0`), so the demo the workspace builds is the
one the pack's CI proves. `MAILPIT_STEPS_SOURCE=<a package tarball or a checkout of the pack>` takes it from there
instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

The mail catcher is not a platform of its own: it is in every project. The plugin keeps the shape of the reference and
changes only this:

| | WordPress (the reference) | The mail catcher |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database, Node.js 24: the demo is the web server |
| Recognised by | The DDEV project type | The file `.ddev/config.mailpit.yaml`: the demo as a daemon of the web container, its port, its settings, and the plugin's claim on the project |
| Getting the code | `wp core download` | The demo of the step pack (`npm pack @webship-js/mailpit-steps`), unpacked in the web container |
| Accounts | WP-CLI | The demo's accounts file (`site/accounts.json`): the addresses its "Forgot password" page mails a link to; no password |
| Testing hook | Only its own sites | **Every** DDEV project gets the email step pack and the address of its inbox; a mail demo also gets its accounts, the tags and a first feature |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`mailpit`) |

No public domain, no outside mail server and no account anywhere. Mailpit is under the MIT licence.

## The commands

Run them from a sites folder. `--help` is safe on both.

### The inbox of any project

```bash
cd ~/workspace/dev
bash cmd-tools-mailpit.sh mysite                     # where its inbox is, how many emails it holds, the release
bash cmd-tools-mailpit.sh mysite --list              # the newest emails: when, to whom, the subject, the files
bash cmd-tools-mailpit.sh mysite --list --limit 50
bash cmd-tools-mailpit.sh mysite --latest            # the newest email in full: sender, addresses, subject, files, text
bash cmd-tools-mailpit.sh mysite --clear             # empty that project's inbox (only that project's)
bash cmd-tools-mailpit.sh mysite --info              # the release of its mail catcher
```

`mysite` is any DDEV project of the folder, of any platform. The requests go from its web container to its mail
catcher (`http://127.0.0.1:8025` there): no port of the host, no certificate.

### Build a mail demo

```bash
bash cmd-mailpit-project.sh mailpitsite --install --add-users     # the demo, its accounts, its inbox
bash cmd-mailpit-project.sh mailpitbare                           # the project and its mail catcher only
```

| Flag | What it does |
| --- | --- |
| `--install` | The mail demo of the step pack, its mail going to the project's own mail catcher. Without it the project and its mail catcher only |
| `--add-users` | With `--install`: the accounts administrator and editor, the addresses the demo mails a reset link to |
| `--launch` | Open the inbox when it is ready |

The demo answers at `https://mailpitsite.ddev.site`, its inbox at `https://mailpitsite.ddev.site:8026`. A project of
the same name is deleted first. A build takes about a minute.

| Page | The mail it sends |
| --- | --- |
| `/sign-up` | "Confirm your address": text and HTML, a link to `/confirm` |
| `/forgot-password` | "Reset your password": text and HTML, a link to `/reset-password`, only to an account's address |
| `/login-code` | "Your login code": plain text, a six-digit code for the next page |
| `/report` | "Your report": the files chosen (`notes.txt`, `report.pdf`), a copy, a Reply-To |

### The demo's accounts

| Account | Address | Handle in the tests |
| --- | --- | --- |
| `administrator` | `administrator@example.com` | `administrator` |
| `editor` | `editor@example.com` | `editor` |

They are the addresses the demo's "Forgot password" page mails a reset link to, written to its accounts file
(`site/accounts.json`, read on every request): no password. **Cancel** empties the file, and the page then mails
nobody.

```bash
bash cmd-tools-mailpit.sh mailpitsite --add-users        # the accounts again
bash cmd-tools-mailpit.sh mailpitsite --cancel-users     # take them away
bash cmd-tools-add-users.sh mailpitsite mailpit          # the core's tools, with the plugin's list (the row's Tests menu)
bash cmd-tools-cancel-users.sh mailpitsite mailpit
```

### Test the mail of a site

```bash
bash cmd-tools-testing.sh mysite                 # webship-js, the site's own pack, the email step pack, the inbox's address
bash cmd-tools-testing.sh mysite --run           # run the suite in the container
bash cmd-tools-testing.sh mailpitsite --run --path tests/features/mail.feature
```

`cmd-tools-testing.sh` is the workspace's own. For **every** DDEV project it also adds `@webship-js/mailpit-steps`
to `package.json`, lists its step definitions in `cucumber.js` after webship-js's own, and writes the address of the
project's inbox (`mail: { url: 'https://<project>.ddev.site:8026' }`); the platform's own pack keeps its accounts and
its tags. A mail demo also gets its accounts in the users registry, the tags that keep the pack's assertions that must
fail out of a normal run, its address in place of the starter's `http://localhost:8080`, and
`tests/features/mail.feature`. Run it again and it adds what is missing and keeps what you changed.

A scenario of your own reads like this one, from the step pack's phrases beside the site's (the skill
`mailpit-scenarios` lists them by area):

```gherkin
Feature: The password reset mail
  Scenario: The reset email reaches the account and its link opens the reset page
    Given I am on "/forgot-password"
    When I fill in "Email address" with "editor@example.com"
    And I press "Send me a link"
    And I open the newest email to "editor" with the subject "Reset your password"
    Then the email should be from "noreply@example.org"
    And every link in the email should work
    When I follow the link "Reset my password" in the email
    Then I should see "Choose a new password"
```

`tests/features/mail.feature` and the features of the step pack pass on a demo built with `--install --add-users`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `mailpit-site-builder` | Build a mail demo, read or empty the inbox of any project, in containers only |
| Agent | `mailpit-tester` | Set the testing stack up, look at the site's form and the inbox in the Playwright MCP browser first, write the email half of a scenario from the pack's steps and run it; it never creates an account in a suite and never writes a platform name into a step phrase |
| Skill | `mailpit-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the traps found in the real mail catcher, and three features that pass on a mail demo |
| Command | `/mailpit-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `mailpit-build-and-test` | Start a session that builds a mail demo, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `mailpit-email-recipes` | Start a session that writes and runs the email scenarios of a site, from what it really sends |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh mailpit-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh mailpit-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh mailpit-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/mailpit.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## Logo

The logo is the mark of Mailpit (MIT), shown from the step pack's repository. The Mailpit name and logo belong to their
owner; this plugin is not affiliated with or endorsed by them.
