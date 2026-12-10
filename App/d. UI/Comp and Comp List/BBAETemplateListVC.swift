//
//  BBAETemplateListVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 23/04/2021.
//

import Cocoa
import SwiftUI
import UMOmniaFramework
import UMUIControls

class BBAETemplateListVC :	UMViewController, ObservableObject {
	
	static let storyboardId = 	"BBAETemplateListVC"
	static let storyboardName =	"BBAETemplate"
	
	// MARK: - UI Elements
	@IBOutlet weak var tblCompList: UMTableView?
	@IBOutlet weak var fldTemplateName: UMTextField?
	@IBOutlet weak var stckShortNameGroup: NSStackView?
	@IBOutlet weak var fldShortName: UMTextField?
	@IBOutlet weak var tblCompFieldList: UMTableView?
	@IBOutlet var ctxMenuAddItem: NSMenu?
	@IBOutlet weak var imgWarningDuplicate: NSImageView?
	@IBOutlet weak var chkGroupOfTemplates: UMCheckButton?
	@IBOutlet weak var lblNumberOfTemplates: NSTextField?
	
	@IBOutlet weak var chkOverrideRenderFolder: UMCheckButton?
	@IBOutlet weak var lblSameFolderAs: NSTextField?
	@IBOutlet weak var popSameFolderAs: UMPopUpButton?
	
	@IBOutlet weak var cnsTableTrailing: NSLayoutConstraint?

	@IBOutlet weak var btnCustomAERender: UMRoundedRectButton?
	
	// MARK: - Vars
	var project :				BBAEProject!
	@Published var currentSelectedComp :	BBAEComp? =	nil {
		didSet {
			XMain.execute { [weak self] in
				self?.displayData ()
				self?.tblCompFieldList?.reloadDataInMainThread ()
			}
		}
	}
	static var selectedTemplateId :	String? =	nil
	
	private let vcObserverId = UMId.newId (useCounter: false)
	
	@Published var isShortNameDuplicate: Bool = false
	
	var strongScrollViewCompList: NSScrollView?
	var strongScrollViewFieldList: NSScrollView?
	
	// MARK: - Display
	func setupOverrideRenderFolder () {
		let isEnabled = currentSelectedComp?.overrideRenderFolder.override == true
		&& currentSelectedComp?.mediaInFieldList == true
		lblSameFolderAs?.isEnabled = isEnabled
		popSameFolderAs?.isEnabled = isEnabled
		chkOverrideRenderFolder?.setup (initialValue: currentSelectedComp?.overrideRenderFolder.override == true) { [weak self] newValue in
			self?.currentSelectedComp?.overrideRenderFolder.override = newValue
			self?.setupOverrideRenderFolder ()
			self?.project.notifyUpdate ()
		}
		guard isEnabled,
		let currentSelectedComp = currentSelectedComp else { return }
		popSameFolderAs?.clear ()
		for field in currentSelectedComp.mediaFieldList {
			popSameFolderAs?.addItem (title: field.fieldName,
									 value: field.id)
		}
		popSameFolderAs?.addItem (title: "Not Set",
								 value: "")
		popSameFolderAs?.setValueAsString (value: currentSelectedComp.overrideRenderFolder.mediaFieldId)
		if currentSelectedComp.mediaFieldList.count == 1 {
			popSameFolderAs?.setValueAsString (value: currentSelectedComp.mediaFieldList.first!.fieldName)
		}
		popSameFolderAs?.userSelectedCallback = { [weak self] value in
			self?.currentSelectedComp?.overrideRenderFolder.mediaFieldId = value as! String
			self?.project.notifyUpdate ()
		}
	}
	
