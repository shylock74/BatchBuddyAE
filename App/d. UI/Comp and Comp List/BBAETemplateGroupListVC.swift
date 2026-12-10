//
//  BBAETemplateGroupListVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 09/09/2021.
//

import Cocoa
import UMOmniaFramework
import SwiftUI
import UMUIControls

class BBAETemplateGroupListVC :	UMViewController, ObservableObject,
								BBAETemplateGroupCellDelegate {

	static let storyboardId = 	"BBAETemplateGroupListVC"
	static let storyboardName =	"BBAETemplate"
	
	// MARK: - UI Elements
	@IBOutlet weak var fldName: UMTextField!
	@IBOutlet weak var tblList: UMTableView!
	
	// MARK: - Vars
	var project :	BBAEProject!
	var comp :		BBAEComp!
	
	// MARK: - Display
	@Published var refreshId = UUID ()
	private var rootInstalled = false
	
	func displayData () {
		guard !rootInstalled else { return }
		rootInstalled = true
		bbaeInstallRoot (BBAETemplateGroupListView (vc: self), size: NSSize (width: 620, height: 440))
	}
	
	func reload () {
		refreshId = UUID ()
		project.notifyUpdate ()
	}
	
	func openSettings (_ group: BBAECompGroup) {
		BBAECompSettingsVC.showSheet (currentController: self,
									  template: group.tempComp,
									  project: project) { [weak self] newTempComp in
			group.update (withTempComp: newTempComp)
			self?.reload ()
		}
	}
	
	// MARK: - View Cycle
	override func willAppear () {
		displayData ()
	}
	
	// MARK: - Show
	static func showSheet (currentController :	NSViewController,
						   project :			BBAEProject,
						   template :			BBAEComp) {
		_ = UMWindows.sheet (Self.storyboardId,
							 Self.storyboardName,
							 currentViewController: currentController,
							 disableResize: true) { vc in
			guard let vc = vc as? Self else { return }
			vc.project = project
			vc.comp = template
		}
	}
	
	// MARK: - Actions
	@IBAction func btnAddGroupPressed(_ sender: Any) {
		let newGroup = BBAECompGroup (name: "", shortName: "")
		comp.compGroupList!.append (newGroup)
		reload ()
	}
	
	@IBAction func btnOkPressed (_ sender: Any) {
//		ACTION
		close ()
	}
	
	// cell delegate
	func duplicateTemplateGroup (_ templateGroup :	BBAECompGroup) {
		let newGroup = templateGroup.duplicate ()
		comp.compGroupList!.append (newGroup)
		reload ()
	}
	
	func updateTemplateGroup () {
//		let newGroup = BBAETemplateGroup (name: "", shortName: "")
//		template.templateGroupList!.append (newGroup)
	}
	
	func removeTemplateGroup (_ id: String) {
		comp.compGroupList!.removeAll { $0.id == id }
		reload ()
	}
	
	
//	@IBAction func btnCancelPressed(_ sender: Any) {
//		close ()
//	}
}


// MARK: - SwiftUI

struct BBAETemplateGroupListView: View {
	@ObservedObject var vc: BBAETemplateGroupListVC

	var body: some View {
		VStack (spacing: 0) {
			BBAESheetHeader (icon: "square.stack.3d.up",
							 title: "Comp Group",
							 subtitle: "Each active entry renders the record once, with its own render settings.")
			VStack (alignment: .leading, spacing: 8) {
				UMUILabeledRow ("Group Name", labelWidth: BBAETheme.sheetLabelWidth) {
					UMUITextField (placeholder: "Group name",
								   value: Binding (get: { vc.comp.name },
												   set: { [weak vc] val in
													   vc?.comp.name = val
													   vc?.project.notifyUpdate ()
												   }),
								   labelWidth: 0)
				}
				HStack (spacing: 8) {
					Text ("Active").frame (width: 44, alignment: .leading)
					Text ("Name").frame (maxWidth: .infinity, alignment: .leading)
					Text ("Short Name").frame (width: 120, alignment: .leading)
					Color.clear.frame (width: 80, height: 1)
				}
				.font (.system (size: 10, weight: .semibold))
				.foregroundColor (.secondary)
				.padding (.horizontal, 10)
				.padding (.top, 6)
				let groups = vc.comp.compGroupList ?? []
				if groups.isEmpty {
					UMUIEmptyStateView (systemImage: "square.stack.3d.up",
										title: "No Comps in Group",
										message: "Add an entry for each version you want to render.",
										actionTitle: "Add Entry") { [weak vc] in
						guard let vc else { return }
						vc.btnAddGroupPressed (vc)
					}
					.frame (maxWidth: .infinity, maxHeight: .infinity)
				} else {
					ScrollView {
						LazyVStack (spacing: 4) {
							ForEach (groups, id: \.id) { group in
								BBAETemplateGroupRow (vc: vc, group: group)
							}
						}
					}
					.id (vc.refreshId)
				}
			}
			.padding (16)
			BBAESheetFooter (onDone: { [weak vc] in
				guard let vc else { return }
				vc.btnOkPressed (vc)
			}) {
				UMUICapsuleButton ("Add Entry", systemImage: "plus", style: .gray, size: .normal) { [weak vc] in
					guard let vc else { return }
					vc.btnAddGroupPressed (vc)
				}
			}
		}
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}
}

struct BBAETemplateGroupRow: View {
	let vc: BBAETemplateGroupListVC
	let group: BBAECompGroup
	@State private var active: Bool
	@State private var name: String
	@State private var shortName: String

	init (vc: BBAETemplateGroupListVC, group: BBAECompGroup) {
		self.vc = vc
		self.group = group
		_active = State (initialValue: group.active)
		_name = State (initialValue: group.name)
		_shortName = State (initialValue: group.shortName)
	}

	var body: some View {
		HStack (spacing: 8) {
			UMUIMiniSwitch ("", isOn: Binding (get: { active },
												set: { [weak vc] val in
													active = val
													group.active = val
													vc?.project.notifyUpdate ()
												}))
				.fixedSize ()
				.frame (width: 44, alignment: .leading)
			UMUITextField (placeholder: "Name",
						   value: Binding (get: { name },
										   set: { [weak vc] val in
											   name = val
											   group.name = val
											   vc?.project.notifyUpdate ()
										   }),
						   labelWidth: 0)
			UMUITextField (placeholder: "Short",
						   value: Binding (get: { shortName },
										   set: { [weak vc] val in
											   shortName = val
											   group.shortName = val
											   vc?.project.notifyUpdate ()
										   }),
						   labelWidth: 0)
				.frame (width: 120)
			HStack (spacing: 2) {
				UMUIIconButton ("gearshape", help: "Render settings for this entry") { [weak vc] in
					vc?.openSettings (group)
				}
				UMUIIconButton ("plus.square.on.square", help: "Duplicate entry") { [weak vc] in
					vc?.duplicateTemplateGroup (group)
				}
				UMUIIconButton ("trash", help: "Remove entry") { [weak vc] in
					vc?.removeTemplateGroup (group.id)
				}
			}
			.frame (width: 80, alignment: .trailing)
		}
		.padding (.horizontal, 10)
		.padding (.vertical, 6)
		.background (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).fill (BBAETheme.cardBackground))
		.opacity (active ? 1 : 0.6)
	}
}
