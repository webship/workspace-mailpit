#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='Any project of this folder that runs on DDEV: every one has a mail catcher.')
parser.add_argument('--list',
                    action='store_true',
                    default=False,
                    help='List the newest emails of the inbox: when, to whom, the subject, the files.')
parser.add_argument('-n', '--limit',
                    default="20",
                    help='With --list, how many emails to list. Example: --list --limit 50')
parser.add_argument('--latest',
                    action='store_true',
                    default=False,
                    help='Show the newest email: its sender, addresses, subject, files and text.')
parser.add_argument('--clear',
                    action='store_true',
                    default=False,
                    help='Delete every email of the project\'s inbox (only that project\'s).')
parser.add_argument('--info',
                    action='store_true',
                    default=False,
                    help='Say which release of the mail catcher the project runs.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='A mail demo project: give the demo its accounts administrator and editor again.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='A mail demo project: take its accounts away (its "Forgot password" page then mails nobody).')
ARGEOF