	func setupTemplateListTable () {
		tblCompList?.rowCount = { self.project.compList.count }
		tblCompList?.cellHeight = { _ in
			26
		}
		tblCompList?.registerCell (cellId: "BBAEProjectTemplateListCellV2")
		
		tblCompList?.cellHandler = { [self] row in
			let template = project.compList [row]
			if let table = tblCompList {
				let cell = BBAEProjectTemplateListCellV2.getCell (table,
																  template: template,
																  delegate: self,
																  selected: template.id == currentSelectedComp?.id)
				return cell
			}
			return nil
		}
		
		tblCompList?.rowSelected = { [self] row in
			currentSelectedComp = row != nil
				? project.compList [row!]
				: nil
		}
		
		tblCompList?.sortCallback = { [self] fromIndex, toIndex in
			project.compList.move (fromOffsets: IndexSet (integer: fromIndex),
								   toOffset: toIndex)
			tblCompList?.reloadDataInMainThread ()
			project.notifyUpdate (andSave: true)
			project.updateValuesAfterStructureChange ()
		}
		
		tblCompList?.reloadData ()
	}
	
	// MARK: - setupTemplateCompFieldListTable
	func setupTemplateCompFieldListTable () {
		tblCompFieldList?.rowCount = { self.currentSelectedComp?.fieldList.count ?? 0 }
		
		tblCompFieldList?.cellHeight = { row in
			guard let currentSelectedTemplate = self.currentSelectedComp else { return 0 }
			switch currentSelectedTemplate.fieldList [row].type {
				case .text, .checkBox:
					return 50
				case .colorFill:
					return 50
				case .image:
					return 104
				case .video:
					return 104
				case .audio:
					return 104
				case .vectorAI:
					return 104
				case .longText:
					return 50
				case .recordId:
					return 28
				case .numericValue:
					return 108
			}
		}
		
		tblCompFieldList?.cellHandler =  { [self] row in
			guard let currentSelectedTemplate = currentSelectedComp else {
				return nil
			}
			if let table = tblCompFieldList {
				let cell = BBAETemplateStructureCell.getCell (table,
															  compField: currentSelectedTemplate.fieldList [row],
															  comp: currentSelectedTemplate,
															  project: project,
															  delegate: self)
				if let cell {
					BBAEReorderGrip.install (in: cell, table: table) { [weak self] from, to in
						self?.tblCompFieldList?.sortCallback? (from, to)
					}
				}
				return cell
			}
			return nil
		}
		
		tblCompFieldList?.sortCallback = { [self] fromIndex, toIndex in
			guard let currentSelectedComp = currentSelectedComp else {return}
			currentSelectedComp.fieldList.move (fromOffsets: IndexSet (arrayLiteral: fromIndex),
												toOffset: toIndex)
			tblCompFieldList?.reloadDataInMainThread ()
			project.updateValuesAfterStructureChange ()
			project.notifyUpdate (andSave: true)
		}
	}
	
	func setupCheckGroup () {
		chkGroupOfTemplates?.setup (initialValue: currentSelectedComp?.isGroup ?? false) { [weak self] newValue in
			self?.currentSelectedComp?.isGroup = newValue
			self?.setupNumberOfTemplatesLabel ()
			self?.project.notifyUpdate ()
		}
	}
	
	func setupNumberOfTemplatesLabel () {
		if currentSelectedComp?.isGroup == true {
			lblNumberOfTemplates?.stringValue = "\(currentSelectedComp!.compGroupList!.count) Templates"
			stckShortNameGroup?.isHidden = true
		} else {
			lblNumberOfTemplates?.stringValue = ""
			stckShortNameGroup?.isHidden = false
		}
	}
	
	func setupBtnCustomAERender () {
		XMain.execute { [self] in
			btnCustomAERender?.title = "Custom AE Project" + (currentSelectedComp?.customAEProjectUrl != nil ? " YES" : "")
		}
	}
	
