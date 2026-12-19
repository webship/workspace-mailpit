Build a mail demo project with its accounts in a sites folder and prove the email steps with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the mail demo project named <name> with its accounts in this sites folder and test its mail with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site, its inbox at :8026 · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a project somebody still needs
# a generic project with no database (the web container capped at 512 MB): check free -g and df -h / first
# nothing on the host: the demo and the mail catcher run in the project's web container; made-up addresses only, no outside mail server
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-mailpit-project.sh <name> --install --add-users
   (the mail demo of the email step pack, the accounts administrator and editor)
2. bash cmd-tools-mailpit.sh <name>
   tell me the release of the mail catcher, the address of the demo and of the inbox
3. bash cmd-tools-testing.sh <name>
   webship-js, the email step pack, the inbox's address, the users registry and tests/features/mail.feature
4. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/mail.feature
5. bash cmd-tools-testing.sh <name> --run --path tests/features/mail.feature
6. bash cmd-tools-mailpit.sh <name> --list

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release of the mail catcher, how many scenarios and steps passed.
Then ask me whether to keep the project or remove it with: bash cmd-tools-remove.sh <name>
"""
```
