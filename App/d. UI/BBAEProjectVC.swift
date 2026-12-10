//
//  BBAEProjectVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 14/04/2021.
//

import Cocoa
import SwiftUI
import UMOmniaFramework
import UMUIControls

class BBAEProjectVC :	UMViewController, ObservableObject {
	
	static let storyboardId = 	"BBAEProjectVC"
	
	// MARK: - Legacy IBOutlets (retained for storyboard compatibility)
	@IBOutlet weak var srcSearch: UMSearchField?
	@IBOutlet weak var popTemplateList: UMPopUpButton?
	@IBOutlet weak var btnShowToRender: NSButton?
	@IBOutlet weak var chkRenderAll: UMCheckButton?
	@IBOutlet weak var lblItemsCount: NSTextField?
	@IBOutlet weak var lblStatus: NSTextField?
	@IBOutlet var mnuCtxRender: NSMenu!
	
	// MARK: - Vars
	var project :		BBAEProject!
	@Published var searchText :	String =	""
	@Published var searchComp =	"*"
	var searchQueue =	UMPressureTask ()
	var isNew :			Bool!
	
	private let vcObserverId = UMId.newId (useCounter: false)
	
	@Published var displayMode :	BBAERecord.DisplayMode =	.normal
	
	static var currentProject :	BBAEProject?
	
	@UMDef(key: "firstLaunch", def: true) var firstlaunch

	@Published var showToBeRenderedOnly =	false
	@Published var itemsCountText: String = ""
	@Published var statusText: String = ""
	@Published var renderAll: Bool = false
	
	/// Bumped to force `BBAERecordListView` to re-render (e.g. after add/remove).
	/// Bumped to redraw the list. Never used as a view `.id`: that would rebuild the rows and drop text focus.
	@Published var listRefreshId = UUID()
	
	// MARK: - UI State (three-column window)
	/// Selected records in the list (UI only). The last clicked one is `primarySelectionId`.
	@Published var selectedRecordIds: Set<String> = []
	@Published var primarySelectionId: String? = nil
	@Published var showSidebar = true
	@Published var showInspector = true
	/// Bumped by ⌘F; the top bar moves focus to the search field.
	@Published var focusSearchToken = 0
	
	var primarySelectedRecord: BBAERecord? {
		guard let id = primarySelectionId else { return nil }
		return project.recordList.first { $0.id == id }
	}
	
	var selectedRecords: [BBAERecord] {
		project.recordList.filter { selectedRecordIds.contains ($0.id) }
	}
	
	/// Click selection: plain click selects one, ⌘ toggles, ⇧ extends the range.
	func select (recordId id: String, in list: [BBAERecord]) {
		let flags = NSEvent.modifierFlags
		if flags.contains (.command) {
			if selectedRecordIds.contains (id) {
				selectedRecordIds.remove (id)
				if primarySelectionId == id { primarySelectionId = selectedRecordIds.first }
			} else {
				selectedRecordIds.insert (id)
				primarySelectionId = id
			}
		} else if flags.contains (.shift),
				  let anchor = primarySelectionId,
				  let a = list.firstIndex (where: { $0.id == anchor }),
				  let b = list.firstIndex (where: { $0.id == id }) {
			let range = min (a, b) ... max (a, b)
			selectedRecordIds = Set (list[range].map { $0.id })
		} else {
			selectedRecordIds = [id]
			primarySelectionId = id
		}
	}
	
	// MARK: - Record Store Cache
	/// Caches `BBAERecordObservable` per record ID so observers survive list refreshes.
	private var storeCache: [String: BBAERecordObservable] = [:]
	
	func storeFor(record: BBAERecord) -> BBAERecordObservable {
		if let existing = storeCache[record.id] {
			return existing
		}
		let store = BBAERecordObservable(record: record, project: project)
		storeCache[record.id] = store
		return store
	}
	
	private func pruneStoreCache() {
		let activeIds = Set(project.recordList.map { $0.id })
		storeCache = storeCache.filter { activeIds.contains($0.key) }
	}
	