	// MARK: - displayData
	func displayData () {
		setupCheckGroup ()
		setupNumberOfTemplatesLabel ()
		setupTemplateCompFieldListTable ()
		setupOverrideRenderFolder ()
		
		checkDuplicateShortName ()
		if currentSelectedComp == nil && project.compList.first != nil {
			currentSelectedComp = project.compList.first
			setupCheckGroup ()
		}
		if let currentSelectedTemplate = currentSelectedComp {
			fldTemplateName?.setValue (currentSelectedTemplate.name)
			fldShortName?.setValue (currentSelectedTemplate.shortName)
			fldTemplateName?.isHidden = false
			fldShortName?.isHidden = false
		} else {
			fldTemplateName?.setValue ("")
			fldShortName?.setValue ("")
			fldTemplateName?.isHidden = true
			fldShortName?.isHidden = true
		}
		
		idleTimer.loop (interval: 0.5) { [self] in
			if BBAETemplateListVC.selectedTemplateId != nil {
				guard let selectedTemplate = (project.compList.first { $0.id == BBAETemplateListVC.selectedTemplateId! }) else { return }
				BBAETemplateListVC.selectedTemplateId = nil
				currentSelectedComp = selectedTemplate
				tblCompList?.reloadDataInMainThread ()
				project.lastTemplateId = currentSelectedComp?.id
			}
			checkDuplicateShortName ()
		}
		
		setupBtnCustomAERender ()
	}
	
	func update () {
		tblCompList?.reloadDataInMainThread ()
		tblCompFieldList?.reloadDataInMainThread ()
		setupBtnCustomAERender ()
	}
	
	func setupObservers () {
		project.observeUpdate (observerId: vcObserverId) { [weak self] in
			self?.update ()
		}
	}
	
	// MARK: - View Cycle
	override func viewDidLoad () {
		super.viewDidLoad ()
		
		// Capture and retain the scroll views of the table views
		self.strongScrollViewCompList = tblCompList?.enclosingScrollView
		self.strongScrollViewFieldList = tblCompFieldList?.enclosingScrollView
		
		// Remove all existing subviews loaded from the storyboard to prevent overlapping!
		self.view.subviews.forEach { subview in
			if subview != strongScrollViewCompList && subview != strongScrollViewFieldList {
				subview.removeFromSuperview ()
			}
		}
		
		// Seamlessly embed the modern SwiftUI View inside NSHostingView
		let hostingView = NSHostingView (rootView: BBAETemplateListView (vc: self))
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
		setupTemplateListTable ()
		tblCompList?.reloadData ()
		
		tblCompList?.addRoundedBackground (color: NSColor.clear)
		tblCompFieldList?.addRoundedBackground (color: NSColor.clear)
	}
	
	override func loaded () {
		if let table = tblCompFieldList {
			BBAETemplateStructureCell.registerCells (table)
		}
	}
	
	// MARK: - Idle
	func checkDuplicateShortName () {
		XMain.execute { [self] in
			imgWarningDuplicate?.isHidden = true
			if let currentSelectedComp = currentSelectedComp {
				for template in project.compList {
					if template.id != currentSelectedComp.id,
					   template.shortName.lowercased () == fldShortName?.stringValue.lowercased () {
						imgWarningDuplicate?.isHidden = false
					}
				}
			}
		}
	}
			
	// MARK: - Show
	static func showWindow (bbaeProject :			BBAEProject,
							selectedTemplateId :	String? =	nil) {
		BBAETemplateListVC.selectedTemplateId = selectedTemplateId
		UMWindowsGroup.shared.show (id: "media.ulti.bbaetemplatelistvc.\(bbaeProject.id)",
									viewControllerId: Self.storyboardId,
									storyboardName: Self.storyboardName,
									bundle: nil,
									windowTitle: "\(bbaeProject.name) — Comp Templates",
									minWidth: 820,
									maxWidth: 1600,
									minHeight: 600,
									maxHeight: nil) { vc in
			guard let vc = vc as? Self else { return }
			vc.project = bbaeProject
		}
	}
	
	override func disappeared () {
		UMWindowsGroup.shared.didClose (id: "media.ulti.bbaetemplatelistvc.\(project.id)")
		UMDispatch.remove (key: "media.ulti.bbae.projectUpdate.\(project.id)", myId: vcObserverId)
	}
	
