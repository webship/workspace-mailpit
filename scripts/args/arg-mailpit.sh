#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Serve the mail demo of the step pack in the project: pages that send the mail of the usual recipes (a sign-up, a password reset, a login code, a report with files) to the project\'s own mail catcher. Without it the project and its mail catcher only.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, give the demo its accounts administrator and editor (each @example.com): the addresses its "Forgot password" page mails a reset link to.')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the inbox of the mail catcher in a browser when the project is ready.')
ARGEOF
