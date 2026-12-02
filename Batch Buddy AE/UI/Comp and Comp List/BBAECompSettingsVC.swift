//
//  BBAETemplateSettingsVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 10/05/2021.
//

import Cocoa
import UMOmniaFramework
import SwiftUI
import UMUIControls

class BBAECompSettingsVC :	UMViewController {
	
	static let storyboardId = 	"BBAECompSettingsVC"
	static let storyboardName =	"BBAETemplate"
	
	// MARK: - UI Elements
	@IBOutlet weak var lblTemplateSettings: NSTextField!
	@IBOutlet weak var popRenderSettings: UMPopUpButton!
	@IBOutlet weak var popOutputModule: UMPopUpButton!
	@IBOutlet weak var chkRenderSingleFrame: UMCheckButton!
	@IBOutlet weak var fldFrameToRender: UMTextField!
	
	// MARK: - Vars
	var comp :				BBAEComp!
	var project :			BBAEProject!
	var settings =			BBAESettings.shared
	var atCloseCallback :	((BBAEComp) -> ())?
	
	// MARK: - Display
//	func setupRenderSettings () {
//		popRenderSettings.clear ()
//		popRenderSettings.addItem (title: "Not Set", value: "*")
//		popRenderSettings.addSeparator ()
//		settings.aeRenderSettingList?.forEach {
//			popRenderSettings.addItem (title: $0.title, value: $0.id)
//		}
//		popRenderSettings.setValueAsString (value: template.defaultRenderSettingId ?? "*")
//		popRenderSettings.userSelectedCallback = { [self] value in
//			guard let valueS = value as? String else { return }
//			template.defaultRenderSettingId = valueS
//		}
	//	}
	private let kNotSet =	"Not Set (will use AE Default)"

	func setupRenderSettings () {
	popRenderSettings.clear ()
	settings.aeRenderSettingList!.forEach {
	popRenderSettings.addItem (title: $0.title, value: $0.title)
	}
	popRenderSettings.addSeparator ()
	popRenderSettings.addItem (title: kNotSet, value: kNotSet)
	popRenderSettings.setValueAsString (value: comp.defaultRenderSettingId ?? kNotSet)
	popRenderSettings.userSelectedCallback = { [self] value in
	guard let valueS = value as? String else { return }
		comp.defaultRenderSettingId = valueS
		project.save ()
		settings.save ()
	}
}
	

	func setupOutputModule () {
		popOutputModule.clear ()
		settings.aeOutputModuleList!.forEach {
			popOutputModule.addItem (title: $0.title, value: $0.id)
		}
		popOutputModule.addSeparator ()
		popOutputModule.addItem (title: kNotSet, value: "*")
		popOutputModule.setValueAsString (value: comp.defaultOutputModuleId ?? "*")
		popOutputModule.userSelectedCallback = { [self] value in
			guard let valueS = value as? String else { return }
			comp.defaultOutputModuleId = valueS
			project.save ()
			settings.save ()
		}
	}
	
	func setupRenderSingleFrame () {
		chkRenderSingleFrame.setup (initialValue: comp.renderSingleFrame ?? false) {
			self.comp.renderSingleFrame = $0
		}
		fldFrameToRender.setup (defaultValue: String (comp.frameToRender ?? 0)) {
			self.comp.frameToRender = Int ($0)
		}
	}
	
	func displayData () {
		guard !rootInstalled else { return }
		rootInstalled = true
		bbaeInstallRoot (BBAECompSettingsView (vc: self), size: NSSize (width: 520, height: 300))
	}
	private var rootInstalled = false
	
	var renderSettingTitles: [String] { settings.aeRenderSettingList?.map { $0.title } ?? [] }
	var notSetTitle: String { kNotSet }
	
	// MARK: - View Cycle
	override func willAppear () {
		displayData ()
	}
	
	override func loaded () {
	}
	
	override func willDisppear () {
		atCloseCallback? (comp)
	}
	
	// MARK: - Show
	static func showSheet (currentController :	NSViewController,
						   template :			BBAEComp,
						   project :			BBAEProject,
						   atCloseCallback :	((BBAEComp) -> ())? = nil) {
		_ = UMWindows.sheet (Self.storyboardId,
							 Self.storyboardName,
							 currentViewController: currentController,
							 disableResize: true) { vc in
			guard let vc = vc as? Self else { return }
			vc.comp = template
			vc.project = project
			vc.atCloseCallback = atCloseCallback
		}
	}
	
