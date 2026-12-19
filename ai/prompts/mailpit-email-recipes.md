Write the email half of a site's sign-up, password reset or login-code scenarios with the email step pack, from what the site really sends.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write the scenarios of the <sign-up|password reset|login code|order mail> email of the site <name> and run them
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site, its inbox at :8026 · container-based (DDEV by default)
# made-up addresses only (@example.com, @example.org); a suite never creates or deletes an account; no platform name in a step phrase
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-tools-mailpit.sh <name>
   where the inbox is, and what it holds
2. In the browser: send the site's form once by hand, then read the mail in the inbox: its subject, sender, link words, parts, code or files
3. bash cmd-tools-mailpit.sh <name> --latest
4. bash cmd-tools-testing.sh <name>
   the email step pack and the inbox's address, if they are not there yet
5. Write tests/features/<sign-up|password-reset|login-code|order-mail>.feature with the phrases of the pack's README and the site's own pack
6. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/<file>.feature
7. bash cmd-tools-testing.sh <name> --run --path tests/features/<file>.feature

If a step does not match, find the real phrase; never invent one. If a run fails, read its message and hint before changing anything.
When the feature is green: how many scenarios and steps passed, and what the mail showed that a person would miss.
"""
```
