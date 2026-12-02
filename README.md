# Batch Buddy AE

macOS app (macOS 14+) for batch rendering After Effects templates. A project links an `.aep` file to a list of **comp templates**. Each **record** fills the fields of one comp (text, numbers, colors, checkboxes, media) and is rendered through `aerender`.

## Project window

Three columns, no navigation stack:

- **Sidebar**: record filters (All Records, To Render), comps with record counts, and project items (Comp Templates, Template Panel, Colors, Output Folder, Project Settings, Open in After Effects).
- **Records**: list or cards view, with a status pill, a render switch and quick actions on each row. A setup checklist appears at the top while something still blocks rendering.
- **Inspector**: edits the selected record. When several records are selected, it shows status counts, bulk status changes and bulk delete.

A top bar holds search, the view mode and **Render**. The status bar shows counts, the output folder and the progress of a running render. **Run in Background** hides the render sheet and keeps the progress in the status bar.

## Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ⇧⌘N | Add record |
| ⌘D | Duplicate selection |
| ⌘⌫ | Delete selection |
| ⌘R | Render all records marked To Render |
| ⇧⌘R | Render selected record |
| ⌘F | Search |
| ⌥⌘↑ / ⌥⌘↓ | Previous / next record |
| ⌥⌘A | Select all visible records |
| ⌥⌘S / ⌥⌘I | Toggle sidebar / inspector |
| ⌘-click, ⇧-click | Add to selection, select range |

## Other windows

- **Comp Templates**: fields, render settings, custom aerender, and template groups.
- **Template Panel**: a grid view of records for one comp.
- **Colors**: the project palette, with copy as HEX or as an After Effects expression.
- **Settings**: General, Rendering (aerender, output modules) and Caches.

## UI

AppKit windows host SwiftUI content built on UMUIControls. The UI is dark-first with a single lavender accent. Shared tokens and components are in `Batch Buddy AE/UI/BBAETheme.swift`. The design notes are in `_Docs/UI_REDESIGN_PLAN.md`.

## Build

Open `Batch Buddy AE.xcworkspace` and build the `Batch Buddy AE` scheme.
