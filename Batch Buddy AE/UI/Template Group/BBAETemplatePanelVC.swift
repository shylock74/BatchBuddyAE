//
//  BBAETemplatePanel.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 29/07/2021.
//

import Cocoa
import UMOmniaFramework
import SwiftUI
import UMUIControls

class BBAETemplatePanelVC :	UMViewController, ObservableObject {
	
	static let storyboardId = 	"BBAETemplatePanelVC"
	static let storyboardName =	"BBAETemplatePanel"
	
	// MARK: - UI Elements
	@IBOutlet weak var popTemplate: UMPopUpButton!
	@IBOutlet weak var srcSearch: UMSearchField!
	@IBOutlet weak var tblList: UMTableView!
	@IBOutlet weak var lblPlaceholderLabel: NSTextField!
	
	var labels :	[NSTextField] =	[]
	
	// MARK: - Vars
	var project :	BBAEProject!

	var searchText :		String =	""
	var searchTemplate =	"*"
	var searchQueue =		UMPressureTask ()

	var selectedComp :	BBAEComp? {
		project.compList.first { $0.id == searchTemplate }
	}
	
	func itemFoundList () -> [BBAERecord] {
		let itemInstanceListFilteredByTemplate = searchTemplate == "*"
			? project.recordList
			: project.recordList.filter { $0.compId == searchTemplate }
		
		if searchText == "" {
			return itemInstanceListFilteredByTemplate
		}
		let searchTextLowercased = searchText.lowercased ()
		return itemInstanceListFilteredByTemplate.filter { $0.umSearchContains (searchTextLowercased) }
	}
	
	// MARK: - Display
	@Published var refreshId = UUID ()
	private var rootInstalled = false
	
	func setWindowTitle () {
		windowTitle = selectedComp.map { "Template Panel — \($0.name)" } ?? "Template Panel"
	}
	
	func selectComp (_ id: String) {
		searchTemplate = id
		updateLiveData ()
	}
	
	// MARK: - Observer
	func setupObservers () {
		project.observeUpdate { [weak self] in
			self?.updateLiveData ()
		}
	}
	
	// MARK: - View Cycle
	override func willAppear () {
		guard !rootInstalled else { return }
		rootInstalled = true
		searchTemplate = project.compList.first?.id ?? "*"
		bbaeInstallRoot (BBAETemplatePanelView (vc: self))
		setWindowTitle ()
		setupObservers ()
	}
	
	func updateLiveData () {
		XMain.execute { [weak self] in
			self?.refreshId = UUID ()
			self?.setWindowTitle ()
		}
	}
	
	// MARK: - Show
	static func showWindow (project :	BBAEProject) {
//		if let uniqueId = uniqueId {
		UMWindowsGroup.shared.show (id: "media.ulti.bbae.templatePanel.\(project.id)",
										viewControllerId: Self.storyboardId,
										storyboardName: Self.storyboardName,
										bundle: nil,
										windowTitle: "Template Panel",
										disableResize: false,
										minWidth: 720,
										maxWidth: 4000,
										minHeight: 420) { vc in
				guard let vc = vc as? Self else { return }
				vc.project = project
			}
	}
	
	// MARK: - Actions
//	@IBAction func btnOkPressed (_ sender: Any) {
//		ACTION
//		close ()
//	}
//
//	@IBAction func btnCancelPressed(_ sender: Any) {
//		close ()
//	}
	
	@IBAction func btnaddItemPressed (_ sender: Any) {
		guard let comp = selectedComp else { return }
		let newItem = BBAERecord (comp: comp)
		project.recordList.append (newItem)
		project.save ()
		project.notifyUpdate ()
		updateLiveData ()
	}
}



extension BBAETemplatePanelVC :	UMBasicTableVCDelegate {
	
}


// MARK: - BBAEProjectItemCellDelegate
extension BBAETemplatePanelVC :	BBAEProjectItemCellDelegate {
	
	func removeItem (bbaeItem: BBAERecord) {
		project.recordList = project.recordList.filter { $0.id != bbaeItem.id }
		project.save ()
//		updateLiveData ()
	}
	
	func updateItem (bbaeItem: BBAERecord) {
//		updateLiveData ()
	}
}


// MARK: - BBAEInstanceCellDelegate
extension BBAETemplatePanelVC :BBAERecordCellDelegate {
	
	func updateRecord () {
		project.save ()
		updateLiveData ()
	}
	
	func removeRecord (_ id: String) {
		project.recordList.removeAll { $0.id == id }
		project.save ()
		updateLiveData ()
	}
	