	// MARK: - Actions
	@IBAction func btnTemplateGroupListPressed(_ sender: Any) {
		guard let currentSelectedTemplate = currentSelectedComp else { return }
		BBAETemplateGroupListVC.showSheet (currentController: self,
										   project: project,
										   template: currentSelectedTemplate)
	}
	
	@IBAction func fldTemplateNameChanged (_ sender: Any) {
		currentSelectedComp?.name = fldTemplateName?.stringValue ?? ""
		tblCompList?.reloadDataInMainThread ()
		project.save ()
		project.notifyUpdate ()
	}
	
	@IBAction func fldShortNameChanged (_ sender: Any) {
		currentSelectedComp?.shortName_ = fldShortName?.stringValue ?? ""
		project.save ()
		project.notifyUpdate ()
	}
	
	@IBAction func btAddTemplate (_ sender: Any) {
		let newTemplate = BBAEComp (name: "Untitled")
		project.compList.append (newTemplate)
		project.save ()
		project.notifyUpdate ()
		tblCompList?.reloadDataInMainThread ()
		currentSelectedComp = newTemplate
		setupCheckGroup ()
	}
	
	func addItem (tag :	Int) {
		let type :	BBAECompField.FieldType
		switch tag {
			case 0: 	type = .text
			case 1: 	type = .image
			case 2: 	type = .video
			case 3: 	type = .colorFill
			case 4: 	type = .audio
			case 5: 	type = .numericValue
			case 6: 	type = .vectorAI
			case 7:		type = .longText
			case 8:		type = .checkBox
			case 9:		type = .recordId
		default:	return
		}
		guard let currentSelectedTemplate = currentSelectedComp else { return }
		currentSelectedTemplate.objectOrder = currentSelectedTemplate.objectOrder != nil ? currentSelectedTemplate.objectOrder! + 1 : 1
		let newField = BBAECompField (type: type,
									 order: currentSelectedTemplate.objectOrder!)
		BBAECompField.addFieldToGlobalList (newField)
		currentSelectedTemplate.addField (newField)
		XMain.execute (after: 0.25) { [self] in
			tblCompFieldList?.reloadDataInMainThread ()
			Queue.execute (after: 0.75) { [self] in
				project.updateValuesAfterStructureChange ()
				project.notifyUpdate ()
			}
		}
	}
	
	func newItem (tag :	Int) {
		if view.window?.isKeyWindow == true {
			addItem (tag: tag)
		}
	}
	
	@IBAction func btAddITem (_ sender: NSButton) {
		if let event = NSApplication.shared.currentEvent, let menu = ctxMenuAddItem {
			NSMenu.popUpContextMenu (menu,
									 with: event,
									 for: sender)
		}
	}

	@IBAction func ctxMenuAddItemSelected (_ sender: NSMenuItem) {
		PerfAn.start (#function)
		defer {
			PerfAn.end ()
		}

		addItem (tag: sender.tag)
	}
	
	
	@IBAction func btnTemplateSettingsPressed (_ sender: Any) {
		guard let template = currentSelectedComp else { return }
		BBAECompSettingsVC.showSheet (currentController: self,
										  template: template,
										  project: project)
	}
	
	@IBAction func btnExportCompTemplatePressed (_ sender: Any) {
		guard let currentSelectedComp = currentSelectedComp else { return }
		UMFileDialogs.save (title: "Save Template Comp",
							availableExtensions: ["bbtemplate"]) { url in
			guard let url = url else { return }
			currentSelectedComp.export (toUrl: url)
		}
	}
	
	@IBAction func btnImportCompTemplatePressed (_ sender: Any) {
		UMFileDialogs.open (title: "Import Template Comp",
							message: "Select",
							availableExtensions: ["bbtemplate"]) { [weak self] url in
			self?.project.importCompTemplate (url)
		}
	}
	
	@IBAction func btnOkPressed (_ sender: Any) {
//		ACTION
		close ()
	}
	
	@IBAction func btnCancelPressed(_ sender: Any) {
		close ()
	}
	
	@IBAction func btncustomAERenderPressed(_ sender: Any) {
		guard let currentSelectedComp else { return }
		BBAECompCustomAERenderVC.showSheet (currentController: self,
											  project: project,
											  comp: currentSelectedComp)
	}
	
}


// MARK: - BBAEProjectTemplateListCellDelegate
extension BBAETemplateListVC :	BBAEProjectTemplateListCellDelegate {
	