	// MARK: - Filter
	func itemFoundList () -> [BBAERecord] {
		var itemInstanceListFilteredByTemplate = searchComp == "*"
			? project.recordList
			: project.recordList.filter { $0.compId == searchComp }
		if showToBeRenderedOnly {
			itemInstanceListFilteredByTemplate = itemInstanceListFilteredByTemplate.filter { $0.status == .toBeRendered }
		}
		if searchText == "" {
			return itemInstanceListFilteredByTemplate
		}
		let searchTextLowercased = searchText.lowercased ()
		return itemInstanceListFilteredByTemplate.filter { $0.umSearchContains (searchTextLowercased) }
	}
	
	// MARK: - Display
	func populateTemplate () {
		popTemplateList?.clear ()
		popTemplateList?.addItem (title: "All Comp Templates",
								 value: "*")
		popTemplateList?.addSeparator ()
		if let compList = project?.compList {
			for template in compList {
				popTemplateList?.addItem (title: template.name,
										value: template.id)
			}
		}
		popTemplateList?.setValueAsString (value: "*")
		popTemplateList?.userSelectedCallback = { [weak self] value in
			guard let valueS = value as? String else { return }
			self?.searchComp = valueS
			self?.performSearch ()
		}
	}
	
	func displatItemsCount () {
		let countText = "Items: \(self.itemFoundList ().count)/\(project.recordList.count) (\((project.recordList.filter { $0.status == .toBeRendered }).count ) to be rendered)"
		XMain.execute { [weak self] in
			self?.itemsCountText = countText
		}
		lblItemsCount?.setValue (countText)
	}
	
	func setupSearch () {
		srcSearch?.searchTextChanged = { text in
			self.searchText = text
			self.performSearch ()
		}
	}
	
	func displayData () {
		XMain.execute { [self] in
			setupSearch ()
			
			chkRenderAll?.setup (initialValue: false) { value in
				self.itemFoundList ().forEach {
					$0.status = value ? .toBeRendered : .rendered
				}
				self.updateLiveData ()
			}
			displatItemsCount ()
			
			populateTemplate ()
			srcSearch?.delegate = self
			
			self.statusText = ""
			lblStatus?.setValue ("")
		}
	}
	
	func updateLiveData () {
		pruneStoreCache()
		XMain.execute { [weak self] in
			self?.listRefreshId = UUID()
			self?.displatItemsCount()
		}
	}
	
	// MARK: - Observer
	func setupObservers () {
		project.observeUpdate (observerId: vcObserverId) { [weak self] in
			self?.updateLiveData ()
			self?.displayData ()
		}
		UMNotify.observeString (keyword: project.statusUpdateKey) { [weak self] status in
			XMain.execute {
				self?.statusText = status ?? ""
			}
			self?.lblStatus?.setValue (status)
		}
	}
	
	// MARK: - View Cycle
	override func viewDidLoad () {
		super.viewDidLoad ()
		
		// Remove all storyboard subviews and install the SwiftUI hosting view
		self.view.subviews.forEach { $0.removeFromSuperview() }
		
		let hostingView = NSHostingView (rootView: BBAEProjectView (vc: self))
		hostingView.translatesAutoresizingMaskIntoConstraints = false
		self.view.addSubview (hostingView)
		NSLayoutConstraint.activate ([
			hostingView.leadingAnchor.constraint (equalTo: self.view.leadingAnchor),
			hostingView.trailingAnchor.constraint (equalTo: self.view.trailingAnchor),
			hostingView.topAnchor.constraint (equalTo: self.view.topAnchor),
			hostingView.bottomAnchor.constraint (equalTo: self.view.bottomAnchor)
		])
	}

	override func willAppear () {
		displayData ()
		setupObservers ()
		if isNew {
			isNew = false
			BBAEProjectSettingsVC.showSheet (currentController: self,
											project: project)
		}
	}
	
	override func appeared () {
		idleTimer.loop (interval: 1) { [weak self] in
			XMain.execute { [weak self] in
				if self?.view.window?.isOnActiveSpace == true {
					BBAEProjectVC.currentProject = self?.project
				}
			}
		}
		if firstlaunch {
			firstlaunch = false
			UMAlert.twoButtons (message: "AERender Missing",
								informativeText: """
It seems it's the firts time you launch Batch Buddy AE.
In order to render the comps this app needs to know where the executable AERender in the app folder of Adobe Affter Effects is.
Would you like me to search it?
""",
								button0Txt: "No, Thanks, Later",
								button1Txt: "Yes, continue") {
//			BBAESettingsVC.showWindow (goToTab: .rendering)
			AERenderSearcherVC.showWindow ()
			}
		}
	}
	