	//	static func showWindow (template :	BBAETemplate) {
	//		//		if let uniqueId = uniqueId {
	//		UMWindowsGroup.shared.show (id: template.id,
	//									viewControllerId: Self.storyboardId,
	//									storyboardName: Self.storyboardName,
	//									bubdle: nil,
	//									windowTitle: "WINDOW TITLE",
	//									disableResize: false) { vc in
	//			guard let vc = vc as? Self else { return }
	//			vc.PARAM = PARAM
	//		}
	//		} else {
	//			_ = UMWindows.instantiateWindowAndController (viewControllerId: Self.storyboardId,
	//														  storyboardName: Self.storyboardName,
	//														  bundle: nil,
	//														  windowTitle: "WINDOW TITLE",
	//														  resizable: true) { vc in
	//				guard let vc = vc as? Self else { return }
	//				vc.PARAM = PARAM
	//			}
	//		}
	//}
	
	// MARK: - Actions
	@IBAction func btnOkPressed (_ sender: Any) {
		project.save ()
		close ()
	}
	
	//	@IBAction func btnCancelPressed(_ sender: Any) {
	//		close ()
	//	}
}


// MARK: - SwiftUI

struct BBAECompSettingsView: View {
	let vc: BBAECompSettingsVC
	@State private var renderSetting: String
	@State private var outputModule: String
	@State private var singleFrame: Bool
	@State private var frame: String

	private let labelWidth = BBAETheme.sheetLabelWidth

	init (vc: BBAECompSettingsVC) {
		self.vc = vc
		_renderSetting = State (initialValue: vc.comp.defaultRenderSettingId ?? vc.notSetTitle)
		_outputModule = State (initialValue: vc.comp.defaultOutputModuleId ?? "*")
		_singleFrame = State (initialValue: vc.comp.renderSingleFrame ?? false)
		_frame = State (initialValue: String (vc.comp.frameToRender ?? 0))
	}

	var body: some View {
		VStack (spacing: 0) {
			BBAESheetHeader (icon: "gearshape", title: "Comp Settings", subtitle: vc.comp.name)
			VStack (alignment: .leading, spacing: 8) {
				UMUILabeledRow ("Render Settings", labelWidth: labelWidth) {
					Picker ("", selection: Binding (get: { renderSetting },
													set: { [weak vc] val in
														renderSetting = val
														vc?.comp.defaultRenderSettingId = val
														vc?.project.save ()
														vc?.settings.save ()
													})) {
						ForEach (vc.renderSettingTitles, id: \.self) { Text ($0).tag ($0) }
						Divider ()
						Text (vc.notSetTitle).tag (vc.notSetTitle)
					}
					.labelsHidden ().pickerStyle (.menu).controlSize (.small)
				}
				UMUILabeledRow ("Output Module", labelWidth: labelWidth) {
					Picker ("", selection: Binding (get: { outputModule },
													set: { [weak vc] val in
														outputModule = val
														vc?.comp.defaultOutputModuleId = val
														vc?.project.save ()
														vc?.settings.save ()
													})) {
						ForEach (vc.settings.aeOutputModuleList ?? [], id: \.id) { Text ($0.title).tag ($0.id) }
						Divider ()
						Text (vc.notSetTitle).tag ("*")
					}
					.labelsHidden ().pickerStyle (.menu).controlSize (.small)
				}
				UMUILabeledRow ("Single Frame", labelWidth: labelWidth) {
					HStack (spacing: 8) {
						UMUIMiniSwitch ("", isOn: Binding (get: { singleFrame },
															set: { [weak vc] val in
																singleFrame = val
																vc?.comp.renderSingleFrame = val
															}))
							.fixedSize ()
						if singleFrame {
							Text ("Frame")
								.font (.system (size: 11))
								.foregroundColor (.secondary)
							UMUITextField (placeholder: "0",
										   value: Binding (get: { frame },
														   set: { [weak vc] val in
															   frame = val
															   vc?.comp.frameToRender = Int (val)
														   }),
										   labelWidth: 0)
								.font (.system (size: 11).monospacedDigit ())
								.frame (width: 80)
						}
						Spacer ()
						UMUIPopoverInfo ("Single Frame", icon: "photo", text: "Render only one frame of the comp, as a still image.")
					}
				}
			}
			.padding (16)
			Spacer (minLength: 0)
			BBAESheetFooter (onDone: { [weak vc] in
				guard let vc else { return }
				vc.btnOkPressed (vc)
			})
		}
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}
}