	func removeTemplate (bbaeTemplate: BBAEComp) {
		project.compList = project.compList.filter { $0.id != bbaeTemplate.id }
		project.updateValuesAfterStructureChange ()
		project.notifyUpdate ()
		tblCompFieldList?.reloadDataInMainThread ()
		currentSelectedComp = nil
		setupCheckGroup ()
		update ()
	}
	
	func updateTemplate (bbaeTemplate: BBAEComp) {
		project.updateValuesAfterStructureChange ()
		project.notifyUpdate ()
		update ()
	}
	
	func duplicateTemplate (bbaeTemplate: BBAEComp) {
		project.duplicateTemplate (bbaeTemplate)
		project.updateValuesAfterStructureChange ()
		project.notifyUpdate ()
		update ()
	}
	
	
}


// MARK: - BBAETemplateStructureCellDelegate
extension BBAETemplateListVC :	BBAETemplateStructureCellDelegate {
	
	func updateTemplate () {
		project.notifyUpdate ()
	}
	
	func removeTemplateItem (_ id: String) {
		BBAECompField.removeFieldFromGlobalList (withId: id)
		currentSelectedComp?.fieldList = currentSelectedComp!.fieldList.filter { $0.id != id }
		project.updateValuesAfterStructureChange ()
		project.notifyUpdate ()
		tblCompFieldList?.reloadDataInMainThread ()
	}
}

// MARK: - SwiftUI Views
struct BBAETemplateListView : View {
	@ObservedObject var vc: BBAETemplateListVC
	
	var body: some View {
		VStack (spacing: 0) {
			BBAESheetHeader (icon: "film.stack",
							 title: "Comp Templates",
							 subtitle: "Each comp template maps After Effects layers to record fields.")
			HSplitView {
				BBAETemplateListMasterPane (vc: vc)
					.frame (minWidth: 220, idealWidth: 250, maxWidth: 320)
				BBAETemplateListDetailPane (vc: vc)
					.frame (minWidth: 460)
			}
			BBAESheetFooter (doneTitle: "OK",
							 onCancel: { [weak vc] in
								 guard let vc else { return }
								 vc.btnCancelPressed (vc)
							 },
							 onDone: { [weak vc] in
								 guard let vc else { return }
								 vc.btnOkPressed (vc)
							 })
		}
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}
}

struct BBAETemplateListMasterPane: View {
	@ObservedObject var vc: BBAETemplateListVC
	
	var body: some View {
		VStack (spacing: 0) {
			BBAESidebarCaption ("Comps")
			if let scrollView = vc.strongScrollViewCompList {
				TableViewContainer (scrollView: scrollView)
					.padding (.horizontal, 6)
			} else {
				Color.clear
			}
			BBAEHairline ()
			HStack (spacing: 4) {
				UMUIIconButton ("plus", help: "Add a comp template") { [weak vc] in
					guard let vc else { return }
					vc.btAddTemplate (vc)
				}
				UMUIIconButton ("square.and.arrow.down", help: "Import a comp template") { [weak vc] in
					guard let vc else { return }
					vc.btnImportCompTemplatePressed (vc)
				}
				Spacer ()
			}
			.padding (.horizontal, 8)
			.padding (.vertical, 6)
		}
		.background (BBAETheme.windowBackground)
	}
}

struct BBAETemplateListDetailPane: View {
	@ObservedObject var vc: BBAETemplateListVC
	
