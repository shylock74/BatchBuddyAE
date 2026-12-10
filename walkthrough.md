# Batch Buddy AE — Walkthrough

## Executive Summary

**Batch Buddy AE turns one After Effects template into hundreds of finished videos, without opening After Effects for each one.**

You build your design once in After Effects: lower thirds, product cards, social posts, localized titles, sports graphics. Batch Buddy AE then becomes the control room for it. Each version you need becomes a **record**, a row of data with text, numbers, colors, checkboxes, images, video and audio. When you press **Render**, the app sends every record through Adobe's own `aerender` engine, one after the other, and saves each result to a folder you choose.

**Who it is for**

- **Motion designers and post-production studios** delivering many versions of the same graphic.
- **Broadcast and sports teams** producing name supers, scoreboards and promos on deadline.
- **Agencies and brand teams** running multi-language or multi-market campaigns.
- **Freelancers** who want to sell templated work without hand-rendering every variation.

**Why it matters**

- **Data in, videos out.** The template stays in After Effects; the content lives in Batch Buddy AE.
- **No scripting required.** The app generates the After Effects expressions for you, ready to paste.
- **Native and fast.** It is a macOS app built for macOS 14 and later. It drives the real After Effects render engine, so output matches what you designed exactly.
- **Built for volume.** Filters, bulk status changes, keyboard shortcuts and background rendering keep large batches under control.

---

## Deep-Dive Feature Breakdown

### 1. Projects

A Batch Buddy AE **project** is a document that ties everything together:

- **The After Effects project (`.aep`)** that holds your design.
- **Comp templates:** which comps to render, and which layers to drive in each.
- **Records:** the data for every version.
- **Project colors:** a named brand palette.
- **The render folder:** where the finished files go.

**Problem solved:** templated work usually lives in scattered spreadsheets, notes and duplicated `.aep` files. A project keeps the design link, the data and the output rules in one saved file.

**Practical use:** one project per campaign or show. Open it, update the data, render.

---

### 2. The Project Window

The main window uses a clean **three-column layout**:

#### Sidebar
- **Record filters:** *All Records* and *To Render*, so you see only what is still pending.
- **Comps:** every comp template, with a live **record count**. Click one to see only its records.
- **Project items:** one-click access to *Comp Templates*, *Template Panel*, *Colors*, *Output Folder*, *Project Settings* and *Open in After Effects*.

#### Records list
- Two view modes, **List** and **Cards**, switched from the top bar.
- Each row shows a **status pill**, a **render switch** and **quick actions**.
- **Search** filters records instantly (⌘F).
- **Multi-selection** with ⌘-click and ⇧-click.
- **Empty states** explain what to do next, whether there are no records yet or nothing matches the current filters.

#### Inspector
- Edits the selected record's fields in place: no extra windows, no modal steps.
- Shows the record's **comp** and **render status**.
- **When several records are selected,** the inspector switches to bulk mode. It shows status counts, bulk **Set Status** buttons (*To Render*, *Rendered*, *Skip*) and **Delete N Records**.

#### Top bar and status bar
- The top bar holds **search**, the **view mode** and the **Render** button.
- The status bar shows **record counts**, the **output folder**, and the **progress of a running render**, even while the render sheet is hidden.

**Problem solved:** you see the whole batch, act on many records at once, and edit any one of them without losing your place.

---

### 3. "Before You Render" Setup Checklist

While something still blocks rendering, a checklist appears at the top of the records list. Each problem has its own **fix button**:

- **No After Effects project linked:** choose the `.aep`.
- **`aerender` not found:** locate the render engine.
- **No comp templates defined:** add one.

The checklist disappears once everything is in place.

**Problem solved:** first-time setup goes from guesswork to a short guided list. You never press Render only to hit a missing dependency.

---

### 4. Records

A **record** is one version of a comp: one row of data that becomes one rendered file.

