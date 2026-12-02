//
//  AERenderSearcherVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 03/12/21.
//

import Cocoa
import UMOmniaFramework
import SwiftUI
import UMUIControls

class AERenderSearcherVC :	UMViewController, UMTableCellDelegate, ObservableObject {
	
	static let storyboardId = 	"AERenderSearcherVC"
	static let storyboardName =	"AERenderSearcherVC"
	
	static let kNotification =	"media.ulti.bbae.AERenderSearcherVC.done"
	
	// MARK: - UI Elements
	@IBOutlet weak var tabAERenderList: UMTableView!
	@IBOutlet weak var drgAERender: UMDragArea!
	@IBOutlet weak var lblAERender: NSTextField!
	
	// MARK: - Vars
	@Published var eligibleUrls =	[URL] ()
	@Published var selectedRow :	Int?
	@Published var currentPath :	String = BBAESettings.shared.aeRenderEngineUrl?.path ?? ""
	@Published var hasSearched =	false
	private var rootInstalled =		false
	
	func select (_ index: Int) {
		selectedRow = index
		BBAESettings.shared.aeRenderEngineUrl = eligibleUrls [index]
		currentPath = eligibleUrls [index].path
	}
	
	/// A dropped or chosen aerender joins the list and becomes the selection.
	func useDropped (_ url: URL) {
		guard url.name.lowercased () == "aerender" else {
			UMAlert.ok (message: "Not aerender", informativeText: "Choose the aerender binary inside the After Effects folder.")
			return
		}
		if !eligibleUrls.contains (url) { eligibleUrls.append (url) }
		if let i = eligibleUrls.firstIndex (of: url) { select (i) }
	}
	
	func umTableCellRemove (id: String) {
	}
	
	// MARK: - View Cycle
	override func willAppear () {
		guard !rootInstalled else { return }
		rootInstalled = true
		bbaeInstallRoot (AERenderSearcherView (vc: self))
	}
	
	// MARK: - Show
	static func showWindow () {
		UMWindowsGroup.shared.show (id: "media.ulti.bbae.AERenderSearcherVC",
									viewControllerId: Self.storyboardId,
									storyboardName: Self.storyboardName,
									bundle: nil,
									windowTitle: "Find aerender",
									disableResize: false,
									minWidth: 520,
									maxWidth: 1000,
									minHeight: 440) { vc in
		}
	}

	
	// MARK: - Actions
	@IBAction func btnSearchPressed(_ sender: Any) {
		UMProgressVC_Type0S.show (currentController: self,
								  imgProgressPrefix: nil,
								  status: "Searching for AERender Executables")
		Queue.execute { [self] in
			eligibleUrls = UMAERender.getEligibleAERenderUrlList () { count in
				UMProgressVC_Type0S.setSubStatus ("\(count) Files Scanned so far...")
			}
			UMProgressVC_Type0S.hide ()
			XMain.execute { [weak self] in
				guard let self else { return }
				hasSearched = true
				if let url = BBAESettings.shared.aeRenderEngineUrl {
					selectedRow = eligibleUrls.firstIndex (of: url)
				}
			}
		}
	}
	
	
	@IBAction func btnOkPressed (_ sender: Any) {
		guard let selectedRow = selectedRow else {
			UMAlert.ok (message: "Warning",
						informativeText: "No AERender Selected")
			return
		}
		BBAESettings.shared.aeRenderEngineUrl = eligibleUrls [selectedRow]
		UMNotify.notify (keyword: AERenderSearcherVC.kNotification)
		close ()
	}
	
	@IBAction func btnCancelPressed (_ sender: Any) {
		close ()
	}
}


// MARK: - SwiftUI

struct AERenderSearcherView: View {
	@ObservedObject var vc: AERenderSearcherVC

	var body: some View {
		VStack (spacing: 0) {
			BBAESheetHeader (icon: "magnifyingglass",
							 title: "Find aerender",
							 subtitle: "aerender is the command-line renderer installed with After Effects.")
			VStack (alignment: .leading, spacing: 10) {
				UMUIInspectorRow ("Current",
								  value: vc.currentPath.isEmpty ? "Not set" : vc.currentPath,
								  isMonospaced: true,
								  labelWidth: 80)
				HStack (spacing: 10) {
					BBAEFileDropZone (title: "Drop aerender here",
									  fileName: nil,
									  icon: "terminal",
									  allowedExtensions: []) { [weak vc] url in
						vc?.useDropped (url)
					}
					.frame (height: 100)
					VStack (spacing: 6) {
						UMUICapsuleButton ("Search This Mac", systemImage: "magnifyingglass", style: .accent, size: .normal) { [weak vc] in
							guard let vc else { return }
							vc.btnSearchPressed (vc)
						}
						.fixedSize ()
						Text ("Scans the Applications folder")
							.font (.system (size: 10))
							.foregroundColor (.secondary)
					}
				}
				UMUISubheading ("Found")
				if vc.eligibleUrls.isEmpty {
					Text (vc.hasSearched ? "No aerender found. Drop it above instead." : "Search, or drop the aerender binary above.")
						.font (.system (size: 11))
						.foregroundColor (.secondary)
						.frame (maxWidth: .infinity, minHeight: 60)
				} else {
					ScrollView {
						LazyVStack (spacing: 2) {
							ForEach (Array (vc.eligibleUrls.enumerated ()), id: \.element) { index, url in
								UMUIListRow (title: url.parentName,
											 subtitle: url.path,
											 systemImage: index == vc.selectedRow ? "checkmark.circle.fill" : "circle",
											 selectionStyle: .solid,
											 isSelected: index == vc.selectedRow,
											 action: { [weak vc] in vc?.select (index) }) {
									EmptyView ()
								}
							}
						}
					}
				}
				Spacer (minLength: 0)
			}
			.padding (16)
			BBAESheetFooter (doneTitle: "Use Selected",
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
