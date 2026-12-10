//
//  BBAEProjectTemplateListVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 14/04/2021.
//

import Cocoa
import UMOmniaFramework
import SwiftUI
import UMUIControls

class BBAEProjectTemplateListVC :	UMViewController, ObservableObject {
	
	static let storyboardId = 	"BBAEProjectTemplateListVC"
	
	// MARK: - UI Elements
	@IBOutlet weak var tblList: NSTableView?
	
	// MARK: - Vars
	var bbaeProject :	BBAEProject?
	
	private let vcObserverId = UMId.newId(useCounter: false)
	
	// MARK: - View Cycle
	override func loaded () {
		let rootView = BBAEProjectTemplateListView(vc: self)
		let hostingView = NSHostingView(rootView: rootView)
		hostingView.translatesAutoresizingMaskIntoConstraints = false
		
		self.view.subviews.forEach { $0.removeFromSuperview() }
		self.view.addSubview(hostingView)
		
		NSLayoutConstraint.activate([
			hostingView.topAnchor.constraint(equalTo: self.view.topAnchor),
			hostingView.bottomAnchor.constraint(equalTo: self.view.bottomAnchor),
			hostingView.leadingAnchor.constraint(equalTo: self.view.leadingAnchor),
			hostingView.trailingAnchor.constraint(equalTo: self.view.trailingAnchor)
		])
		
		setupObservers()
	}
	
	override func willAppear () {
		NotificationCenter.default.post(name: NSNotification.Name("BBAEProjectTemplatesChanged"), object: nil)
	}
	
	func setupObservers() {
		guard let project = bbaeProject else { return }
		let projectKey = "media.ulti.bbae.projectUpdate.\(project.id)"
		UMDispatch.observe(key: projectKey, myId: vcObserverId) { [weak self] in
			XMain.execute {
				NotificationCenter.default.post(name: NSNotification.Name("BBAEProjectTemplatesChanged"), object: nil)
			}
		}
	}
	
	// MARK: - Show
	static func showSheet (currentController :	NSViewController,
						   bbaeProject :	BBAEProject) {
		_ = UMWindows.sheet (Self.storyboardId,
							 currentViewController: currentController,
							 disableResize: true) { vc in
			guard let vc = vc as? Self else { return }
			vc.bbaeProject = bbaeProject
		}
	}
	
	// MARK: - Actions
	func addTemplate () {
		bbaeProject?.compList.append (BBAEComp (name: ""))
		bbaeProject?.notifyUpdate ()
		NotificationCenter.default.post(name: NSNotification.Name("BBAEProjectTemplatesChanged"), object: nil)
	}
	
	func removeTemplate (bbaeTemplate: BBAEComp) {
		bbaeProject!.compList = bbaeProject!.compList.filter { $0.id != bbaeTemplate.id }
		bbaeProject!.save ()
		bbaeProject!.notifyUpdate ()
		NotificationCenter.default.post(name: NSNotification.Name("BBAEProjectTemplatesChanged"), object: nil)
	}
	
	func updateTemplate (bbaeTemplate: BBAEComp) {
		bbaeProject!.save ()
		bbaeProject!.notifyUpdate ()
		NotificationCenter.default.post(name: NSNotification.Name("BBAEProjectTemplatesChanged"), object: nil)
	}
	
	func duplicateTemplate (bbaeTemplate: BBAEComp) {
		bbaeProject?.duplicateTemplate (bbaeTemplate)
		bbaeProject?.save ()
		bbaeProject?.notifyUpdate ()
		NotificationCenter.default.post(name: NSNotification.Name("BBAEProjectTemplatesChanged"), object: nil)
	}
}

// MARK: - SwiftUI Views

struct BBAEProjectTemplateListView: View {
	@ObservedObject var vc: BBAEProjectTemplateListVC
	
	@State private var templates: [BBAEComp] = []
	
