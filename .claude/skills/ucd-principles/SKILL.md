---
name: ucd-principles
description: User-centred design, content and research principles the Teaching Vacancies squad follows. Use for any change a jobseeker, publisher or support user will see, including page flows, forms, wording and emails.
---

# User-centred design principles

Maintained by the UCD team, with developers. The UCD team decides what goes in or out;
developers approve and merge the pull requests.

This skill grows through AI compounding. See
`documentation/development/ai-mob-sessions.md` for how rules get here.

## How to add or change a rule

- Add a rule when it is knowledge the agent should apply next time.
- Write it as an instruction the agent can follow, with a short reason.
- Keep it public-safe: state the principle, not the evidence behind it. No names, participant
  quotes or unpublished research findings.
- Change it through a pull request you open yourself, by asking a developer to do it outside
  git, or by deciding it during a session. Pull requests are titled `AI compound:`.
- Remove rules that turn out to be wrong or that nobody uses.

## Baseline

Drafted by the AI agent from the codebase. Not yet reviewed by UCD.

- Use GOV.UK Design System components and patterns, through the `govuk-components` gem and the
  repository's own components in `app/components/` (see
  `documentation/service/technical/components.md`), before building anything custom.
- Follow the GOV.UK style guide for wording. User-facing copy lives in `config/locales/`, never
  inline in views.
- Pages must work without JavaScript. Show JavaScript-only controls with the `.js-action` class
  (see `documentation/service/technical/front-end.md`).

## Agreed rules

- When asking the team to choose between options users will see, show them as mock-ups using the
  `visualise-options` skill. Comparing pictures is faster and more accurate than reading
  descriptions.
