# Batch Buddy AE — Piano di redesign UI/UX

Documento guida per l'implementazione. Decisioni prese il 2026-12-02. Nessun codice è stato ancora modificato.

---

## 1. Obiettivo

Rendere l'app **più bella, più veloce e più semplice da usare**, in quest'ordine di priorità:

1. **Base visiva moderna e coerente** — un unico linguaggio visivo (UMUIControls + style guide personale) al posto del mix attuale AppKit/SwiftUI.
2. **Velocità per l'utente esperto** — meno clic, meno sheet modali, tutto visibile in una finestra.
3. **Facilità per il nuovo utente** — empty state che guidano, help contestuale, terminologia chiara.

Criterio di successo: ogni schermata dell'app segue lo style guide, nessuna funzionalità persa, flusso "apro progetto → modifico record → renderizzo" senza sheet inutili.

---

## 2. Decisioni di strategia

| # | Tema | Decisione |
|---|------|-----------|
| 1 | Priorità | Base visiva → velocità → onboarding |
| 2 | Deployment target | **macOS 14** (oggi 12; un target è ancora 10.15) |
| 3 | Architettura UI | **Ibrida**: finestre/storyboard AppKit restano come contenitori; il contenuto migra a SwiftUI + UMUIControls, una schermata alla volta |
| 4 | Layout finestra progetto | **Tre colonne** sidebar / lista record / inspector, **senza navigation stack** (nessun push/back, solo selezione) |
| 5 | Identità visiva | Style guide personale (vedi §4), UMUIControls ovunque esista un equivalente |
| 6 | Scope | **Fase A = solo UI** (nessun cambio di logica). **Fase B = migliorie di comportamento** separate |
| 7 | Accent | **Viola/lavanda** (assunto: `#9D8CFF`, non il `#9999FF` Adobe esatto — evitare look da clone) |

---

## 3. Stato attuale (inventario)

- 44 file UI, ~9.000 righe. 11 file già importano SwiftUI, il resto AppKit con storyboard/xib.
- Storyboard: `Main`, `BBAETemplate`, `BBAEProjectSettings`, `BBAESettings`, `BBAETemplatePanel`, `BBAERenderingVC`, `AERenderSearcherVC`.
- Xib legacy in `UI/Record/` (`BBAEInstance*Row`, `BBAERecordCell`, `BBAERecordCompactRow`): verificare se ancora usati prima di toccarli.
- UMUIControls già linkato (remoto `github.com/shylock74/UMUIControls`). Uso attuale: `UMUIMiniButton` ×51, `UMUIMiniSwitch` ×17, `UMUIBoxView` ×16, `UMUITextField` ×14, `UMUISection` ×13.
- **Il pacchetto risolto in DerivedData è del 10/11; la copia locale `../UMUIControls` è del 26/11** → aggiornare la dipendenza prima di iniziare.
- Nessun file `.umuic` → **non** usare `UMUILayoutConfig`.
- Nessun `.tint` globale; `Color.accentColor` usato in punti sparsi.
- Controlli AppKit di `UMOmniaFramework` / `UMUIControls` AppKit legacy (`UMSearchField`, `UMPopUpButton`, `UMCheckButton`, `UMViewController`) negli IBOutlet.

### Schermate e presentazione attuale

