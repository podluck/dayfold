---
name: "Dayfold"
description: "A Swiss timetable for planning a day and reviewing a week on Mac."
colors:
  sage: "#DCE9DF"
  pine: "#355846"
  signal: "#526F61"
  paper: "#FEFEFB"
  oat: "#F7F8F3"
  wash: "#EFF1EB"
  rule: "#E5E8E1"
  ink: "#454D49"
  muted: "#666E67"
  guide-ink: "#414d47"
  guide-muted: "#616d65"
  guide-line: "#dce3db"
  guide-paper: "#f9faf6"
  blue-solid: "#7490B1"
  blue-fill: "#E9EFF6"
  blue-text: "#415B76"
  leaf-solid: "#769671"
  leaf-fill: "#E8F0E3"
  leaf-text: "#446143"
  lilac-solid: "#9986B2"
  lilac-fill: "#F1ECF7"
  lilac-text: "#65547A"
  apricot-solid: "#C98C68"
  apricot-fill: "#FAEDE3"
  apricot-text: "#825437"
  rose-solid: "#C65B78"
  rose-fill: "#F9DFE7"
  rose-text: "#853851"
  teal-solid: "#218581"
  teal-fill: "#D6EFEB"
  teal-text: "#155955"
  ochre-solid: "#B68C28"
  ochre-fill: "#FAEFC3"
  ochre-text: "#6B4E0F"
  slate-solid: "#687387"
  slate-fill: "#E4E8F0"
  slate-text: "#3B495E"
  sunrise-cream: "#FFF0C3"
  sunrise-peach: "#FFDEB5"
  sunrise-coral: "#FFBE96"
  sunrise-orange: "#F57D40"
typography:
  display:
    fontFamily: "Helvetica Neue"
    fontSize: "38pt"
    fontWeight: 400
    letterSpacing: "-1pt"
  headline:
    fontFamily: "Helvetica Neue"
    fontSize: "30pt"
    fontWeight: 400
    letterSpacing: "-0.7pt"
  month:
    fontFamily: "Helvetica Neue"
    fontSize: "26pt"
    fontWeight: 400
    letterSpacing: "-0.75pt"
  title:
    fontFamily: "Helvetica Neue"
    fontSize: "23pt"
    fontWeight: 400
  wordmark:
    fontFamily: "Helvetica Neue"
    fontSize: "20pt"
    fontWeight: 500
    letterSpacing: "-0.45pt"
  summary:
    fontFamily: "-apple-system, system-ui, sans-serif"
    fontSize: "16pt"
    fontWeight: 400
  body:
    fontFamily: "-apple-system, system-ui, sans-serif"
    fontSize: "14pt"
    fontWeight: 400
  action:
    fontFamily: "-apple-system, system-ui, sans-serif"
    fontSize: "13pt"
    fontWeight: 400
  label:
    fontFamily: "-apple-system, system-ui, sans-serif"
    fontSize: "13pt"
    fontWeight: 500
  detail:
    fontFamily: "-apple-system, system-ui, sans-serif"
    fontSize: "12pt"
    fontWeight: 400
  time:
    fontFamily: "-apple-system, system-ui, sans-serif"
    fontSize: "11pt"
    fontWeight: 400
  guide-display:
    fontFamily: "Helvetica Neue, Helvetica, Arial, sans-serif"
    fontSize: "clamp(42px, 4.5vw, 66px)"
    fontWeight: 400
    letterSpacing: "-0.04em"
    lineHeight: 1.12
  guide-heading:
    fontFamily: "Helvetica Neue, Helvetica, Arial, sans-serif"
    fontSize: "32px"
    fontWeight: 400
    letterSpacing: "-0.035em"
    lineHeight: 1.12
  guide-step:
    fontFamily: "Helvetica Neue, Helvetica, Arial, sans-serif"
    fontSize: "23px"
    fontWeight: 400
    letterSpacing: "-0.02em"
    lineHeight: 1.12
  guide-body:
    fontFamily: "Helvetica Neue, Helvetica, Arial, sans-serif"
    fontSize: "17px"
    fontWeight: 400
    lineHeight: 1.55
  guide-caption:
    fontFamily: "Helvetica Neue, Helvetica, Arial, sans-serif"
    fontSize: "14px"
    fontWeight: 400
    lineHeight: 1.55