	override func willDisppear() {
		idleTimer.stop ()
		UMDispatch.remove (key: "media.ulti.bbae.projectUpdate.\(project.id)", myId: vcObserverId)
	}
	
	// MARK: - Show
	static func showWindow (bbaeProject :	BBAEProject,
							isNew :			Bool) {
		UMWindowsGroup.shared.show (id: UMId.newId (),
									viewControllerId: Self.storyboardId,
									windowTitle: bbaeProject.name,
									disableResize: false,
									minWidth: 960,
									maxWidth: 4000,
									minHeight: 560) { vc in
			guard let vc = vc as? Self else { return }
			vc.project = bbaeProject
			vc.isNew = isNew
		}
		
	}
	
	// MARK: - Actions
	@IBAction func btnTemplatePanelPressed(_ sender: Any) {
		BBAETemplatePanelVC.showWindow (project: project)
	}
	
	@IBAction func btnTemplates (_ sender: Any) {
		BBAETemplateListVC.showWindow (bbaeProject: project)
	}
	
	@IBAction func btnColorsPressed (_ sender: Any) {
		BBAEProjectColorListVC.showWindow (bbaeProject: project)
	}
	
	@IBAction func btnaddItemPressed (_ sender: Any) {
		var lastComp = BBAEProject.getComp (withId: project.lastTemplateId)
		if lastComp == nil {
			lastComp = project.compList.first
		}
		let newRecord = BBAERecord (comp: lastComp)
		project.recordList.append (newRecord)
		project.save ()
		updateLiveData ()
		XMain.execute { [weak self] in
			self?.selectedRecordIds = [newRecord.id]
			self?.primarySelectionId = newRecord.id
		}
	}
	
	@IBAction func btnRenderPressed (_ sender: Any) {
		guard !BBAERenderingVC.model.isActive else {
			UMAlert.ok (message: "Render in progress", informativeText: "Wait for the current render to finish.")
			return
		}
		
		guard project.aepFilePresent () else {
			UMAlert.ok (message: "Alert",
						informativeText: "After Effects file (AEP) missing.")
			return
		}
		guard BBAESettings.shared.aeRenderExists () else {
			UMAlert.ok (message: "Alert",
						informativeText: "AERender not present.")
			return

		}
		
		BBAERenderingVC.showSheet (currentController: self)
		project.renderItemsNeedingRender () { success, error in
			if success {
				UMShowNotification (title: "Render",
									informativeText: "Comp(s) rendered with no errors")
			} else {
				if !success {
					UMAlert.ok (message: "After Effects Render Error",
								informativeText: error)
				}
			}
			self.updateLiveData ()
		}
	}
	
	@IBAction func btnRenderFolderPressed (_ sender: Any) {
		UMFileDialogs.chooseFolder (title: "Render Folder",
									message: "Choose Render Folder For Project",
									defaultPath: project.renderFolder_) { url in
			self.project.renderFolder_ = url
		}
	}
	
	@IBAction func btnProjectSettingsPressed (_ sender: Any) {
		if IHKeyModifier.commandIsPressed() {
			project.openAEproject ()
		} else {
			BBAEProjectSettingsVC.showSheet (currentController: self,
											project: project)
		}
	}
	
	@IBAction func btnShowTpoBeRenderedPressed (_ sender: Any) {
		showToBeRenderedOnly.toggle ()
		self.updateLiveData ()
	}
	
	@IBAction func btnCompactPressed (_ sender: Any) {
		displayMode = displayMode == .normal ? .compact : .normal
		project.setDisplayModeForAllRecord (displayMode)
		project.notifyUpdate ()
		updateLiveData ()
	}
	
	// MARK: - Record CRUD (called from SwiftUI cells)
	
	func removeRecordFromList(_ id: String) {
		project.recordList.removeAll { $0.id == id }
		storeCache.removeValue(forKey: id)
		selectedRecordIds.remove (id)
		if primarySelectionId == id { primarySelectionId = nil }
		project.save()
		updateLiveData()
	}
	
	func duplicateRecordInList(_ id: String) {
		project.duplicateItem(id)
		project.save()
		updateLiveData()
	}
	
	// MARK: - CTX menu Render
	var currentRecord :	BBAERecord?
	