	private let labelWidth = BBAETheme.sheetLabelWidth
	
	var body: some View {
		VStack (spacing: 0) {
			if let comp = vc.currentSelectedComp {
				// No outer ScrollView: the Fields table fills the remaining height and
				// keeps its own scrolling and drag-to-reorder.
				VStack (alignment: .leading, spacing: 6) {
						UMUISubheading ("Comp", topPadding: 0)
						UMUILabeledRow ("Name", labelWidth: labelWidth) {
							UMUITextField (placeholder: "Comp name",
										   value: Binding (
											get: { comp.name },
											set: { [weak vc] newValue in
												comp.name = newValue
												vc?.tblCompList?.reloadDataInMainThread ()
												vc?.project.save ()
												vc?.project.notifyUpdate ()
											}),
										   labelWidth: 0)
						}
						UMUILabeledRow ("Short Name", labelWidth: labelWidth) {
							HStack (spacing: 6) {
								UMUITextField (placeholder: "Used in file names",
											   value: Binding (
												get: { comp.shortName },
												set: { [weak vc] newValue in
													comp.shortName_ = newValue
													vc?.project.save ()
													vc?.project.notifyUpdate ()
													vc?.checkDuplicateShortName ()
												}),
											   labelWidth: 0)
								if vc.isShortNameDuplicate {
									Image (systemName: "exclamationmark.triangle.fill")
										.foregroundColor (BBAETheme.warning)
										.help ("Another comp uses the same short name")
								}
							}
						}
						UMUILabeledRow ("Group", labelWidth: labelWidth) {
							HStack (spacing: 8) {
								UMUIMiniSwitch ("", isOn: Binding (
									get: { comp.isGroup ?? false },
									set: { [weak vc] newValue in
										comp.isGroup = newValue
										vc?.setupNumberOfTemplatesLabel ()
										vc?.project.notifyUpdate ()
									}))
									.fixedSize ()
								if comp.isGroup == true {
									Text ("\(comp.compGroupList?.count ?? 0) comps")
										.font (.system (size: 11).monospacedDigit ())
										.foregroundColor (.secondary)
									UMUIMiniButton ("Edit Group", systemImage: "list.bullet.indent", style: .gray) { [weak vc] in
										guard let vc else { return }
										vc.btnTemplateGroupListPressed (vc)
									}
									.fixedSize ()
								}
								Spacer ()
								UMUIPopoverInfo ("Groups", icon: "square.stack.3d.up", text: "A group renders several comps from the same record, one after the other.")
							}
						}
						
						if comp.mediaInFieldList == true {
							UMUILabeledRow ("Render Folder", labelWidth: labelWidth) {
								HStack (spacing: 8) {
									UMUIMiniSwitch ("", isOn: Binding (
										get: { comp.overrideRenderFolder.override ?? false },
										set: { [weak vc] newValue in
											comp.overrideRenderFolder.override = newValue
											vc?.project.notifyUpdate ()
										}))
										.fixedSize ()
									if comp.overrideRenderFolder.override == true {
										Text ("Same as")
											.font (.system (size: 11))
											.foregroundColor (.secondary)
										Picker ("", selection: Binding (
											get: { comp.overrideRenderFolder.mediaFieldId },
											set: { [weak vc] newValue in
												comp.overrideRenderFolder.mediaFieldId = newValue
												vc?.project.notifyUpdate ()
											})) {
											ForEach (comp.mediaFieldList, id: \.id) { field in
												Text (field.fieldName).tag (field.id)
											}
											Text ("Not Set").tag ("")
										}
										.labelsHidden ()
										.pickerStyle (.menu)
										.controlSize (.small)
										.frame (maxWidth: 180)
									} else {
										Text ("Project output folder")
											.font (.system (size: 11))
											.foregroundColor (.secondary)
									}
									Spacer ()
								}
							}
						}
						
						UMUILabeledRow ("AE Project", labelWidth: labelWidth) {
							HStack (spacing: 8) {
								Text (comp.customAEProjectUrl?.lastPathComponent ?? "Project default")
									.font (.system (size: 11))
									.foregroundColor (comp.customAEProjectUrl == nil ? .secondary : .primary)
									.lineLimit (1)
									.truncationMode (.middle)
								Spacer ()
								UMUIMiniButton ("Custom…", style: comp.customAEProjectUrl != nil ? .accent : .gray) { [weak vc] in
									guard let vc else { return }
									vc.btncustomAERenderPressed (vc)
								}
								.fixedSize ()
							}
						}
						
						HStack (alignment: .firstTextBaseline) {
							UMUISubheading ("Fields")
							Spacer ()
							if (comp.fieldList.count) > 1 {
								Text ("Drag a field by its icon to reorder")
									.font (.system (size: 10))
									.foregroundColor (.secondary)
							}
						}
						if let scrollView = vc.strongScrollViewFieldList {
							TableViewContainer (scrollView: scrollView)
								.frame (maxWidth: .infinity, minHeight: 160, maxHeight: .infinity)
								.background (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).fill (BBAETheme.cardBackground))
								.overlay (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).stroke (BBAETheme.hairline, lineWidth: 1))
						}
						HStack (spacing: 6) {
							Menu {
								Button ("Text") { vc.addItem (tag: 0) }
								Button ("Long Text") { vc.addItem (tag: 7) }
								Button ("Checkbox") { vc.addItem (tag: 8) }
								Button ("Color Fill") { vc.addItem (tag: 3) }
								Button ("Numeric Value") { vc.addItem (tag: 5) }
								Divider ()
								Button ("Image") { vc.addItem (tag: 1) }
								Button ("Video") { vc.addItem (tag: 2) }
								Button ("Audio") { vc.addItem (tag: 4) }
								Button ("Vector (AI)") { vc.addItem (tag: 6) }
								Divider ()
								Button ("Record ID") { vc.addItem (tag: 9) }
							} label: {
								Label ("Add Field", systemImage: "plus")
							}
							.menuStyle (.borderlessButton)
							.controlSize (.small)
							.fixedSize ()
							Spacer ()
							UMUIMiniButton ("Comp Settings", systemImage: "gearshape", style: .gray) { [weak vc] in
								guard let vc else { return }
								vc.btnTemplateSettingsPressed (vc)
							}
							.fixedSize ()
							UMUIMiniButton ("Export", systemImage: "square.and.arrow.up", style: .gray) { [weak vc] in
								guard let vc else { return }
								vc.btnExportCompTemplatePressed (vc)
							}
							.fixedSize ()
						}
						.padding (.top, 4)
					}
					.padding (16)
			} else {
				UMUIEmptyStateView (systemImage: "film.stack",
									title: "No Comp Selected",
									message: "Select a comp on the left, or add one to map your After Effects layers.",
									actionTitle: "Add Comp") { [weak vc] in
					guard let vc else { return }
					vc.btAddTemplate (vc)
				}
				.frame (maxWidth: .infinity, maxHeight: .infinity)
			}
		}
		.background (BBAETheme.contentBackground)
	}
}