rounded:
  compact: "4pt"
  preview: "5pt"
  control: "7pt"
  guide-switch: "7px"
  guide-download: "9px"
  guide-screen: "12px"
  guide-small-screen: "6px"
spacing:
  block-inset: "3pt"
  detail: "5pt"
  field-label: "6pt"
  flat: "7pt"
  action: "12pt"
  field-stack: "16pt"
  sidebar: "20pt"
  toolbar: "24pt"
  sheet: "26pt"
  report: "38pt"
  guide-links: "30px"
  guide-step: "32px"
  guide-paragraph: "15px"
components:
  button-primary:
    backgroundColor: "{colors.sage}"
    textColor: "{colors.pine}"
    typography: "{typography.action}"
    rounded: "{rounded.control}"
    padding: "0 12pt"
    height: "30pt"
  button-secondary:
    backgroundColor: "{colors.paper}"
    textColor: "{colors.ink}"
    typography: "{typography.action}"
    rounded: "{rounded.control}"
    padding: "0 12pt"
    height: "30pt"
  button-flat:
    textColor: "{colors.ink}"
    typography: "{typography.action}"
    rounded: "{rounded.control}"
    padding: "0 7pt"
    height: "30pt"
  nav-tab:
    textColor: "{colors.muted}"
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "0 12pt"
    height: "33pt"
  nav-tab-selected:
    textColor: "{colors.ink}"
    backgroundColor: "{colors.wash}"
  nav-tab-hover:
    textColor: "{colors.ink}"
    backgroundColor: "{colors.oat}"
  month-selection:
    textColor: "{colors.pine}"
    backgroundColor: "{colors.sage}"
    size: "26pt"
  time-block:
    typography: "{typography.label}"
    rounded: "{rounded.control}"
    padding: "6pt 7pt"
  time-block-compact:
    rounded: "{rounded.compact}"
    padding: "1pt 5pt"
  guide-download:
    textColor: "{colors.pine}"
    backgroundColor: "{colors.sage}"
    rounded: "{rounded.guide-download}"
    padding: "13px 26px"
    typography: "{typography.guide-body}"
  guide-switch:
    textColor: "{colors.pine}"
    rounded: "{rounded.guide-switch}"
    padding: "8px 13px"
    typography: "{typography.guide-caption}"
  guide-switch-selected:
    backgroundColor: "{colors.sage}"
  sunrise:
    size: "25pt"
---

# Design System: Dayfold

## Overview

**Creative North Star: "The Swiss Timetable"**

Dayfold uses the precision of a printed timetable and the warmth of a café in morning light. A small sunrise sits beside the name. Fine rules align the hours, while the length of each softly coloured block shows how much time a task takes.

The Mac app fits a week and a task list in one window. The guide gives the same type and colours more room, with a large preview and numbered instructions. Both keep headings light and leave the strongest colour to the work itself.

**Key Characteristics**

- Warm paper, grey ink and muted sage controls.
- Regular Helvetica Neue headings and aligned figures.
- Consistent category colours from task list to weekly review.
- A borderless sunrise circle and simple line icons.

## Colors

### Primary

Pale sage carries pine labels on the primary action and selected date. Muted evergreen marks the current time, tints native controls and draws attention to validation messages. A wash of evergreen at 3.5% distinguishes the selected day column.

### Secondary

Blue, leaf, lilac, apricot, rose, teal, ochre and slate each have three roles. Use the solid shade for dots and weekly bars, the fill for calendar blocks, and the text shade for readable labels. A category travels with its colour across views.

**The Category Rule.** Use each category’s colour consistently in the task list, on the calendar and in Weekly review.

### Tertiary

The sunrise runs from cream through peach and coral to orange. The four stops sit at 0%, 39%, 72% and 100% on a line from the upper right (64%, 2%) to the lower left (36%, 98%).

### Neutral

Warm paper fills the window. Oat separates the sidebar, and wash picks out the active tab and half hours. Grid lines divide hours and rows. Charcoal ink carries titles and text, with grey olive for supporting details. The guide uses its own paper, ink, muted text and line colours with the shared sage and pine.

## Typography

Helvetica Neue sets the headings and wordmark. The app uses the Mac system face for controls, summaries and small labels. The guide uses Helvetica Neue throughout, with Helvetica, Arial and sans-serif fallbacks.