	func displayInstanceCtxMenu (item :				BBAERecord,
								 button sender :	NSButton) {
//		currentItem = item
//		if let event = NSApplication.shared.currentEvent {
//			NSMenu.popUpContextMenu (mnuCtxRender,
//									 with: event,
//									 for: sender)
//		}
	}
	
	func renderRecord (item: BBAERecord) {
		Queue.execute { [self] in
			guard License.licenseValidated else {
				XMain.execute (after: 0.5 ){
					UMAlert.ok (message: "Warning",
								informativeText: "Unlicensed.")
				}
				return
			}
			item.status = .rendering
			project.notifyUpdate ()
			updateLiveData ()
			project.renderRecord (item) { success, error in
				item.status = success
					? .rendered
					: .toBeRendered
				self.updateLiveData ()
				UMAlert.ok (message: "After Effects Render Error",
							informativeText: error)
			}
		}
//		self.currentItem = nil
	}
	
	func renderPlaceholderInstance (item: BBAERecord) {
		Queue.execute { [self] in
			item.status = .rendering
			project.notifyUpdate ()
			updateLiveData ()
			project.renderPlaceholderItem (item) { value in
				item.status = value
					? .rendered
					: .toBeRendered
				self.updateLiveData ()
			}
		}
//		self.currentItem = nil
	}
	
	func duplicateRecord (_ id: String) {
		project.duplicateItem (id)
		project.save ()
		project.notifyUpdate ()
		updateLiveData ()
	}
}


extension BBAETemplatePanelVC :	NSTextDelegate,
								   NSSearchFieldDelegate {
	
	func performSearch () {
		Queue.execute { [self] in
			searchQueue.perform {
				updateLiveData ()
			}
		}
	}
	
	func textDidChange (_ notification: Notification) {
		performSearch ()
	}
	
	func searchFieldDidStartSearching (_ sender: NSSearchField) {
		performSearch ()
	}
	
	//	override func controlTextDidChange (notification: NSNotification) {
	//		performSearch ()
	//	}
	
	func searchFieldDidEndSearching (_ sender: NSSearchField) {
		performSearch ()
	}
}


// MARK: - SwiftUI

/// Spreadsheet-style editor: one row per record of the chosen comp, one column per field.
struct BBAETemplatePanelView: View {
	@ObservedObject var vc: BBAETemplatePanelVC

	static let openWidth: CGFloat =		28
	static let spacing: CGFloat =		8

	static func width (for type: BBAECompField.FieldType) -> CGFloat? {
		switch type {
			case .text:								return 200
			case .longText:							return 160
			case .numericValue:						return 84
			case .image, .video, .audio, .vectorAI:	return 180
			default:								return nil
		}
	}

	var body: some View {
		VStack (spacing: 0) {
			BBAETopBar {
				Picker ("", selection: Binding (get: { vc.searchTemplate },
												set: { [weak vc] val in vc?.selectComp (val) })) {
					ForEach (vc.project.compList, id: \.id) { Text ($0.name).tag ($0.id) }
				}
				.labelsHidden ()
				.pickerStyle (.menu)
				.controlSize (.small)
				.frame (width: 200)
				HStack (spacing: 4) {
					Image (systemName: "magnifyingglass")
						.font (.system (size: 11))
						.foregroundColor (.secondary)
					UMUITextField (placeholder: "Search records",
								   value: Binding (get: { vc.searchText },
												   set: { [weak vc] val in
													   vc?.searchText = val
													   vc?.performSearch ()
												   }),
								   isClearable: true)
				}
				.frame (width: 200)
			} center: {
				EmptyView ()
			} trailing: {
				UMUICapsuleButton ("Add Record", systemImage: "plus", style: .accent, size: .small) { [weak vc] in
					guard let vc else { return }
					vc.btnaddItemPressed (vc)
				}
				.fixedSize ()
			}
			if let comp = vc.selectedComp {
				let records = vc.itemFoundList ()
				ScrollView ([.horizontal, .vertical]) {
					VStack (alignment: .leading, spacing: 0) {
						header (comp)
						BBAEHairline ()
						LazyVStack (alignment: .leading, spacing: 2) {
							ForEach (records, id: \.id) { record in
								BBAETemplatePanelRecordRow (vc: vc, record: record)
							}
						}
						.padding (.vertical, 4)
					}
					.padding (.horizontal, 10)
				}
				.id (vc.refreshId)
				.background (BBAETheme.contentBackground)
				BBAEStatusBar {
					Text ("\(records.count) records")
				} trailing: {
					Text ("Click the arrow to open a record in its own window")
				}
			} else {
				UMUIEmptyStateView (systemImage: "film.stack",
									title: "No Comps",
									message: "Add a comp template first, then edit its records here side by side.")
					.frame (maxWidth: .infinity, maxHeight: .infinity)
			}
		}
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}