	@IBAction func ctxMenuDontRender (_ sender: Any) {
		guard let currentRecord = currentRecord else { return }
		if currentRecord.status == .rendered || currentRecord.status == .toBeRendered {
			currentRecord.status = .dontRender
		}
		self.currentRecord = nil
		updateLiveData ()
	}
	
	@IBAction func ctxMenuToRender (_ sender: Any) {
		guard let currentRecord = currentRecord else { return }
		currentRecord.status = .toBeRendered
		self.currentRecord = nil
		updateLiveData ()
	}

}


extension BBAEProjectVC :	NSTextDelegate,
							NSSearchFieldDelegate {
	
	func performSearch () {
		if let src = srcSearch {
			searchText = src.stringValue
		}
		Queue.execute { [self] in
			searchQueue.perform {
				self.updateLiveData ()
			}
		}
	}
	
	func textDidChange (_ notification: Notification) {
		performSearch ()
	}
	
	func searchFieldDidStartSearching (_ sender: NSSearchField) {
		performSearch ()
	}
	
	func searchFieldDidEndSearching (_ sender: NSSearchField) {
		performSearch ()
	}
}


// MARK: - Keyboard commands

extension BBAEProjectVC {

	/// Moves the selection up or down the visible list.
	func moveSelection (by offset: Int) {
		let list = itemFoundList ()
		guard !list.isEmpty else { return }
		var index = list.firstIndex { $0.id == primarySelectionId } ?? (offset > 0 ? -1 : list.count)
		index = min (max (index + offset, 0), list.count - 1)
		let id = list [index].id
		selectedRecordIds = [id]
		primarySelectionId = id
	}

	func selectAllVisible () {
		let list = itemFoundList ()
		selectedRecordIds = Set (list.map { $0.id })
		primarySelectionId = list.first?.id
	}

	func duplicateSelection () {
		selectedRecords.forEach { duplicateRecordInList ($0.id) }
	}

	func deleteSelection () {
		let records = selectedRecords
		guard !records.isEmpty else { return }
		let what = records.count == 1 ? "\"\(records [0].displayId ())\"" : "\(records.count) records"
		guard UMAlert.okCancel (message: "Delete \(what)?",
								informativeText: "This can't be undone.",
								customOk: "Delete") else { return }
		records.forEach { removeRecordFromList ($0.id) }
	}

	func renderSelection () {
		guard let record = primarySelectedRecord else { return }
		BBAERecordActions.render (record, project: project, vc: self)
	}
}

/// Invisible buttons that carry the window's keyboard shortcuts.
struct BBAEProjectShortcuts: View {
	@ObservedObject var vc: BBAEProjectVC

	var body: some View {
		ZStack {
			shortcut ("n", [.command, .shift]) { $0.btnaddItemPressed ($0) }
			shortcut ("d", .command) { $0.duplicateSelection () }
			shortcut (.delete, .command) { $0.deleteSelection () }
			shortcut ("r", .command) { $0.btnRenderPressed ($0) }
			shortcut ("r", [.command, .shift]) { $0.renderSelection () }
			shortcut ("f", .command) { $0.focusSearchToken += 1 }
			shortcut (.upArrow, [.command, .option]) { $0.moveSelection (by: -1) }
			shortcut (.downArrow, [.command, .option]) { $0.moveSelection (by: 1) }
			shortcut ("a", [.command, .option]) { $0.selectAllVisible () }
			shortcut ("s", [.command, .option]) { $0.showSidebar.toggle () }
			shortcut ("i", [.command, .option]) { $0.showInspector.toggle () }
		}
		.frame (width: 0, height: 0)
		.opacity (0)
		.accessibilityHidden (true)
	}

	private func shortcut (_ key: KeyEquivalent, _ modifiers: EventModifiers, action: @escaping (BBAEProjectVC) -> Void) -> some View {
		Button ("") { [weak vc] in
			guard let vc else { return }
			action (vc)
		}
		.keyboardShortcut (key, modifiers: modifiers)
		.buttonStyle (.plain)
	}
}

// MARK: - SwiftUI Root View

/// Project window: in-content top bar, three columns (sidebar, records, inspector), status bar.
struct BBAEProjectView: View {
	@ObservedObject var vc: BBAEProjectVC

