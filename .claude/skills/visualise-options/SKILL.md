---
name: visualise-options
description: Draw options that users will see as mock-ups (phone or desktop screens, or a short flow of screens) and show screenshots, so the team compares pictures rather than descriptions. Use whenever a decision offers options that change what a user sees, including grill-me rounds, plan options, what-if questions such as "what would this look like if…", and design discussions outside a mob session. Not for technical choices or for changes already built.
---

# Visualise options

Maintained by developers, with the UCD team. Last reviewed: 2026-12-02.

Comparing pictures is faster and more accurate than imagining lines of text. Draw the options
without waiting to be asked.

## When

- A grill-me round, options in a plan, a what-if question about the screen, or any design choice,
  in or outside a mob session.
- Draw before you ask the question, one image per decision. Draw again when the team changes an
  option.
- For a change across several pages, draw a short flow as a strip of screens.
- Not for technical or architecture choices.
- Not once implementation has started: the local app and the review app show the real thing.

## What goes in an image

- A title naming the decision, numbered like the question in a grill round (`Q3 – Search box on
  mobile`), with the question in one line under it.
- Side-by-side columns: **Today** first (when the page exists), then each option labelled `(a)`,
  `(b)`, `(c)` as in the question.
- A green **RECOMMENDED** tag on the recommended option, and a one-line caption under each column
  heading.
- Extra states (expanded, panel open, scrolled to the end) in their own column, next to the option
  they belong to.
- Dashed red labels for what can't be seen, such as visually hidden headings and
  screen-reader-only text. Say in the caption when a column shows the page without JavaScript.

## Device

- Jobseeker pages: a phone by default, about 375px wide with a fixed screen height. Add desktop
  when the desktop layout is in question.
- Publisher and support-user pages: desktop by default.
- A change that affects both kinds of user: show both.
- On a phone, mark the bottom of the screen with a red band, so it is clear what is visible without
  scrolling.
- Show every column at the same scroll position, unless its caption says otherwise.

## Content

- Hand-written HTML and CSS that looks like GOV.UK. Don't start the app or build assets for this.
- Reuse the existing wording from `config/locales/` where the page exists, and check the current
  views so that "Today" is accurate.
- Use the same invented data in every column (made-up schools and jobs, no real people), so that
  only the differences between options stand out.

## How

1. Write the HTML in `tmp/mockups/<slug>/`, which git ignores, or in your tool's scratch folder.
2. Take a screenshot with headless Chrome, using absolute paths:

   ```bash
   "<chrome>" --headless=new --hide-scrollbars --force-device-scale-factor=2 \
     --window-size=<width>,<height> --screenshot=<absolute path>.png file://<absolute path>.html
   ```

   `<chrome>` is `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome` on macOS, and
   usually `google-chrome` or `chromium` on Linux. Only the window is captured, so make it wide
   enough for every column and tall enough for the title and the whole frame.
3. Look at each image before showing it: check for cut-off or overlapping text, wrong labels and a
   missing column.

If you can't take screenshots, say so and give the team the HTML file to open in a browser.

## Showing them

Attach the images to the question if your tool can. Otherwise open them on the shared screen
(`open <file>` on macOS) and list their paths.

## In the plan

- In the chat, name each agreed decision by its option letter and image path, and show the chosen
  images again when you present the plan.
- In the pull request description, including "Session state", describe each decision **in words
  only**, in enough detail that another operator's agent could draw it again. No images and no
  local paths.

## Limits

- Mock-ups are for discussion. Never commit them or add them to a pull request.
- Leave `tmp/mockups/` in place after the session.
- Never copy mock-up markup into the app. Build the real thing following `ucd-principles` and
  `accessibility-review`.
