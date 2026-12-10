//
//  BBAERenderOutputListVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 12/09/21.
//

import Cocoa
import UMOmniaFramework
import SwiftUI
import UMUIControls

class BBAERenderOutputListVC :	UMViewController, ObservableObject {
	
	static let storyboardId = 	"BBAERenderOutputListVC"
	static let storyboardName =	"BBAESettings"
	
	enum Show {
		case render
		case ouput
	}
	
	// MARK: - UI Elements
	@IBOutlet weak var lblTitle: NSTextField!
	@IBOutlet weak var lblName: NSTextField!
	@IBOutlet weak var lblExtension: NSTextField!
	@IBOutlet weak var tblList: UMTableView!
	
	// MARK: - Vars
	var show :		Show!
	var settings =	BBAESettings.shared

	var aeTemplateList :	[BBAESettings.AETemplate] {
		show == .render
			? settings.aeRenderSettingList ?? []
			: settings.aeOutputModuleList ?? []
	}
	
	func remove (_ id :	String) {
		if show == .render {
			settings.aeRenderSettingList = settings.aeRenderSettingList?.filter { $0.id != id}
		} else {
			settings.aeOutputModuleList = settings.aeOutputModuleList?.filter { $0.id != id}
		}
		settings.save ()
	}
	
	// MARK: - Display
	@Published var refreshId = UUID ()
	private var rootInstalled = false
	
	func reload () {
		refreshId = UUID ()
	}
	
	func move (_ id: String, by delta: Int) {
		var list = aeTemplateList
		guard let i = list.firstIndex (where: { $0.id == id }) else { return }
		let j = i + delta
		guard j >= 0, j < list.count else { return }
		list.swapAt (i, j)
		if show == .render {
			settings.aeRenderSettingList = list
		} else {
			settings.aeOutputModuleList = list
		}
		settings.save ()
		reload ()
	}
	
	// MARK: - View Cycle
	override func willAppear () {
		guard !rootInstalled else { return }
		rootInstalled = true
		bbaeInstallRoot (BBAERenderOutputListView (vc: self), size: NSSize (width: 520, height: 420))
	}
	
	// MARK: - Show
	static func showSheet (currentController :	NSViewController,
						   show :				Show) {
		_ = UMWindows.sheet (Self.storyboardId,
							 Self.storyboardName,
							 currentViewController: currentController,
							 disableResize: true) { vc in
			guard let vc = vc as? Self else { return }
			vc.show = show
		}
	}
	
//	static func showWindow (uniqueId :	String?,
//							PARAM :		PARAM) {
//		if let uniqueId = uniqueId {
//			UMWindowsGroup.shared.show (id: uniqueId,
//										viewControllerId: Self.storyboardId,
//										storyboardName: Self.storyboardName,
//										bundle: nil,
//										windowTitle: "WINDOWTITLE",
//										disableResize: false) { vc in
//				guard let vc = vc as? Self else { return }
//				vc.PARAM = PARAM
//			}
//		} else {
//			_ = UMWindows.instantiateWindowAndController (viewControllerId: Self.storyboardId,
//														  storyboardName: Self.storyboardName,
//														  bundle: nil,
//														  windowTitle: "WINDOWTITLE",
//														  resizable: true) { vc in
//				guard let vc = vc as? Self else { return }
//				vc.PARAM = PARAM
//			}
//		}
//	}
	
	// MARK: - Actions
	@IBAction func btnAddPressed(_ sender: Any) {
		let newTemplate = BBAESettings.AETemplate (title: "Untitled",
												   fileExtension: "mov")
		if show == .render {
			settings.aeRenderSettingList!.append (newTemplate)
		} else {
			settings.aeOutputModuleList!.append (newTemplate)
		}
		settings.save ()
		reload ()
	}
	
	@IBAction func btnOkPressed (_ sender: Any) {
		close ()
	}
}



// MARK: - SwiftUI

struct BBAERenderOutputListView: View {
	@ObservedObject var vc: BBAERenderOutputListVC