	var body: some View {
		VStack (spacing: 0) {
			BBAEProjectTopBar (vc: vc)
			UMUIThreeColumnSplitView (showSidebar: $vc.showSidebar,
									  showInspector: $vc.showInspector,
									  sidebarWidth: UMUIColumnWidth (min: 200, ideal: 230, max: 320),
									  inspectorWidth: UMUIColumnWidth (min: 320, ideal: 380, max: 560),
									  contentMinWidth: 380) {
				BBAEProjectSidebar (vc: vc)
			} content: {
				BBAERecordListView (vc: vc)
			} inspector: {
				BBAERecordInspectorView (vc: vc)
			}
			BBAEProjectStatusBar (vc: vc)
		}
		.background (BBAEProjectShortcuts (vc: vc))
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}
}

// MARK: - Top Bar

struct BBAEProjectTopBar: View {
	@ObservedObject var vc: BBAEProjectVC
	@FocusState private var searchFocused: Bool

	private var toRenderCount: Int {
		vc.project.recordList.filter { $0.status == .toBeRendered }.count
	}

	var body: some View {
		BBAETopBar {
			UMUIIconToggle ("sidebar.left", isOn: $vc.showSidebar, help: "Show or hide the sidebar (⌥⌘S)")
			HStack (spacing: 4) {
				Image (systemName: "magnifyingglass")
					.font (.system (size: 11))
					.foregroundColor (.secondary)
				UMUITextField (placeholder: "Search records",
							   value: Binding (get: { vc.searchText },
											   set: { [weak vc] newValue in
												   vc?.searchText = newValue
												   vc?.performSearch ()
											   }),
							   size: .small,
							   isClearable: true)
					.focused ($searchFocused)
			}
			.frame (width: 220)
			.help ("Search records (⌘F)")
			.onChange (of: vc.focusSearchToken) { _ in searchFocused = true }
		} center: {
			Text (vc.project?.name ?? "")
				.font (.system (size: 13, weight: .semibold))
				.lineLimit (1)
				.truncationMode (.middle)
				.frame (maxWidth: 260)
		} trailing: {
			UMUISegmentedBar (options: ["List", "Cards"],
							  selection: Binding (get: { vc.displayMode == .compact ? "List" : "Cards" },
												  set: { [weak vc] newValue in
													  guard let vc else { return }
													  let wantsCompact = newValue == "List"
													  if wantsCompact != (vc.displayMode == .compact) {
														  vc.btnCompactPressed (vc)
													  }
												  }),
							  size: .small,
							  iconProvider: { $0 == "List" ? "list.bullet" : "rectangle.grid.1x2" })
				.fixedSize ()
				.help ("List shows one line per record, Cards show the fields inline")
			UMUICapsuleButton (toRenderCount > 0 ? "Render \(toRenderCount)" : "Render",
							   systemImage: "play.fill",
							   style: .accent,
							   size: .small) { [weak vc] in
				guard let vc else { return }
				vc.btnRenderPressed (vc)
			}
			.fixedSize ()
			.help ("Render every record marked To Render (⌘R)")
			UMUIIconToggle ("sidebar.right", isOn: $vc.showInspector, help: "Show or hide the inspector (⌥⌘I)")
		}
	}
}

// MARK: - Sidebar

struct BBAEProjectSidebar: View {
	@ObservedObject var vc: BBAEProjectVC

	private var records: [BBAERecord] { vc.project?.recordList ?? [] }

