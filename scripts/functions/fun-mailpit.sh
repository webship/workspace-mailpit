#!/usr/bin/env bash

# The mail catcher of the Webship Workspace's projects (Mailpit, which every DDEV project runs in its web container):
# build a mail demo project whose pages send the mail of the usual recipes (sign-up, password reset, login code, a
# report with files), read and empty the inbox of any project of a sites folder, and wire the email step pack into the
# testing setup of every project, so a suite of any platform can read the mail its site sends.
#
# Placed by `plugins.sh --install mailpit` in core/scripts/plugins/mailpit/functions/, where bootstrap sources it
# after the core's own functions. Everything runs in containers (DDEV by default: `ddev exec curl …` reaches the
# project's mail catcher at 127.0.0.1:8025 in its web container), never on the host. Only the open-source mail catcher
# DDEV ships: no outside mail server, no account anywhere, never a real mailbox.
#
# A mail demo project is a generic DDEV project that the plugin claims with a file of its own (.ddev/config.mailpit.yaml,
# written by the builder: the demo's daemon, its port and its settings), and four names are the ones the core's tools
# look for:
#   set_mailpit_users          the demo's accounts (the addresses it mails a reset link to)  (cmd-tools-add-users.sh <project> mailpit)
#   add_mailpit_users          write them to the demo's accounts file          (the same tool, and --add-users of the builder)
#   cancel_mailpit_users       empty the accounts file again                   (cmd-tools-cancel-users.sh <project> mailpit)
#   testing_configure_mailpit  the step pack in the testing stack              (cmd-tools-testing.sh <project>)

# The step pack, and the release line it is required at. The mail demo the builder serves ships in that package
# (site/server.js and site/files/): the builder takes it from the release line below, or from the package tarball or
# folder MAILPIT_STEPS_SOURCE names.
readonly MAILPIT_STEPS_PACKAGE='@webship-js/mailpit-steps';
readonly MAILPIT_STEPS_VERSION='^2.0.0';

# Where a project's mail catcher answers in its web container (its API and inbox), and where the demo lives there.
readonly MAILPIT_LOCAL='http://127.0.0.1:8025';
readonly MAILPIT_ROOT='/var/www/html';

# The demo's accounts: the addresses its "Forgot password" page mails a reset link to. A suite reads them as handles of
# the users registry (an address in a step can be a handle). Accounts are configuration: a suite never makes one.
function set_mailpit_users() {
  users=(administrator editor);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
  done
  user_administrator_full='Administrator Test';
  user_editor_full='Editor Test';
}

# Is this folder a mail demo project of this plugin? The builder leaves .ddev/config.mailpit.yaml in it.
function mailpit_is_project() {
  [ -f "$1/.ddev/config.mailpit.yaml" ] ;
}

# The folder of the project a tool was asked about (any DDEV project of the sites folder), or say why not.
function mailpit_project_path() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." >&2 ;
    return 1 ;
  fi
  if [ ! -f "${project_path}/.ddev/config.yaml" ] ; then
    echo "${doc_name}/${PROJECT_NAME} is not a DDEV project: its mail catcher is the one of its own runtime." >&2 ;
    return 1 ;
  fi
  printf '%s' "${project_path}" ;
}