- **Display and headings.** Give the weekly total the largest type (38 pt). Report titles follow at 30 pt, the month at 26 pt and sheet titles at 23 pt. The year sits alongside the month in a lighter weight (25 pt, 300).
- **Rows and controls.** Use regular weight for the weekly summary (16 pt), task names in the list (14 pt) and actions (13 pt). Medium weight singles out field names, tabs and calendar task titles (13 pt). Time ranges use 11 pt.
- **Guide.** Let the title scale from 42 to 66 px on desktop. Set sections and steps at 32 and 23 px with tight leading (1.12). Give body copy more room (17 px, 1.55).

**The Figures Rule.** Use tabular digits for clock times and report columns. Align each column of durations to the right.

## Layout

**Mac.** The window opens at 1280 × 840 pt and keeps a minimum of 1020 × 680 pt. The 58 pt header aligns its wordmark area with the 268 pt sidebar. The list and calendar scroll independently. Keep the 66 pt hour gutter and 72 pt hour height in both day and week views. Divide the remaining width evenly across the visible days. Each quarter hour occupies 18 pt.

**Reports and sheets.** Centre the reports in a column up to 970 pt wide with 38 pt outer padding. Use ruled rows at least 62 pt high in the weekly table. Sheets have 26 pt padding, 16 pt between field groups and 6 pt between each label and its control.

**Guide.** Centre the page at 88% width up to 1120 px. Give section headings 31% of the row and allow a 5% gap before the text, which stops at 620 px. At 800 px and below, stack the introduction, caption and section columns and use a 44 px title. At 480 px and below, use 90% page width, a 40 px title, 16 px body text and a full-width download action. Preview links can wrap.

## Elevation & Depth

The timetable, tasks and reports sit flat. A single fine rule separates adjacent rows. Hover changes a tint or adds an outline. The guide lifts the clickable screenshot with a soft green shadow (0 9px 36px #425a491a).

## Shapes

Use circular date selections (26 pt in the month and 30 pt above the timeline), category dots and a borderless sunrise (25 pt beside the app name). Controls and regular calendar blocks have gently rounded corners (7 pt). Compact blocks use 4 pt corners. The comparison bars end squarely so their lengths stay easy to compare.

## Components

### Actions

Use a sage fill for the primary action, a paper fill and fine outline for secondary actions, and a clear background for flat actions. Native buttons are at least 30 pt tall. The toolbar’s New task control is 33 pt tall. Hover darkens sage slightly or adds wash to a neutral action. Pressing darkens the control further. Disabled actions use 45% opacity.

The guide’s download action uses a line icon and a pine label. Its background changes over 170 ms with ease-out, or immediately with reduced motion. Keyboard focus on the guide uses a 2 px pine outline with a 5 px offset.

### Navigation and fields

Pair each Mac tab name with a line icon. Hover uses oat, while the current tab keeps its wash. Use native pickers and text fields with labelled controls and platform focus behaviour. Only the task title is required. On the guide, mark the current preview with sage and keep a full-size image link available.

### Task rows and calendar blocks

A six-dot grip leads each unscheduled row. Place the category dot and name under the task title and align the duration at the far edge. Dragging shows a dashed outline and a start time at the proposed position. An invalid position reads “Unavailable”.

Inset blocks by 3 pt on each side and 1 pt at each end. Use compact styling below 42 pt of block height. Show the time range from 33 pt, allow a second title line from 68 pt and add a category label from 85 pt. Hover outlines the block in its solid shade.

Place simultaneous blocks side by side, with the same widths during a drag and after the drop. When a block is narrower than 84 pt, use compact styling and show the start time if it fits. Let longer titles wrap into the space available. Keep the full title, category and time range available on hover.

### Weekly review

Show one 12 pt bar per category, scaled to the largest scheduled duration. Align the duration and block count in columns on the right. When tasks overlap, explain beside the total that shared minutes count once for the week and in full for each task. When the week has no scheduled blocks, offer a direct route back to the planner.

## Do's and Don'ts

### Do

- **Do** keep the same hour height when switching from a week to a single day.
- **Do** pair coloured data with readable names and values.
- **Do** use fictional examples in public previews.

### Don't

- **Don't** give the sunrise an outline or a surrounding tile.
- **Don't** use bright red for the time marker or heavy black text for controls.
- **Don't** add drop shadows to timetable blocks or report rows.
