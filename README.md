# Dayfold

A native macOS planner for turning tasks into time blocks. Drag tasks onto your calendar and see how your week is split between categories. Dayfold works offline with no account, tracking service or calendar connection.

[Download Dayfold 1.3.0 for Mac](https://github.com/podluck/dayfold/releases/download/v1.3.0/Dayfold-macOS.zip) · [Installation and usage guide](https://podluck.github.io/dayfold/) · [Releases and checksums](https://github.com/podluck/dayfold/releases)

Requires macOS 14 or later on Apple silicon or Intel. The ZIP contains an ad hoc signed build without Apple notarization. Read the [first-open instructions](https://podluck.github.io/dayfold/#install) before installing.

![Dayfold weekly planner showing an example week with a fictional task list](docs/week.png)

## Plan your week in 1.3.0

1. Click **+** beside **Task list** or press **⌘N**. Enter a title and press Return. Notes are optional. A new task starts undated and **Uncategorized**, with a duration of one hour.
2. Choose **Start now** to use today and the current 15-minute block. At 10:52, the task starts at 10:45. For a task already dated today, click **Now** beside **Start**. To schedule another time, choose **Add date**, open **Start**, pick an hour and click one of the four times. **Clear time** keeps the date. Clearing the date removes both. Each block must end by midnight.
3. Drag a task onto the calendar, including onto an existing block. Overlapping tasks appear side by side in Day and Week views. To create a task with the same start and duration, right-click a block and choose **New task at same time**. You can adjust either time before saving.
4. Click a block to change its details or drag it to another slot. To take it off the calendar, right-click and choose **Return to task list**.
5. Open **Weekly review** to see scheduled hours and block counts from Monday through Sunday. Each category gets the full duration of its tasks. The weekly total counts shared minutes once. An hour of work with 30 minutes of study during that hour shows 1h for Work, 30m for Study and 1h overall. Tasks without a start time are excluded.

Use Dayfold 1.3.0 or later to open plans and backups containing overlapping blocks.

Under **Task list**, **Today** shows unscheduled tasks dated today. **All dates** shows all unscheduled tasks, including undated ones. Both filters stay available when the list is empty. Browsing the calendar leaves your filter unchanged.

**⌘1** through **⌘3** switch tabs. **⌘T** goes to today. **⌘,** opens the category editor.

**Upgrading from 1.0.2** removes the achievement log and the steps for finishing a task. Existing goals become notes. Previously finished blocks stay on the calendar. Finished tasks without a time stay out of the list. When a plan contains saved results, Dayfold preserves the original file beside it as **plan.before-1.2.json**. Existing achievement journals stay untouched. After saving an edit, keep using Dayfold 1.3.0 or later.

## Priorities

Open **Priorities** (⌘3) and choose **New priority**, or press **⇧⌘N** anywhere in Dayfold. To start on a specific day, right-click its date above the grid. Enter your reminder, choose **1 day**, **1 week**, **2 weeks** or set both dates, then click **Add priority**. Both dates are included.

A yellow star appears above the hours in both day and week views. Click it to read the reminders for that date. A number beside the star means more than one reminder applies. Priorities leave calendar slots free and have no effect on weekly totals.

Click a reminder in **Priorities** to edit it or delete it. Ended reminders stay in the collapsed **Past** section.

## Privacy and backup

Your full working plan lives at `~/Library/Application Support/Dayfold/plan.json`. The app checks its automatic backup at launch, after each change and at the start of a new day while open. In **File → Backups**, choose **Show in Finder** to see the separate `Backups` directory.

- `Calendar.json` covers today plus 14 days in each direction and every unscheduled task regardless of date. It includes the full text and dates of priorities that overlap that window. `Previous.json` holds the previous snapshot within the same window. No dates are removed from the live plan.
- **Restore** previews missing items from either snapshot. Each calendar file works independently, including older snapshots. Existing tasks keep their edits. Recovered blocks keep their times even when they overlap other blocks.

Use **Choose folder** for an optional automatic second copy in a private location. Stopping the second copy leaves existing files there. The working plan and backups are plain text. Keep them out of source control, shared folders and public bug reports.

The app starts with an empty schedule. All screenshots here and in the guide use fictional examples created in memory by [the preview renderer](scripts/Preview.swift).

## Build from source

Use a Mac with a recent Swift toolchain and the macOS SDK. The app has no package dependencies.

```sh
swift run Dayfold
```

Run the standalone checks for calendar boundaries, placement, overlaps, category management, scheduled time, upgrades and storage.

```sh
scripts/compile.sh "$(uname -m)" test
```

Build both architectures, draw the app icon, ad hoc sign the bundle and package the ZIP.

```sh
scripts/release.sh
```

The app, ZIP and SHA-256 checksum are written to `dist/`. The GitHub Pages guide is in `docs/`. To regenerate the example screens, run the following in a graphical Mac session.

```sh
scripts/compile.sh "$(uname -m)" preview
".build/standalone/$(uname -m)/Preview"
```

The renderer writes PNGs to `.impeccable/review/` and never opens a planner file. The guide uses `week.png`, `weekly.png` and `priorities.png` from that folder. The sunrise icon comes from [the icon script](scripts/Icon.swift).

## Publishing safely

Install the checks in each clone and reinstall after updating the checker. The installer uses only the local Git configuration and stops if other hooks would be replaced. The checks use Python 3 and its standard library.

~~~sh
scripts/install-privacy-hooks.sh
git dayfold-commit -m "Describe the change"
git push
~~~

Use Dayfold or your public GitHub login as the author with your GitHub no-reply address. The commit alias sets UTC. The pre-commit check reads the staged tree, and the pre-push check reads every commit reachable from the outgoing refs, including earlier versions of deleted files. If either check fails, review the indicated file or metadata before publishing. To check a clone manually, run the following.

~~~sh
python3 -B Tests/PrivacyChecks.py
python3 -B scripts/privacy.py history
~~~

Use only the fictional preview renderer for screenshots. It converts the output to standard sRGB and omits display profiles and other metadata. Review the visible content yourself before staging it. Build downloads with the release script, which packages only the signed app files with fixed timestamps and no owner fields. Verify a ZIP with the following command.

~~~sh
python3 -B scripts/package.py dist/Dayfold-macOS.zip
~~~

GitHub Actions repeats the history checks after pushes and on pull requests. A fresh clone needs its own hook installation. Web uploads, other clients and skipped hooks can bypass local checks. Never publish live data or local screenshots.
