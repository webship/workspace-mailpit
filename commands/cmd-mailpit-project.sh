#!/usr/bin/env bash

# workspace-name: Mail catcher (a mail demo, with its inbox)

# Installed by the mail catcher plugin (plugins.sh --install mailpit); __WORKSPACE__ is the workspace it was installed
# into.
#
# Build a mail demo project in containers: a generic project at https://<name>.ddev.site whose own mail catcher (Mailpit,
# in every DDEV project) answers at https://<name>.ddev.site:8026. With --install the mail demo of the step pack, whose
# pages send the mail of the usual recipes (a sign-up, a password reset, a login code, a report with files); with
# --add-users the accounts it mails a reset link to (administrator, editor).

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="mailpit";
distribution_title="Mail catcher";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a mail demo project with its mail catcher in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/mailpit/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/mailpit/args/arg-mailpit.sh || exit 1 ;

shift $#;

mailpit_build ;