| Schermata | File principale | Oggi | Destinazione |
|-----------|-----------------|------|--------------|
| Finestra progetto | `BBAEProjectVC` (558) | Finestra, lista unica | Shell tre colonne |
| Lista record / riga | `BBAERecordListView`, `BBAERecordRowView` (432), `BBAERecordCompactRow` | SwiftUI parziale | Colonna centrale |
| Editor record | `BBAERecordVC` (210), `BBAEFieldRowView` (536) | Finestra separata | **Inspector** (destra). Finestra separata mantenuta, stesso contenuto |
| Template / comp list | `BBAETemplateListVC` (798), `BBAETemplateStructure*Cell` | Finestra | Editor template restyled (sidebar comp + inspector campi) |
| Comp settings | `BBAECompSettingsVC`, `BBAECompCustomAERenderVC` | Sheet | Sheet con footer standard |
| Gruppi template | `BBAETemplateGroupListVC`, `BBAETemplatePanelVC/Row` | Sheet / finestra | Restyle |
| Nuovo campo | `BBAETemplateNewItemChooserVC` | Sheet | Griglia scelte compatta |
| Colori progetto | `BBAEProjectColorListVC` (289) | Sheet / finestra | Voce sidebar + lista con `UMUIHexColorField` |
| Project settings / wizard | `BBAEProjectSettingsVC` (551) | Sheet (anche al primo avvio) | Sheet a sezioni, `UMUIFileDropArea` per .aep e cartelle |
| Template di progetto | `BBAEProjectTemplateListVC` | Sheet | Griglia/lista con empty state |
| Settings globali | `BBAESettingsVC` (616) + General/Rendering/Caches | Finestra a tab | `UMUISettingsGlobalView` |
| Output module | `BBAERenderOutputListVC`, `BBAEOutputModuleCell` | Sheet | Lista dentro pane Rendering |
| Rendering | `BBAERenderingVC` (354) | Sheet modale | Fase A: sheet restyled. Fase B: avanzamento non modale |
| AERender searcher | `AERenderSearcherVC` | Finestra | Restyle |

---

## 4. Regole di design (sintesi dello style guide)

Riferimento completo: prompt "UMUIControls redesign" (API + style guide). Punti vincolanti:

- **Dark-first**, light mode funzionante (niente colori hardcoded).
- **Un solo accent** (`.tint` alla radice di ogni `NSHostingController`): solo selezione, azione primaria, fill slider, focus, segmento attivo.
- **Colori semantici** separati dall'accent: verde = renderizzato/ok, arancio = avviso, rosso = errore, grigio = in coda/idle. Lo stato record `toBeRendered` → pill **neutral/accent** (decidere in Fase 1, mai verde).
- **Niente `NavigationStack`, `NavigationView`, `.toolbar`, `Form`.** Barra azioni **dentro il contenuto** in alto: ricerca a sinistra, titolo progetto al centro, opzioni + azione primaria (Render) a destra.
- **Barra di stato in basso** in ogni finestra principale: conteggi monospaced a sinistra ("1.178 records · 42 to render"), progresso quando c'è lavoro, azione principale a destra.
- **Sidebar**: caption di sezione grigia, `UMUIListRow` con icona + titolo + badge conteggio, selezione accent, bottone "Add" accent fisso in basso.
- **Sheet**: footer con azioni secondarie/pill di stato a sinistra, Cancel (gray) + Done (accent) a destra.
- **Righe**: colonna label grigia a `labelWidth` comune per sezione, nessun troncamento, nessun ":" finale.
- **Numeri**: monospaced, formattatori di locale, path copiabili (`UMUICopyableURLText`), nomi file troncati al centro.
- **Help** lungo → `UMUIPopoverInfo`. Liste vuote / nessuna selezione → `UMUIEmptyStateView`.
- **Input**: niente scrittura a ogni tasto (i controlli UMUI già fanno debounce/commit).
- **Performance**: `LazyVStack` per liste lunghe, thumbnail async, subview piccole con input stretti, `Equatable` dove serve.
- **Memoria**: `[weak self]` in tutte le closure `action` che catturano riferimenti.
- **UI tutta in inglese**, stringhe direttamente nel codice.

Mapping controlli: tabella del prompt UMUIControls (default `.small`). `Picker` a menu resta nativo dentro `UMUILabeledRow`.

---

## 5. Architettura finestra progetto (target)

```
NSWindow (storyboard Main, resta AppKit)
└─ BBAEProjectVC (resta UMViewController: lifecycle, IBAction, observers)
   └─ NSHostingView/Controller → BBAEProjectRootView (.tint(accent))
      ├─ TopBar          search (UMUITextField clearable) · titolo progetto · display mode (UMUISegmentedBar) · Render (accent)
      ├─ UMUIThreeColumnSplitView
      │  ├─ Sidebar      LIBRARY: All records / To render (badge)
      │  │               COMPS: un UMUIListRow per comp (badge conteggio)
      │  │               PROJECT: Colors · Templates · Settings
      │  │               [+ Add Record] accent in basso
      │  ├─ Content      header riepilogo + LazyVStack record rows (thumbnail, titolo, sottotitolo "comp · campi", UMUIStatusPill)
      │  │               empty state se lista vuota / filtro senza risultati
      │  └─ Inspector    campi del record selezionato (BBAEFieldRowView restyled) · empty state se nessuna selezione
      └─ StatusBar       conteggi monospaced · (Fase B: progresso render) · Render Folder / Show
```