	var body: some View {
		VStack(spacing: 0) {
			BBAESheetHeader(icon: "film.stack",
							title: "Project Comps",
							subtitle: "Names, short names and default colors of the comps in this project.")
			if templates.isEmpty {
				UMUIEmptyStateView(systemImage: "film.stack",
								   title: "No Comps",
								   message: "Add a comp to start mapping your After Effects project.",
								   actionTitle: "Add Comp") { [weak vc] in
					vc?.addTemplate()
				}
				.frame(maxWidth: .infinity, maxHeight: .infinity)
			} else {
				ScrollView {
					LazyVStack(spacing: 6) {
						ForEach(templates, id: \.id) { comp in
							TemplateRowView(comp: comp, vc: vc)
						}
					}
					.padding(12)
				}
				.background(BBAETheme.contentBackground)
			}
			BBAESheetFooter(onDone: { [weak vc] in
				vc?.close()
			}) {
				UMUICapsuleButton("Add Comp", systemImage: "plus", style: .gray, size: .normal) { [weak vc] in
					vc?.addTemplate()
				}
			}
		}
		.frame(minWidth: 560, minHeight: 380)
		.background(BBAETheme.windowBackground)
		.tint(.accentColor)
		.onAppear {
			refreshTemplates()
		}
		.onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("BBAEProjectTemplatesChanged"))) { _ in
			refreshTemplates()
		}
	}
	
	private func refreshTemplates() {
		templates = vc.bbaeProject?.compList ?? []
	}
}

struct TemplateRowView: View {
	let comp: BBAEComp
	let vc: BBAEProjectTemplateListVC
	
	@State private var name: String
	@State private var shortName: String
	@State private var defaultColorId: String
	
	init(comp: BBAEComp, vc: BBAEProjectTemplateListVC) {
		self.comp = comp
		self.vc = vc
		_name = State(initialValue: comp.name)
		_shortName = State(initialValue: comp.shortName)
		_defaultColorId = State(initialValue: comp.defaultColorId ?? "*")
	}
	
	var body: some View {
		VStack(alignment: .leading, spacing: 6) {
			UMUILabeledRow("Name", labelWidth: 96) {
				HStack(spacing: 6) {
					UMUITextField(placeholder: "Comp name",
								  value: Binding(get: { name },
												 set: { [weak vc] val in
													 name = val
													 comp.name = val
													 vc?.updateTemplate(bbaeTemplate: comp)
												 }),
								  labelWidth: 0)
					UMUIIconButton("plus.square.on.square", help: "Duplicate comp") { [weak vc] in
						vc?.duplicateTemplate(bbaeTemplate: comp)
					}
					UMUIIconButton("trash", help: "Remove comp") { [weak vc] in
						vc?.removeTemplate(bbaeTemplate: comp)
					}
				}
			}
			UMUILabeledRow("Short Name", labelWidth: 96) {
				UMUITextField(placeholder: "Used in file names",
							  value: Binding(get: { shortName },
											 set: { [weak vc] val in
												 shortName = val
												 comp.setShortName(val)
												 vc?.updateTemplate(bbaeTemplate: comp)
											 }),
							  labelWidth: 0)
			}
			UMUILabeledRow("Default Color", labelWidth: 96) {
				Picker("", selection: Binding(
					get: { defaultColorId },
					set: { [weak vc] val in
						defaultColorId = val
						comp.defaultColorId = val == "*" ? nil : val
						vc?.updateTemplate(bbaeTemplate: comp)
					})) {
					Text("Not Set").tag("*")
					if let project = vc.bbaeProject {
						Divider()
						ForEach(project.colorList, id: \.id) { colorItem in
							Text(colorItem.name).tag(colorItem.id)
						}
					}
				}
				.labelsHidden()
				.pickerStyle(.menu)
				.controlSize(.small)
				.frame(maxWidth: 200, alignment: .leading)
			}
		}
		.padding(10)
		.background(RoundedRectangle(cornerRadius: BBAETheme.cardRadius).fill(BBAETheme.cardBackground))
	}
}