	var body: some View {
		VStack (spacing: 0) {
			ScrollView (.vertical, showsIndicators: false) {
				VStack (alignment: .leading, spacing: 1) {
					BBAESidebarCaption ("Records")
					sidebarRow (title: "All Records",
								icon: "tray.full",
								count: records.count,
								selected: !vc.showToBeRenderedOnly) { [weak vc] in
						vc?.showToBeRenderedOnly = false
						vc?.updateLiveData ()
					}
					sidebarRow (title: "To Render",
								icon: "circle.dashed",
								count: records.filter { $0.status == .toBeRendered }.count,
								selected: vc.showToBeRenderedOnly,
								highlighted: true) { [weak vc] in
						vc?.showToBeRenderedOnly = true
						vc?.updateLiveData ()
					}

					BBAESidebarCaption ("Comps")
					sidebarRow (title: "All Comps",
								icon: "square.grid.2x2",
								count: records.count,
								selected: vc.searchComp == "*") { [weak vc] in
						vc?.searchComp = "*"
						vc?.performSearch ()
					}
					ForEach (vc.project?.compList ?? [], id: \.id) { comp in
						sidebarRow (title: comp.name,
									icon: comp.isGroup == true ? "square.stack.3d.up" : "film",
									count: records.filter { $0.compId == comp.id }.count,
									selected: vc.searchComp == comp.id) { [weak vc] in
							vc?.searchComp = comp.id
							vc?.performSearch ()
						}
					}

					BBAESidebarCaption ("Project")
					actionRow (title: "Comp Templates", icon: "doc.text") { [weak vc] in
						guard let vc else { return }
						vc.btnTemplates (vc)
					}
					actionRow (title: "Template Panel", icon: "rectangle.3.group") { [weak vc] in
						guard let vc else { return }
						vc.btnTemplatePanelPressed (vc)
					}
					actionRow (title: "Colors", icon: "paintpalette") { [weak vc] in
						guard let vc else { return }
						vc.btnColorsPressed (vc)
					}
					actionRow (title: "Output Folder", icon: "folder") { [weak vc] in
						guard let vc else { return }
						vc.btnRenderFolderPressed (vc)
					}
					actionRow (title: "Project Settings", icon: "gearshape") { [weak vc] in
						guard let vc else { return }
						vc.btnProjectSettingsPressed (vc)
					}
					actionRow (title: "Open in After Effects", icon: "arrow.up.forward.app") { [weak vc] in
						vc?.project?.openAEproject ()
					}
				}
				.padding (.horizontal, 8)
				.padding (.bottom, 8)
			}
			BBAEHairline ()
			UMUICapsuleButton ("Add Record", systemImage: "plus", style: .accent, size: .normal) { [weak vc] in
				guard let vc else { return }
				vc.btnaddItemPressed (vc)
			}
			.frame (maxWidth: .infinity)
			.help ("Add a record (⇧⌘N)")
			.padding (10)
			.help ("Add a record using the last used comp (⌘N)")
		}
		.background (BBAETheme.windowBackground)
	}

	private func sidebarRow (title: String,
							 icon: String,
							 count: Int,
							 selected: Bool,
							 highlighted: Bool = false,
							 action: @escaping () -> Void) -> some View {
		UMUIListRow (title: title,
					 systemImage: icon,
					 selectionStyle: .solid,
					 isSelected: selected,
					 action: action) {
			BBAECountBadge (count: count, highlighted: highlighted && count > 0)
		}
	}

	private func actionRow (title: String, icon: String, action: @escaping () -> Void) -> some View {
		UMUIListRow (title: title,
					 systemImage: icon,
					 selectionStyle: .subtle,
					 isSelected: false,
					 action: action) {
			EmptyView ()
		}
	}
}

// MARK: - Status Bar

struct BBAEProjectStatusBar: View {
	@ObservedObject var vc: BBAEProjectVC
	@ObservedObject private var render = BBAERenderingVC.model

	var body: some View {
		BBAEStatusBar {
			if render.isActive {
				ProgressView (value: render.globalProgress)
					.progressViewStyle (.linear)
					.frame (width: 100)
				Text ("\(render.record.isEmpty ? "Rendering" : render.record) · \(render.counterString) · \(render.globalPercentageString)")
					.font (.system (size: 11).monospacedDigit ())
					.lineLimit (1)
					.truncationMode (.middle)
				if !render.isSheetVisible {
					Button ("Show") { [weak vc] in
						guard let vc else { return }
						BBAERenderingVC.showSheet (currentController: vc)
					}
					.buttonStyle (.link)
					.font (.system (size: 11))
				}
				BBAEHairline (vertical: true).frame (height: 12)
			}
			Text (vc.itemsCountText)
				.lineLimit (1)
			if !vc.statusText.isEmpty {
				BBAEHairline (vertical: true).frame (height: 12)
				Text (vc.statusText)
					.foregroundColor (.accentColor)
					.lineLimit (1)
					.truncationMode (.middle)
			}
		} trailing: {
			if let folder = vc.project?.renderFolder {
				Image (systemName: "folder")
				Text (folder.path)
					.lineLimit (1)
					.truncationMode (.head)
					.frame (maxWidth: 360, alignment: .trailing)
					.help ("Output folder: \(folder.path)")
			}
		}
	}
}