// MARK: - Reorder grip

/// Turns a row's type icon into a drag handle. The icon is an NSImageView, which keeps
/// the mouse-down for itself, so NSTableView never starts its own row drag from there.
/// The grip tracks the drag itself and reports `(from, toOffset)` like `Array.move`.
final class BBAEReorderGrip: NSView {
	
	static let gripId = NSUserInterfaceItemIdentifier ("bbae.reorderGrip")
	
	weak var table: NSTableView?
	var onMove: ((Int, Int) -> Void)?
	private var indicator: NSView?
	
	static func install (in cell: NSView,
						 table: NSTableView,
						 onMove: @escaping (Int, Int) -> Void) {
		let grip: BBAEReorderGrip
		if let existing = cell.subviews.first (where: { $0.identifier == gripId }) as? BBAEReorderGrip {
			grip = existing
		} else {
			guard let icon = firstLeadingImageView (in: cell) else { return }
			grip = BBAEReorderGrip ()
			grip.identifier = gripId
			grip.toolTip = "Drag to reorder"
			let frame = icon.convert (icon.bounds, to: cell).insetBy (dx: -6, dy: -6)
			grip.frame = frame
			grip.autoresizingMask = [.maxXMargin, .minYMargin, .maxYMargin]
			cell.addSubview (grip, positioned: .above, relativeTo: nil)
		}
		grip.table = table
		grip.onMove = onMove
	}
	
