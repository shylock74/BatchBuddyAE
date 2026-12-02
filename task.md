# Batch Buddy AE — UI Redesign Tasks

Guide: `_Docs/UI_REDESIGN_PLAN.md`

## M0 — Setup
- ✅ Create task.md
- ✅ Bump version 1.8.0 → 1.8.1 and star-date build number
- ✅ Update UMUIControls pin to latest main
- ✅ Deployment target macOS 14
- ✅ Lavender accent color asset + root tint
- ✅ Build green, push

## M1 — Design foundation
- ⏹️ BBAETheme (semantic colors, record status pills, metrics)
- ⏹️ Shared components: top bar, status bar, sheet footer, sidebar caption
- ⏹️ Build green, push

## M2 — Project window (three columns)
- ⏹️ Root view: top bar + UMUIThreeColumnSplitView + status bar
- ⏹️ Sidebar: filters, comps with badges, project items, Add Record
- ⏹️ Record list: restyled rows, status pills, empty state
- ⏹️ Inspector: selected record fields, empty state
- ⏹️ Field rows mapped to UMUIControls
- ⏹️ Build green, push

## M3 — Template & comp editors
- ⏹️ Template list / structure cells
- ⏹️ Comp settings + custom aerender sheets
- ⏹️ Template groups, template panel, new field chooser
- ⏹️ Build green, push

## M4 — Project settings, colors, templates
- ⏹️ Project settings / wizard sheet
- ⏹️ Project colors
- ⏹️ Project templates list
- ⏹️ Build green, push

## M5 — Global settings & rendering
- ⏹️ Settings window → UMUISettingsGlobalView
- ⏹️ Output modules list
- ⏹️ AERender searcher
- ⏹️ Rendering sheet
- ⏹️ Build green, push

## M6 — Behaviour improvements (Phase B)
- ⏹️ Keyboard shortcuts
- ⏹️ Multi-selection + bulk edit in inspector
- ⏹️ Non-modal render progress in status bar
- ⏹️ Onboarding: empty-state CTAs, info popovers
- ⏹️ Build green, push

## M7 — Docs & delivery
- ⏹️ README.md
- ⏹️ Debug build copied to /Applications/Ulti.Media Builds
- ⏹️ Launch app
- ⏹️ Final push