- **Nota sulla decisione 3**: lo style guide impone `UMUIThreeColumnSplitView` (SwiftUI, `HSplitView`) invece di `NSSplitViewController`. Assunto: si usa `UMUIThreeColumnSplitView` dentro il hosting; la finestra e il VC restano AppKit. Fallback se ci sono problemi di resize/performance: `NSSplitViewController` con tre `NSHostingController`.
- Stato condiviso: `BBAEProjectVC` è già `ObservableObject` con `@Published` (search, filtro comp, displayMode, renderAll…) → la root view lo osserva direttamente. Aggiungere solo `@Published selectedRecordId` (stato UI, non logica).
- Filtri sidebar mappano gli stati esistenti: `searchComp` (comp) e `showToBeRenderedOnly`. Nessuna nuova logica di filtro.
- IBOutlet legacy (`srcSearch`, `popTemplateList`, …) diventano nil-safe/rimossi dallo storyboard quando la UI SwiftUI li sostituisce; le IBAction restano come metodi chiamati dalla UI SwiftUI.
- Performance lista: `LazyVStack` + `storeFor(record:)` già esistente. Se oltre ~2.000 record lo scroll non è fluido → `NSTableView` in `NSViewRepresentable` (eccezione AppKit documentata).

---

## 6. Piano di implementazione

Ogni step = build verde + check dark/light + commit separato. Fase A non cambia logica.

### Fase 0 — Preparazione
1. Branch `ui-redesign`.
2. Aggiornare UMUIControls all'ultima versione (resolve package).
3. `MACOSX_DEPLOYMENT_TARGET = 14.0` su tutti i target/config; build e fix warning `#available` diventati inutili.
4. Accent: colore `AccentColor` negli asset (lavanda, varianti dark/light) + `.tint` alla radice di ogni hosting.
5. Screenshot "prima" di ogni schermata (riferimento per il confronto).

### Fase 1 — Fondamenta design
6. `UI/Design/BBAETheme.swift`: colori semantici (stato record → `UMUIStatusPillStyle`), label width standard (inspector/sheet), spacing, helper "·"-joined facts.
7. Componenti condivisi: `BBAETopBar`, `BBAEStatusBar`, `BBAESheetFooter` (Cancel/Done + slot sinistro), `BBAESidebarSection` caption.