	private static func firstLeadingImageView (in view: NSView) -> NSImageView? {
		for sub in view.subviews {
			if let image = sub as? NSImageView,
			   image.convert (image.bounds, to: view).minX < 60 {
				return image
			}
			if !(sub is NSControl),
			   let found = firstLeadingImageView (in: sub) {
				return found
			}
		}
		return nil
	}
	
	override func resetCursorRects () {
		addCursorRect (bounds, cursor: .openHand)
	}
	
	override func acceptsFirstMouse (for event: NSEvent?) -> Bool { true }
	
	override func mouseDown (with event: NSEvent) {
		guard let table, let window else { return }
		let fromRow = table.row (for: self)
		guard fromRow >= 0 else { return }
		NSCursor.closedHand.push ()
		defer {
			NSCursor.pop ()
			indicator?.removeFromSuperview ()
			indicator = nil
		}
		var toOffset: Int? = nil
		while let next = window.nextEvent (matching: [.leftMouseDragged, .leftMouseUp]) {
			if next.type == .leftMouseUp { break }
			table.autoscroll (with: next)
			toOffset = dropOffset (for: next, in: table)
			showIndicator (at: toOffset, in: table)
		}
		guard let toOffset,
			  toOffset != fromRow,
			  toOffset != fromRow + 1 else { return }
		onMove? (fromRow, toOffset)
	}
	
	/// Insertion offset (0...numberOfRows) under the pointer: above a row's middle
	/// goes before it, below goes after it.
	private func dropOffset (for event: NSEvent, in table: NSTableView) -> Int {
		let point = table.convert (event.locationInWindow, from: nil)
		let row = table.row (at: point)
		if row < 0 {
			return point.y < 0 ? 0 : table.numberOfRows
		}
		let rect = table.rect (ofRow: row)
		let isLowerHalf = table.isFlipped ? point.y > rect.midY : point.y < rect.midY
		return isLowerHalf ? row + 1 : row
	}
	
	private func showIndicator (at offset: Int?, in table: NSTableView) {
		guard let offset else { return }
		let y: CGFloat
		if offset < table.numberOfRows {
			y = table.rect (ofRow: offset).minY
		} else if table.numberOfRows > 0 {
			y = table.rect (ofRow: table.numberOfRows - 1).maxY
		} else {
			y = 0
		}
		let line = indicator ?? {
			let view = NSView ()
			view.wantsLayer = true
			view.layer?.backgroundColor = (NSColor (named: "AccentColor") ?? .controlAccentColor).cgColor
			view.layer?.cornerRadius = 1
			table.addSubview (view)
			indicator = view
			return view
		} ()
		line.frame = NSRect (x: 8, y: y - 1, width: table.bounds.width - 16, height: 2)
	}
}

// MARK: - Table View Container Representable


struct TableViewContainer: NSViewRepresentable {
	let scrollView: NSScrollView
	
	func makeNSView(context: Context) -> NSScrollView {
		scrollView.removeFromSuperview()
		return scrollView
	}
	
	func updateNSView(_ nsView: NSScrollView, context: Context) {
		// Handled internally by AppKit table cell handlers
	}
}