- **Add** (⇧⌘N), **duplicate** (⌘D) and **delete** (⌘⌫, with confirmation).
- **Render status** on every record:
  - **To Render:** queued for the next batch.
  - **Rendered:** done. Kept for reference and re-rendering, but skipped by default.
  - **Skip:** excluded from batches.
- **Render switch** on each row to include or exclude it at a glance.
- **Open a record in its own window** for focused editing.

**Practical use:** duplicate a finished record, change only the name and the photo, and you have the next version in seconds.

---

### 5. Comp Templates

The **Comp Templates** window defines *what* gets rendered and *which values* each record can change.

#### Comp list
- Add, **duplicate**, delete and **reorder** comps by dragging.
- **Import** and **Export** comp templates, so you can reuse field setups across projects and share them with teammates.

#### Comp details
- **Name:** must match the comp name in After Effects.
- **Short Name:** used in output file names. A **duplicate warning** appears if two comps share one, so files never overwrite each other.
- **Group:** turns the comp into a **comp group** (see section 7).
- **Render Folder override:** for comps with media fields, save each render next to one of its media files (*Same as* a chosen field) instead of in the project output folder.
- **AE Project:** render this comp from a **different `.aep`** than the project default (see section 8).

#### Fields
Each field maps one After Effects layer property to a value the records fill in. Field types:

| Field type | What it drives | Typical use |
|---|---|---|
| **Text** | A text layer's Source Text | Names, titles, captions |
| **Long Text** | Multi-line text | Quotes, descriptions, credits |
| **Checkbox** | A layer's opacity (on/off) | Show or hide a badge, logo or element |
| **Color Fill** | A fill color from the project palette | Team or brand colors per version |
| **Numeric Value** | Any numeric property | Scores, prices, sizes, positions |
| **Image** | A replaceable image layer | Headshots, product shots, logos |
| **Video** | A replaceable video layer | Clips, B-roll, backgrounds |
| **Audio** | A replaceable audio layer | Voice-overs, music beds |
| **Vector (AI)** | A replaceable Illustrator file | Vector logos and icons |
| **Record ID** | The record's identifier | Unique labels, file traceability |

Field options:
- **Field name and default value** for every field.
- **Numeric Value:**
  - **style:** *Field*, *Slider* or *Stepper*, so record editing fits the data;
  - **step** and **min-max** range;
  - **iterator mode**, which counts up automatically across records.
- **Image and Video:** **Fill** or **Fit** placement, and optional **colorize** with a project color.
- **Copy expression:** one click copies a ready-made After Effects expression or keyframe block. Paste it on the layer and it reads its value from Batch Buddy AE at render time. You never write expression code.
- **Drag to reorder** fields by their type icon. An accent insertion line shows where the field will land.

**Problem solved:** connecting data to After Effects layers normally takes custom scripting. Here, each connection is a field you add from a menu, plus one paste.

---

### 6. Comp Settings

Per-comp render options:

- **Render Settings** and **Output Module:** pick from your After Effects presets, or leave the project default.
- **Single Frame:** render one still frame instead of the full comp. You choose the **frame number**; ideal for thumbnails, posters and social stills.

**Problem solved:** different deliverables, such as a ProRes master, an H.264 preview or a PNG still, come from the same template without changing global settings.

---

### 7. Comp Groups

A **comp group** renders the same record **several times**, once for each active entry in the group:

- Each entry has its own **name**, **short name**, **active** switch and **render settings**.
- Entries can be added, duplicated and removed.

**Practical use:** one record produces a 16:9 broadcast version, a 9:16 vertical cut and a 1:1 square post in a single batch.

**Problem solved:** multi-format delivery without duplicating records or maintaining parallel templates.

---

### 8. Custom AE Project per Comp

Any comp can **render from a different After Effects project**:

- Drop an `.aep` onto the drop area.
- Switch back at any time with **Use Project Default**.

**Problem solved:** large shows often split graphics across several `.aep` files. One Batch Buddy AE project can still drive all of them.

