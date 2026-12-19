#!/usr/bin/env bash

# Installed by the mail catcher plugin (plugins.sh --install mailpit); __WORKSPACE__ is the workspace it was installed
# into.
#
# The mail catcher of any project of this folder (every DDEV project runs one in its web container): where its inbox is
# and what it holds, the newest emails, the newest one in full, an empty inbox, its release; for a mail demo project its
# accounts. Nothing here runs on the host: the requests go from the project's web container.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="mailpit";

ARGPARSE_DESCRIPTION="Read and empty the inbox of a project of __WORKSPACE__: where it is, the newest emails, the newest one in full, an empty inbox, the release; a mail demo's accounts"
# The args file comes with the plugin: core/scripts/plugins/mailpit/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/mailpit/args/arg-mailpit-tool.sh || exit 1 ;

shift $#;

mailpit_tool ;
