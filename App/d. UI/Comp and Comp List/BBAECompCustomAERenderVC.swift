//
//  BBAECompCustomAERenderVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 20/12/22.
//

import Cocoa
import UMOmniaFramework
import SwiftUI
import UMUIControls


class BBAECompCustomAERenderVC :	UMViewController {
	
	static let storyboardId = 	"BBAECompCustomAERenderVC"
	static let storyboardName =	"BBAETemplate"
	
	// MARK: - UI Elements
	@IBOutlet weak var drgArea: UMAnimDragArea!
	@IBOutlet weak var lblCustomAErender: NSTextField!
	
	// MARK: - Vars
	var project :	BBAEProject!
	var comp :		BBAEComp!
	

	func displayData () {
		guard !rootInstalled else { return }
		rootInstalled = true
		bbaeInstallRoot (BBAECompCustomAERenderView (vc: self), size: NSSize (width: 460, height: 330))
	}
	private var rootInstalled = false
	
	func setCustomProject (_ url: URL?) {
		comp.customAEProjectUrl = url
		project.save ()
	}
	
	// MARK: - View Cycle
	override func willAppear () {
		displayData ()
	}
	
	override func viewWillDisappear () {
		project.notifyUpdate ()
	}
	
	// MARK: - Show
	static func showSheet (currentController :	NSViewController,
						   project :			BBAEProject,
						   comp :				BBAEComp) {
		_ = UMWindows.sheet (Self.storyboardId,
							 Self.storyboardName,
							 currentViewController: currentController,
							 disableResize: true) { vc in
			guard let vc = vc as? Self else { return }
			vc.comp = comp
			vc.project = project
		}
	}
	

	// MARK: - Actions
	@IBAction func btnOkPressed (_ sender: Any) {
		close ()
	}
	
	@IBAction func btnClearPressed (_ sender: Any) {
		setCustomProject (nil)
	}
}


// MARK: - SwiftUI

struct BBAECompCustomAERenderView: View {
	let vc: BBAECompCustomAERenderVC
	@State private var fileName: String?

	init (vc: BBAECompCustomAERenderVC) {
		self.vc = vc
		_fileName = State (initialValue: vc.comp.customAEProjectUrl?.lastPathComponent)
	}

	var body: some View {
		VStack (spacing: 0) {
			BBAESheetHeader (icon: "doc.badge.gearshape",
							 title: "Custom AE Project",
							 subtitle: "Render \(vc.comp.name) from a different After Effects project.")
			BBAEFileDropZone (title: "Drop an After Effects project (.aep)",
							  fileName: fileName,
							  icon: "square.and.arrow.down",
							  allowedExtensions: ["aep"]) { [weak vc] url in
				vc?.setCustomProject (url)
				fileName = url.lastPathComponent
			}
			.padding (16)
			Spacer (minLength: 0)
			BBAESheetFooter (onDone: { [weak vc] in
				guard let vc else { return }
				vc.btnOkPressed (vc)
			}) {
				if fileName != nil {
					UMUICapsuleButton ("Use Project Default", style: .gray, size: .normal) { [weak vc] in
						vc?.setCustomProject (nil)
						fileName = nil
					}
				}
			}
		}
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}
}