### Fase 2 — Finestra progetto (impatto maggiore)
8. Shell: `BBAEProjectRootView` con top bar, `UMUIThreeColumnSplitView`, status bar.
9. Sidebar: filtri, comp con badge, voci progetto (aprono le sheet/finestre esistenti), Add Record.
10. Lista centrale: riga record restyled (`BBAERecordRowView` / `BBAERecordCompactRow` → normal/compact), context menu esistente (To render / Don't render / duplicate / remove) preservato, empty state.
11. Inspector: editor campi del record selezionato riusando `BBAEFieldRowView` restyled; `BBAERecordVC.showWindow` resta disponibile con lo stesso contenuto.
12. Mappare ogni tipo di campo: text → `UMUITextField`, long text → `UMUITextEditor`, number → `UMUINumberField`, slider → `UMUINumberControl`, stepper → `UMUINumberField` + mini bottoni, checkbox → `UMUISmallSwitch`, color → `UMUIColorWell`/palette colori progetto, image/video → drop area + thumbnail + `UMUICheckerboard`, record ID → `UMUIInspectorRow` copiabile.

### Fase 3 — Editor template e comp
13. `BBAETemplateListVC` + celle struttura: lista comp, campi in righe compatte, dettaglio campo in pannello a destra.
14. `BBAECompSettingsVC`, `BBAECompCustomAERenderVC`: sheet a sezioni + footer standard.
15. `BBAETemplateGroupListVC`, `BBAETemplatePanelVC/Row`, `BBAETemplateNewItemChooserVC` (griglia tipi campo con icone SF Symbols).

### Fase 4 — Progetto
16. `BBAEProjectSettingsVC` (anche wizard al primo avvio): sezioni "After Effects Project", "Output", "Rendering"; `UMUIFileDropArea` per .aep / cartelle; path con `UMUICopyableURLText`.
17. `BBAEProjectColorListVC`: lista colori con swatch + `UMUIHexColorField`, empty state.
18. `BBAEProjectTemplateListVC`: lista/griglia con empty state.

### Fase 5 — Settings globali
19. `BBAESettingsVC` → `UMUISettingsGlobalView` con pane General / Rendering / Caches (`goToTab` mappato a `selectedPane`).
20. `BBAERenderOutputListVC` + `BBAEOutputModuleCell` dentro il pane Rendering.
21. `AERenderSearcherVC`: restyle, progresso con `UMUIProgressView`.

### Fase 6 — Rendering (solo UI)
22. `BBAERenderingVC`: lista job con pill di stato (Queued / Rendering pulsante / Done / Failed), `UMUIProgressBarView` inline, banner errore rosso con testo monospaced, footer standard.

### Fase 7 — Pulizia e documentazione
23. Rimuovere xib/celle/outlet non più usati (dopo verifica riferimenti).
24. Aggiornare `_Docs/README.md`: struttura UI, subview estratte, paradigmi, punti in cui AppKit è rimasto e perché.

### Fase B — Migliorie di comportamento (dopo la Fase A, step separati)
25. **Multi-selezione + modifica di massa** nell'inspector (valori misti mostrati come "Mixed").
26. **Render non modale**: progresso nella status bar, sheet di dettaglio opzionale; l'utente continua a lavorare.
27. **Scorciatoie**: ⌘N nuovo record, ⌘D duplica, ⌫ elimina (con conferma), ⌘R render, ⌘F focus ricerca, ↑↓ navigazione lista, ⌘⌥I mostra/nascondi inspector, ⌘⌥S sidebar.
28. **Onboarding**: empty state con CTA ("Choose After Effects Project…", "Add First Record"), `UMUIPopoverInfo` sui concetti chiave (comp, field, record), checklist di setup nella sidebar finché il progetto non è configurato.

---

## 7. Definition of Done per schermata

- [ ] Build verde (`xcodebuild`), nessun warning nuovo.
- [ ] Controllata in dark e light.
- [ ] Nessun `NavigationStack`/`.toolbar`/`Form`; controlli UMUI dove esiste un equivalente.
- [ ] Stringhe in inglese; numeri monospaced e localizzati.
- [ ] Nessun cambio di logica, binding, callback (Fase A).
- [ ] Closure con `[weak self]` dove catturano riferimenti.
- [ ] Screenshot dopo vs prima.
- [ ] Commit dedicato.

---

## 8. Rischi

| Rischio | Mitigazione |
|---------|-------------|
| Salto a macOS 14 esclude utenti 12/13 | Decisione presa; comunicarlo nelle release notes |
| `UMUIThreeColumnSplitView` (HSplitView) meno flessibile di `NSSplitViewController` | Fallback documentato in §5 |
| Liste record molto lunghe lente in SwiftUI | `LazyVStack`, righe `Equatable`; fallback `NSTableView` |
| Outlet storyboard rotti dopo rimozione controlli | Outlet opzionali (già `?`), rimozione solo dopo verifica |
| Controlli AppKit `UMOmniaFramework` senza equivalente | Restano, inseriti nel layout via `NSViewRepresentable` |
| Logica intrecciata con la UI in VC grandi (`BBAETemplateListVC`, `BBAESettingsVC`, `BBAEProjectSettingsVC`) | Fermarsi e chiedere prima di separare (regola del prompt) |
| Accent viola percepito come "Adobe" | Lavanda più chiara/calda di `#9999FF`; rivedere dopo la Fase 2 |

---

## 9. Assunzioni (da confermare solo se sbagliate)

- Accent `#9D8CFF` (dark) / tono più saturo per light.
- `toBeRendered` mostrato come pill accent "To Render"; renderizzato = verde "Rendered"; non da renderizzare = grigio.
- La finestra separata dell'editor record resta (doppio clic / menu), oltre all'inspector.
- Lavoro su branch `ui-redesign`, un commit per step, nessun push senza richiesta.
- `README.md` aggiornato in `_Docs/`.
- Ordine di esecuzione = ordine delle fasi; la Fase 2 è quella da validare con te prima di proseguire.