# Go to a mail demo project, or say why not.
function mailpit_enter_demo() {
  local project_path ;
  project_path="$(mailpit_project_path)" || return 1 ;
  if ! mailpit_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a mail demo project of this plugin (it has no .ddev/config.mailpit.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The project's name as DDEV knows it (its address is https://<name>.ddev.site).
function mailpit_site_name() {
  local name ;
  name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "$1/.ddev/config.yaml" | head -n 1)" ;
  printf '%s' "${name:-${PROJECT_NAME}}" ;
}

# The plugin's claim on the project, and what DDEV runs for it: the demo as a daemon of the web container on port 8080,
# the router's ports 80 and 443 sent to it, the demo's settings. Also the memory cap of the web container.
function mailpit_write_ddev_config() {
  local project_path="$1" host="$2" ;
  cat > "${project_path}/.ddev/config.mailpit.yaml" <<YAMLEOF
# The claim of the workspace's mail catcher plugin on this project (a mail demo whose pages send mail to the
# project's own mail catcher, https://${host}:8026). Written by the builder of the workspace; build again rather than
# editing by hand.
web_extra_exposed_ports:
  - name: mail-demo
    container_port: 8080
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: mail-demo
    command: "node ${MAILPIT_ROOT}/site/server.js"
    directory: ${MAILPIT_ROOT}
web_environment:
  - PORT=8080
  - APP_URL=https://${host}
  - SMTP_HOST=127.0.0.1
  - SMTP_PORT=1025
  - ACCOUNTS_FILE=${MAILPIT_ROOT}/site/accounts.json
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.mailpit-memory.yaml" <<YAMLEOF
# The memory cap of the web container of this mail demo (written by the builder of the workspace).
services:
  web:
    mem_limit: 512m
YAMLEOF
}

# The demo of the step pack (site/server.js, site/files/) into the project's site/ folder: from the tarball or folder
# MAILPIT_STEPS_SOURCE names, else from npm at the release line of this plugin (npm runs in the web container).
function mailpit_fetch_demo() {
  local project_path="$1" ;
  mkdir -p "${project_path}/site" ;
  if [ -n "${MAILPIT_STEPS_SOURCE:-}" ] && [ -d "${MAILPIT_STEPS_SOURCE}/site" ] ; then
    cp -r "${MAILPIT_STEPS_SOURCE}/site/server.js" "${MAILPIT_STEPS_SOURCE}/site/files" "${project_path}/site/" || return 1 ;
  elif [ -n "${MAILPIT_STEPS_SOURCE:-}" ] && [ -f "${MAILPIT_STEPS_SOURCE}" ] ; then
    tar -xzf "${MAILPIT_STEPS_SOURCE}" -C "${project_path}/site" --strip-components=2 package/site/server.js package/site/files || return 1 ;
  else
    ddev exec "cd /tmp && rm -rf webship-js-mailpit-steps-*.tgz && npm pack --silent '${MAILPIT_STEPS_PACKAGE}@${MAILPIT_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-mailpit-steps-*.tgz -C ${MAILPIT_ROOT}/site --strip-components=2 package/site/server.js package/site/files && rm -f webship-js-mailpit-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -s "${project_path}/site/server.js" ] || { echo "The mail demo of ${MAILPIT_STEPS_PACKAGE} was not found." ; return 1 ; } ;
}

# The demo's accounts file: the accounts of set_mailpit_users, or none.
function mailpit_write_accounts() {
  local project_path="$1" which="${2:-all}" ;
  local user user_mail user_full first=1 ;
  mkdir -p "${project_path}/site" ;
  {
    echo '{' ;
    if [ "${which}" = 'all' ] ; then
      for user in "${users[@]}" ; do
        user_mail="user_${user}_mail"; user_full="user_${user}_full";
        [ ${first} -eq 1 ] || echo ',' ;
        printf '  "%s": { "email": "%s", "name": "%s" }' "${user}" "${!user_mail}" "${!user_full:-${user}}" ;
        first=0 ;
      done
      echo ;
    fi
    echo '}' ;
  } > "${project_path}/site/accounts.json" ;
}

# A request to the project's mail catcher, from its web container (no port of the host, no certificate): the answer's
# body on the output. Run in the project folder.
function mailpit_api() {
  local method="$1" route="$2" ;
  ddev exec "curl -fsS -X ${method} '${MAILPIT_LOCAL}${route}'" < /dev/null ;
}

# Build a mail demo project from nothing: a generic DDEV project with no database; with --install the demo of the step
# pack served as a daemon, its mail going to the project's own mail catcher; with --add-users the accounts it mails a
# reset link to.
function mailpit_build() {
  trim_project_name ;
  local host="${PROJECT_NAME}.ddev.site" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the accounts belong to the mail demo." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/site" ;
  cd "${project_path}" || exit 1 ;

  # A generic project: the web container runs no web server of its own; the router sends the project's address to the
  # demo, and ports 8025 and 8026 to the project's mail catcher.
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  mailpit_write_ddev_config "${project_path}" "${host}" || exit 1 ;
  set_mailpit_users ;
  mailpit_write_accounts "${project_path}" none ;
  ddev_up start -y < /dev/null || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "The mail demo of ${MAILPIT_STEPS_PACKAGE}." ;
    mailpit_fetch_demo "${project_path}" || { echo "The mail demo could not be fetched from ${MAILPIT_STEPS_PACKAGE}." ; exit 1 ; } ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      mailpit_write_accounts "${project_path}" all ;
    fi
    # The daemon started before the demo was there: start it again, then wait for the demo to answer.
    ddev exec "supervisorctl restart webextradaemons:mail-demo > /dev/null 2>&1 || true" < /dev/null ;
    local i ;
    for i in $(seq 1 30) ; do
      ddev exec "curl -fsS http://127.0.0.1:8080/health > /dev/null 2>&1" < /dev/null && break ;
      [ "${i}" = 30 ] && { echo "The mail demo did not answer: ddev logs -s web shows why." ; exit 1 ; } ;
      sleep 2 ;
    done
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built: $(mailpit_versions), the inbox at https://${host}:8026." ;
  if [ "${INSTALL}" == 'yes' ] ; then
    echo "The mail demo: https://${host} (sign-up, forgot password, login code, a report with files)." ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      echo "Its accounts: administrator, editor (each @example.com): the addresses it mails a reset link to." ;
    else
      echo "No accounts: add them with cmd-tools-mailpit.sh ${PROJECT_NAME} --add-users." ;
    fi
  else
    echo "The project and its mail catcher only (built without --install): no demo." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ":8026" ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The mail catcher's release (run in the project folder).
function mailpit_versions() {
  local version ;
  version="$(mailpit_api GET /api/v1/info 2>/dev/null | python3 -c "import json,sys; print(json.load(sys.stdin)['Version'])" 2>/dev/null)" ;
  echo "the mail catcher ${version:-(not answering)}" ;
}

# Write the accounts to the demo's accounts file (the demo reads it on every request: nothing to restart).
function add_mailpit_users() {
  mailpit_enter_demo || return 1 ;
  local user user_name user_mail ;
  for user in "${users[@]}" ; do
    user_name="user_${user}_name"; user_mail="user_${user}_mail";
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${!user_name}";
    echo "      User mail: ${!user_mail}";
    echo " ================================================================= ";
  done
  mailpit_write_accounts "$(pwd)" all ;
  echo "The mail demo of ${PROJECT_NAME} knows ${users[*]}." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# Empty the demo's accounts file: its "Forgot password" page then mails nobody.
function cancel_mailpit_users() {
  mailpit_enter_demo || return 1 ;
  mailpit_write_accounts "$(pwd)" none ;
  echo "The mail demo of ${PROJECT_NAME} knows no account now." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# What cmd-tools-mailpit.sh does for any DDEV project of the sites folder: the first of --list, --latest, --clear,
# --info, --add-users, --cancel-users that was asked for; with none of them, where its inbox is and what it holds.
function mailpit_tool() {
  trim_project_name ;
  local project_path ;
  project_path="$(mailpit_project_path)" || exit 1 ;
  cd "${project_path}" || exit 1 ;
  local host ; host="$(mailpit_site_name "${project_path}").ddev.site" ;

  if [ "${ADD_USERS}" == 'yes' ] || [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_mailpit_users ;
    if [ "${ADD_USERS}" == 'yes' ] ; then add_mailpit_users ; else cancel_mailpit_users ; fi
    exit $? ;
  fi

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi

  if [ "${LIST}" == 'yes' ] ; then
    mailpit_api GET "/api/v1/messages?limit=${LIMIT:-20}" | python3 -c '
import json, sys
d = json.load(sys.stdin)
print("%d emails, %d unread." % (d.get("total", 0), d.get("unread", 0)))
for m in d.get("messages", []):
    to = ", ".join(a["Address"] for a in (m.get("To") or []))
    print("%s  %-24s  %s%s" % (m["Created"][:19].replace("T", " "), to[:24], m.get("Subject", ""), "  [%d files]" % m["Attachments"] if m.get("Attachments") else ""))
' ;
  elif [ "${LATEST}" == 'yes' ] ; then
    mailpit_api GET /api/v1/message/latest | python3 -c '
import json, sys
m = json.load(sys.stdin)
addr = lambda l: ", ".join(a["Address"] for a in (l or []))
print("From:    %s <%s>" % (m["From"].get("Name", ""), m["From"]["Address"]))
print("To:      %s" % addr(m.get("To")))
if m.get("Cc"): print("Cc:      %s" % addr(m.get("Cc")))
print("Subject: %s" % m.get("Subject", ""))
print("Date:    %s" % m.get("Date", ""))
if m.get("Attachments"): print("Files:   %s" % ", ".join(a["FileName"] for a in m["Attachments"]))
print()
print(m.get("Text") or "(no text part; the HTML part has %d characters)" % len(m.get("HTML") or ""))
' 2>/dev/null || echo "The inbox of ${PROJECT_NAME} is empty." ;
  elif [ "${CLEAR}" == 'yes' ] ; then
    mailpit_api DELETE /api/v1/messages > /dev/null && echo "The inbox of ${PROJECT_NAME} is empty now." ;
  elif [ "${INFO}" == 'yes' ] ; then
    mailpit_versions ;
  else
    echo "${doc_name}/${PROJECT_NAME}: $(mailpit_versions)" ;
    echo "  the inbox:  https://${host}:8026 (and http://${host}:8025)" ;
    mailpit_api GET /api/v1/messages?limit=1 2>/dev/null | python3 -c 'import json,sys; d=json.load(sys.stdin); print("  it holds:   %d emails, %d unread" % (d.get("total", 0), d.get("unread", 0)))' 2>/dev/null ;
    if mailpit_is_project "${project_path}" ; then
      echo "  the demo:   https://${host} (sign-up, forgot password, login code, a report with files)" ;
    fi
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a project. The core's testing_configure calls this in the project folder once
# webship-js is scaffolded and before the dependencies are installed, for every project: every DDEV project has a mail
# catcher, so every one gets the email steps and the address of its inbox (a project of another runtime is left alone).
# A mail demo project of this plugin also gets the tags, its accounts in the users registry and a first feature.
#
# Every part is skipped when it is already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_mailpit() {
  local project_path="$1";
  [ -f "${project_path}/.ddev/config.yaml" ] || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Mail catcher: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the email step pack (${MAILPIT_STEPS_PACKAGE} ${MAILPIT_STEPS_VERSION}).";
  local demo='no' registry="" user user_mail user_full ;
  if mailpit_is_project "${project_path}" ; then
    demo='yes' ;
    set_mailpit_users ;
    for user in "${users[@]}" ; do
      user_mail="user_${user}_mail"; user_full="user_${user}_full";
      registry="${registry}${user}|${!user_mail}|${!user_full}"$'\n' ;
    done
  fi
  local site_name ; site_name="$(mailpit_site_name "${project_path}")" ;

  python3 - "${project_path}" "${MAILPIT_STEPS_PACKAGE}" "${MAILPIT_STEPS_VERSION}" "${demo}" "${registry}" "https://${site_name}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, demo, registry, address = sys.argv[1:7]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the mail catcher to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*(mail|mailUrl):", src, re.M):
    additions += [
        pad + "// The project's mail catcher (its inbox and API), where the email steps read the mail the site sends.",
        pad + "mail: { url: process.env.MAIL_URL || '%s:8026', wait: 15 }," % address,
    ]
    print('  cucumber.js: the address of the mail catcher (%s:8026)' % address)
if demo == 'yes' and not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The accounts of the mail demo, by handle: an address in a step can be a handle (cmd-tools-mailpit.sh --add-users).",
        pad + "users: {",
    ]
    for handle, mail, name in rows:
        additions.append(pad + "  %s: { username: '%s', email: '%s', name: '%s' }," % (handle, handle, mail, name))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

if demo == 'yes':
    if not re.search(r"^[ \t]*tags:", src, re.M):
        default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
        if default:
            pad = default.group(1) + '  '
            block = [
                pad + "// The pack's assertions that must fail are no part of a normal run.",
                pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
            ]
            src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
            print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')
    # The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the demo's.
    placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
    if placeholder in src:
        src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
        print('  cucumber.js: the address of the demo (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature for a mail demo project, when it has none yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/mailpit/site.feature" ;
  if [ "${demo}" = 'yes' ] && [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/mail.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/mail.feature" \
      && echo "  tests/features/mail.feature: a first feature for the email recipes of the demo" ;
  fi
}
