# Dayfold

A native macOS planner for turning tasks into time blocks. Give each task a goal, place it on your calendar and log what you accomplished. Dayfold works offline with no account, tracking service or calendar connection.

[Download Dayfold 1.0.2 for Mac](https://github.com/podluck/dayfold/releases/download/v1.0.2/Dayfold-macOS.zip) · [Installation and usage guide](https://podluck.github.io/dayfold/) · [Releases and checksums](https://github.com/podluck/dayfold/releases)

Requires macOS 14 or later on Apple silicon or Intel. The ZIP contains an ad hoc signed build without Apple notarization. Read the [first-open instructions](https://podluck.github.io/dayfold/#install) before installing.

![Dayfold weekly planner showing an example week with a fictional task list](docs/week.png)

## Plan and reflect

1. Click **+** beside **Task list** or press **⌘N**. Name the task, define its goal and set the duration. You can leave it **Uncategorized** and undated.
2. Choose **Add date** to assign a day. Keep **Start** at **No time** to leave the task in the list. To create a block, choose a start time or drag any task onto the calendar. Clear the date to remove both date and time. Slots are 15 minutes apart. Blocks cannot overlap or span midnight.
3. Choose **Finish task**. Enter the result and correct the minutes if needed. For unscheduled tasks, **Completed on** defaults to today. Saving an achievement records those minutes once.
4. Open **Weekly review** to compare scheduled and completed time by category from Monday through Sunday. Both count toward the task date, even if you record the result later. Unscheduled work adds completed minutes only.
5. Search **Achievements** by task, goal or result and filter by category. Open an entry to edit it. Reopening or deleting a task removes its logged result.

**⌘1**, **⌘2** and **⌘3** switch tabs. **⌘T** goes to today. **⌘,** opens the category editor. **All dates** includes undated tasks. **Today** shows only pending tasks assigned to today. Selecting another day changes the filter to that date.

**Upgrading to 1.0.2** preserves dated blocks and achievements. Earlier versions automatically assigned a date to every list task. Those untimed tasks now start undated. Choose **Add date → Use previous date** to restore an old assignment. After saving changes, use 1.0.2 or later to open the updated planner format.

## Privacy and backup

Your full working plan lives at `~/Library/Application Support/Dayfold/plan.json`. The app checks its automatic backup at launch, after each change and at the start of a new day while open. In **File → Backups**, choose **Show in Finder** to see the separate `Backups` directory.

- `Calendar.json` covers today plus 14 days in each direction and every unscheduled unfinished task regardless of date. `Previous.json` holds the previous snapshot within the same window. No dates are removed from the live plan.
- `Achievements.jsonl` is a chronological journal of results. An edit or removal appends a revision and retains the original text. Each calendar snapshot references a checksum of the corresponding journal prefix.
- **Restore** previews missing records from either snapshot with its matching journal, or from the journal alone. Existing tasks keep their edits. A recovered task that would overlap a block becomes unscheduled. Older achievements return without re-creating calendar blocks outside the window.

Use **Choose folder** for an optional automatic second copy in a private location. Keep all backup files together. Stopping the second copy leaves existing files there. The working plan and backups are plain text. Keep them out of source control, shared folders and public bug reports.

The app starts with an empty schedule. All screenshots here and in the guide use fictional examples created in memory by [the preview renderer](scripts/Preview.swift).

## Build from source

Use a Mac with a recent Swift toolchain and the macOS SDK. The app has no package dependencies.

```sh
swift run Dayfold
```

Run the standalone checks for calendar boundaries, placement, conflicts, category management, completed time and storage.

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

The renderer writes PNGs to `.impeccable/review/` and never opens a planner file.