	private func header (_ comp: BBAEComp) -> some View {
		HStack (spacing: Self.spacing) {
			Color.clear.frame (width: Self.openWidth, height: 1)
			ForEach (comp.fieldList, id: \.id) { field in
				if let w = Self.width (for: field.type) {
					Text (field.fieldName)
						.font (.system (size: 10, weight: .semibold))
						.foregroundColor (.secondary)
						.lineLimit (1)
						.frame (width: w, alignment: .leading)
						.help (field.fieldName)
				}
			}
		}
		.padding (.vertical, 6)
	}
}

struct BBAETemplatePanelRecordRow: View {
	let vc: BBAETemplatePanelVC
	let record: BBAERecord

	var body: some View {
		HStack (spacing: BBAETemplatePanelView.spacing) {
			UMUIIconButton ("arrow.up.left.and.arrow.down.right", help: "Open this record in its own window") { [weak vc] in
				guard let vc else { return }
				BBAERecordVC.showWindow (instance: record, project: vc.project)
			}
			.frame (width: BBAETemplatePanelView.openWidth)
			ForEach (Array (record.recordFieldValueList.enumerated ()), id: \.offset) { _, value in
				cell (value)
			}
		}
		.padding (.vertical, 2)
	}

	@ViewBuilder
	private func cell (_ value: BBAERecordFieldValue) -> some View {
		let type = value.type ()
		if let type, let w = BBAETemplatePanelView.width (for: type) {
			switch type {
				case .text:
					UMUITextField (value: Binding (get: { value.textContent ?? "" },
												   set: { [weak vc] val in
													   value.textContent = val
													   vc?.project.notifyUpdate ()
												   }),
								   labelWidth: 0)
						.frame (width: w)
				case .numericValue:
					UMUITextField (value: Binding (get: { value.valueContentString ?? "" },
												   set: { [weak vc] val in
													   value.valueContent = Double (val)
													   vc?.project.notifyUpdate ()
												   }),
								   labelWidth: 0)
						.font (.system (size: 11).monospacedDigit ())
						.frame (width: w)
				case .longText:
					Text (value.textContent ?? "")
						.font (.system (size: 10))
						.foregroundColor (.secondary)
						.lineLimit (1)
						.frame (width: w, alignment: .leading)
						.help ("Edit long text in the record window")
				default:
					BBAETemplatePanelFileCell (vc: vc, value: value, type: type)
						.frame (width: w)
			}
		}
	}
}

struct BBAETemplatePanelFileCell: View {
	let vc: BBAETemplatePanelVC
	let value: BBAERecordFieldValue
	let type: BBAECompField.FieldType
	@State private var isTargeted = false

	private var allowed: [String] {
		switch type {
			case .image:	return ["png", "jpg", "jpeg", "tif", "tiff", "psd"]
			case .video:	return ["mov", "mp4", "m4v"]
			case .audio:	return ["wav", "wave"]
			case .vectorAI:	return ["ai"]
			default:		return []
		}
	}

	var body: some View {
		HStack (spacing: 4) {
			Image (systemName: value.url == nil ? "arrow.down.doc" : "doc.fill")
				.font (.system (size: 10))
				.foregroundColor (.secondary)
			Text (value.url?.lastPathComponent ?? "Drop file")
				.font (.system (size: 10))
				.foregroundColor (value.url == nil ? .secondary : .primary)
				.lineLimit (1)
				.truncationMode (.middle)
			Spacer (minLength: 0)
		}
		.padding (.horizontal, 6)
		.frame (height: 22)
		.background (RoundedRectangle (cornerRadius: 5)
			.fill (isTargeted ? Color.accentColor.opacity (0.15) : BBAETheme.cardBackground))
		.overlay (RoundedRectangle (cornerRadius: 5)
			.stroke (isTargeted ? Color.accentColor : BBAETheme.hairline, lineWidth: 1))
		.help (value.url?.path ?? "Drop a file here")
		.onDrop (of: [.fileURL], isTargeted: $isTargeted) { providers in
			guard let provider = providers.first else { return false }
			_ = provider.loadObject (ofClass: URL.self) { url, _ in
				guard let url, allowed.contains (url.pathExtension.lowercased ()) else { return }
				DispatchQueue.main.async { [weak vc] in
					value.url = url
					vc?.project.notifyUpdate ()
				}
			}
			return true
		}
	}
}