---

### 9. Template Panel

A **side-by-side grid of records** for one comp:

- Edit many records at once, spreadsheet-style.
- **Add Record** directly from the panel.
- Open any record in its own window with the expand arrow.

**Problem solved:** bulk data entry is much faster when you can see and compare every version together.

---

### 10. Project Colors

A named **brand palette** for the project:

- **Add**, rename and delete colors.
- Use them by name in **Color Fill** fields and to **colorize** media.
- **Copy HEX**, **Copy Fill** or **Copy Expression** for direct use in After Effects.

**Problem solved:** brand colors stay consistent across every comp and every record. Update a color once and every version that uses it follows.

---

### 11. Rendering

Press **Render** (⌘R) to render every record marked *To Render*, or **Render Selected** (⇧⌘R) for just the selection.

The render sheet shows:
- The **current record** and its comp.
- **Current item progress** and **batch progress**.
- **Estimated time remaining**.
- **Output file size**.

**Run in Background** hides the sheet while rendering continues. Progress stays visible in the status bar, and **Show** brings the sheet back.

Safeguards:
- A second render cannot start while one is running.
- **Render errors from After Effects** are reported clearly, with the message `aerender` returned.
- Finished records are marked **Rendered** automatically, so you can re-run a batch and render only what is left.

**Problem solved:** long batches run unattended. You keep working in the app, and nothing renders twice by accident.

---

### 12. Finding `aerender`

The **Find aerender** window locates Adobe's command-line render engine for you:

- **Automatic search** across installed After Effects versions.
- Pick from the list of eligible engines, or **drop the executable** onto the window.

**Problem solved:** the most common setup hurdle, finding the right render binary, is handled with one click.

---

### 13. Project Settings

Per-project configuration:

- **AE Project:** choose, **Reveal in Finder** or **Open in After Effects**.
- **Render Folder:** where finished files are saved.
- **aerender:** use a **custom render engine** for this project only (for example, a specific After Effects version), with **Clear Custom Engine** to return to the global one.
- **Remove All Records:** start a fresh batch with the same templates.

---

### 14. Global Settings

#### General
- **Show Last Opened Project at Launch:** pick up where you left off.
- **Auto-save delay.**
- **Newline code:** how line breaks in Long Text are passed to After Effects.
- **Poster Frame At:** which point of a video (as a percentage) is used for its thumbnail.

#### Rendering
- **After Effects Engine:** the global `aerender` path.
- **Render Settings** and **Output Module** lists. Add the exact preset names you use in After Effects and reorder them; comps then choose from this list.
- **Reuse After Effects if Already Open:** avoids launching a second instance.
- **Save Current After Effects Project Before Rendering:** keeps the render in sync with your latest edits.
- **Delay Before Rendering:** gives After Effects time to settle before a batch starts.

#### Caches
- Manage **After Effects cache folders**, and optionally **clean caches before rendering** to keep disks healthy during long batches.

---

### 15. Keyboard-First Workflow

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

**Problem solved:** power users can work through hundreds of records without touching the mouse.

---

### 16. Modern, Focused Interface

- **Dark-first design** with a single lavender accent, so attention goes to your content, not the chrome.
- **Consistent layout:** a top bar inside each window, a status bar at the bottom, and sheets that always end with *Cancel* / *Done*.
- **Inline help:** info popovers explain options where you need them.
- **Live updates:** edits show up immediately across the list, the inspector and the sidebar counts, without interrupting your typing.

---

## From Template to Batch in Five Steps

1. **Design** your comp in After Effects.
2. **Create a project** in Batch Buddy AE and link the `.aep`. The setup checklist guides you through the rest.
3. **Add a comp template**, add fields, and paste the copied expressions onto your layers.
4. **Add records**: type them in, duplicate them, or fill them in the Template Panel.
5. Press **Render** and collect your finished files.

**One template. Unlimited versions. Zero manual renders.**
