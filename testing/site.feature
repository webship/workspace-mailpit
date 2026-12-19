Feature: The mail demo sends its mail, and the inbox shows it
  As the owner of the mail demo project
  I want the demo's mail to reach the project's mail catcher, and its links to work
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The accounts are the demo's (cmd-tools-mailpit.sh --add-users): an address in a step can be a handle of the users
  # registry in cucumber.js. It passes on a project built with --install --add-users.

  @critical
  Scenario: A password reset email reaches the account, and its link opens the reset page
    Given I am on "/forgot-password"
    When I fill in "Email address" with "editor@example.com"
    And I press "Send me a link"
    Then I should see "If an account uses this address, we sent it a link"
    When I open the newest email to "editor" with the subject "Reset your password"
    Then the email should be from "noreply@example.org"
    And the email should have an HTML part and a text part
    And every link in the email should work
    When I follow the link "Reset my password" in the email
    Then I should see "Choose a new password"

  Scenario: A login code reaches the address, and logs in
    Given I am on "/login-code"
    When I fill in "Email address" with "visitor@example.org"
    And I press "Send me a code"
    And I open the newest email to "visitor@example.org"
    Then the email should be plain text only
    When I fill in "Code" with the 6-digit code from the email
    And I press "Log in"
    Then I should see "You are logged in as visitor@example.org."

  Scenario: A report carries its files
    Given I am on "/report"
    When I fill in "Email address" with "visitor@example.org"
    And I check "Notes (text)"
    And I check "Report (PDF)"
    And I press "Send the report"
    And I open the newest email to "visitor@example.org" with the subject "Your report"
    Then the email should have 2 attachments
    And the attachment "notes.txt" should contain "Visits: 42"

  Scenario: The inbox lists the email
    Given I am on "/sign-up"
    When I fill in "Name" with "Visitor Test"
    And I fill in "Email address" with "visitor@example.org"
    And I press "Create my account"
    And I go to the inbox
    And I search the inbox for "to:visitor@example.org"
    Then the inbox should list the email "Confirm your address"
