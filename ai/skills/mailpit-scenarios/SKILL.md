---
name: mailpit-scenarios
description: Write webship-js scenarios for the mail a site of the Webship Workspace sends, from phrases that exist — the email step pack's steps by area (the mail that arrives, the email's subject, sender, words, parts and headers, its links and codes, its files, the web inbox), the handles of the users registry, the traps found in the real mail catcher, and three features that pass on a mail demo built with its accounts. Use when writing or fixing the email half of a sign-up, password reset or login-code scenario, checking the files a mail carries, or turning a manual look at the inbox into a feature.
---

# mailpit-scenarios

Scenarios for the mail a site sends, read in the mail catcher every DDEV project runs, in a container-based workspace
(DDEV by default), with webship-js and `@webship-js/mailpit-steps` once `bash cmd-tools-testing.sh <site>` set the
project up (it adds the pack and `mail: { url: 'https://<site>.ddev.site:8026' }` to every DDEV project). The pack goes
beside the site's own pack: that one fills in the form, this one reads the mail. Every phrase below exists in the pack or
in webship-js; a scenario names no platform. A mail demo to practise on: `bash cmd-mailpit-project.sh <name> --install
--add-users`.

## Addresses and accounts

An address in a step is an address (made up: `@example.com`, `@example.org`) or a handle of the users registry with an
email (`"editor"`). Never write a password; never create or delete an account in a suite.

## The mail that arrives

Only the mail that arrived after the scenario started counts. A step that expects mail waits for it (15 seconds by
default, `mail.wait`).

```gherkin
Given the inbox is empty
Then an email to "visitor@example.org" should arrive
Then an email to "editor" with the subject "Reset your password" should arrive
Then no email to "nobody@example.org" should arrive
Then 2 emails to "visitor@example.org" should have arrived
When I open the newest email to "editor" with the subject "Reset your password"
```

## The email

```gherkin
Then the email subject should be "Reset your password"
Then the email subject should contain "Confirm"
Then the email should be from "noreply@example.org"
Then the email should be from "Webship Mail Demo"
Then the email should be sent to "editor@example.com"
Then the email should be copied to "copy@example.org"
Then the email should reply to "reports@example.org"
Then the email body should contain "Someone asked to reset the password"
Then the email text should contain "The link works for one hour."
Then the email HTML should contain "Confirm my address"
Then the email should have an HTML part and a text part
Then the email should be plain text only
Then the email header "X-Webship-Demo" should be "password-reset"
Then the email should have the header "Message-Id"
```

## Links and codes

```gherkin
Then the email should have a link "Reset my password"
Then the email should have a link to "/reset-password?token="
When I follow the link "Reset my password" in the email
When I follow the link to "/confirm?token=" in the email
When I follow the first link in the email
Then every link in the email should work
Then the email should contain a 6-digit code
When I fill in "Code" with the 6-digit code from the email
```

## Files

```gherkin
Then the email should have 2 attachments
Then the email should have the attachment "notes.txt"
Then the attachment "report.pdf" should be of the type "application/pdf"
Then the attachment "notes.txt" should contain "Visits: 42"
Then the attachment "report.pdf" should be the same as the file "report.pdf"
```

## The web inbox

```gherkin
When I go to the inbox
When I search the inbox for "to:editor@example.com"
Then the inbox should list the email "Reset your password"
Then the inbox should list 2 emails
Then the inbox should show 2 unread emails
When I open the email "Reset your password" in the inbox
When I open the email in the inbox
When I switch to the "Text" view of the email
Then the email view should show "To choose a new password, open this link:"
Then the "To" of the opened email should show "editor@example.com"
Then the opened email should list the attachment "notes.txt"
When I delete all emails in the inbox
```

## Traps found in the real mail catcher

- Opening an email, in the inbox or through the API, marks it read: count the unread ones before opening any.
- The inbox's preview opens a link in a new tab: follow a link with `I follow the link "…" in the email`, never by a click
  in the preview.
- The catcher's own link check refuses local addresses: `every link in the email should work` checks from the test run.
- A blind copy is not shown in the catcher: no step can check one.
- `Given the inbox is empty` empties the whole inbox of the project: use it only where the scenario counts the inbox.

## Three whole features

`examples/password-reset.feature`, `examples/login-code.feature` and `examples/attachments.feature` pass on a mail demo
built with `--install --add-users`. Copy them into `tests/features/` of the project and run them (the attachments
example compares files: copy `tests/fixtures/` from the pack first):

```bash
bash cmd-tools-testing.sh <site> --run --path tests/features/password-reset.feature
```

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For the mail of a site.** Start with `ch10-authentication-authorization.md` (sign-up, password reset and the
  refusals that must not say which addresses have an account), `ch07-waiting-dynamic-content.md` (waiting for the mail
  on the catcher's own answer, never on the clock) and `ch11-api-testing-recipes.md` (reading an API).
