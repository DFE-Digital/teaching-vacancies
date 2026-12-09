---
name: accessibility-review
description: Accessibility rules and checks the Teaching Vacancies squad follows. Use when adding or changing views, components, forms, styles or front-end JavaScript, and before showing a user-facing change to the team.
---

# Accessibility review

Maintained by the UCD team and developers. The UCD team decides the rules; developers maintain
the `a11y` specs and axe checks, and approve and merge the pull requests.

This skill grows through AI compounding. See
`documentation/development/ai-mob-sessions.md` for how rules get here.

## How to add or change a rule

- Add a rule when it is knowledge the agent should apply next time.
- Write it as an instruction the agent can follow, with a short reason.
- Keep it public-safe: no names, participant quotes or unpublished research findings.
- Change it through a pull request you open yourself, by asking a developer to do it outside
  git, or by deciding it during a session. Pull requests are titled `AI compound:`.
- Remove rules that turn out to be wrong or that nobody uses.

## Baseline

Drafted by the AI agent from the codebase. Not yet reviewed by UCD.

- The service must meet WCAG 2.2 AA. GOV.UK Design System components already handle most of
  this, so prefer them to custom markup.
- Accessibility specs are tagged `a11y: true` and run with axe in Chrome:
  `bundle exec rspec --tag a11y`. Add or extend one for new user-facing pages.
- An agent's own check is not an accessibility review. Say what you checked and what still needs
  a person, such as screen reader and keyboard testing.

## Agreed rules

- When a change removes text that tells users where they are, such as "Section 2 of 4" in a
  caption or page title, say what replaces it for screen reader users, or flag that nothing
  does. A visual-only replacement, such as a bar hidden from assistive technology, silently
  leaves them with no cue.