	private var isRender: Bool { vc.show == .render }

	var body: some View {
		let list = vc.aeTemplateList
		VStack (spacing: 0) {
			BBAESheetHeader (icon: isRender ? "slider.horizontal.3" : "film",
							 title: isRender ? "Render Settings" : "Output Modules",
							 subtitle: "Names must match the templates defined in After Effects exactly.")
			HStack (spacing: 8) {
				Text (isRender ? "Setting Name" : "Module Name")
					.frame (maxWidth: .infinity, alignment: .leading)
				if !isRender {
					Text ("Extension").frame (width: 80, alignment: .leading)
				}
				Color.clear.frame (width: 74, height: 1)
			}
			.font (.system (size: 10, weight: .semibold))
			.foregroundColor (.secondary)
			.padding (.horizontal, 22)
			.padding (.top, 10)
			.padding (.bottom, 4)
			if list.isEmpty {
				UMUIEmptyStateView (systemImage: isRender ? "slider.horizontal.3" : "film",
									title: isRender ? "No Render Settings" : "No Output Modules",
									message: "Add the names you use in After Effects.",
									actionTitle: "Add") { [weak vc] in
					guard let vc else { return }
					vc.btnAddPressed (vc)
				}
				.frame (maxWidth: .infinity, maxHeight: .infinity)
			} else {
				ScrollView {
					LazyVStack (spacing: 4) {
						ForEach (Array (list.enumerated ()), id: \.element.id) { index, item in
							BBAEOutputModuleRow (vc: vc, item: item, isFirst: index == 0, isLast: index == list.count - 1)
						}
					}
					.padding (.horizontal, 12)
					.padding (.bottom, 8)
				}
				.id (vc.refreshId)
			}
			BBAESheetFooter (onDone: { [weak vc] in
				guard let vc else { return }
				vc.btnOkPressed (vc)
			}) {
				UMUICapsuleButton ("Add", systemImage: "plus", style: .gray, size: .normal) { [weak vc] in
					guard let vc else { return }
					vc.btnAddPressed (vc)
				}
			}
		}
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}
}

struct BBAEOutputModuleRow: View {
	let vc: BBAERenderOutputListVC
	let item: BBAESettings.AETemplate
	let isFirst: Bool
	let isLast: Bool
	@State private var title: String
	@State private var ext: String

	init (vc: BBAERenderOutputListVC, item: BBAESettings.AETemplate, isFirst: Bool, isLast: Bool) {
		self.vc = vc
		self.item = item
		self.isFirst = isFirst
		self.isLast = isLast
		_title = State (initialValue: item.title)
		_ext = State (initialValue: item.fileExtension ?? "")
	}

	var body: some View {
		HStack (spacing: 8) {
			UMUITextField (placeholder: "Name in After Effects",
						   value: Binding (get: { title },
										   set: { val in
											   title = val
											   item.title = val
											   BBAESettings.shared.save ()
										   }),
						   labelWidth: 0)
			if vc.show == .ouput {
				UMUITextField (placeholder: "mov",
							   value: Binding (get: { ext },
											   set: { val in
												   ext = val
												   item.fileExtension = val
												   BBAESettings.shared.save ()
											   }),
							   labelWidth: 0)
					.frame (width: 80)
			}
			HStack (spacing: 2) {
				UMUIIconButton ("chevron.up", help: "Move up") { [weak vc] in
					vc?.move (item.id, by: -1)
				}
				.disabled (isFirst)
				UMUIIconButton ("chevron.down", help: "Move down") { [weak vc] in
					vc?.move (item.id, by: 1)
				}
				.disabled (isLast)
				UMUIIconButton ("trash", help: "Remove") { [weak vc] in
					vc?.remove (item.id)
					vc?.reload ()
				}
			}
			.frame (width: 74, alignment: .trailing)
		}
		.padding (.horizontal, 10)
		.padding (.vertical, 5)
		.background (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).fill (BBAETheme.cardBackground))
	}
}
