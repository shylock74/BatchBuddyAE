//
//  BBAERecordRowView.swift
//  Batch Buddy AE
//
//  Record row for the project list, plus the pieces shared with the inspector:
//  record actions, comp picker and the field list.
//

import SwiftUI
import UMOmniaFramework
import UMUIControls
import UniformTypeIdentifiers
import UMMovie

// MARK: - Actions (shared by list row, context menu and inspector)

enum BBAERecordActions {

	static func render (_ record: BBAERecord, project: BBAEProject, vc: BBAEProjectVC) {
		guard !BBAERenderingVC.model.isActive else {
			UMAlert.ok (message: "Render in progress", informativeText: "Wait for the current render to finish.")
			return
		}
		guard project.aepFilePresent () else {
			UMAlert.ok (message: "Alert", informativeText: "After Effects file (AEP) missing.")
			return
		}
		guard let comp = project.getComp (withId: record.compId) else {
			UMAlert.ok (message: "Alert", informativeText: "No Comp with this Id")
			return
		}
		guard BBAESettings.shared.aeRenderExists () else {
			UMAlert.ok (message: "Alert", informativeText: "AERender not present.")
			return
		}
		BBAERenderingVC.showSheet (currentController: vc)
		Queue.execute { [weak vc] in
			guard License.licenseValidated else {
				XMain.execute { BBAERenderingVC.hide () }
				XMain.execute (after: 0.5) {
					UMAlert.ok (message: "Warning", informativeText: "Unlicensed.")
				}
				return
			}
			project.renderedCount = 0
			if comp.isGroup == true {
				project.toBeRenderedCount = comp.compGroupList?.filter { $0.active }.count ?? 0
			} else {
				project.toBeRenderedCount = 1
			}
			BBAERenderingVC.setTotalCount (project.toBeRenderedCount)

			record.status = .rendering
			project.notifyUpdate ()
			project.renderRecord (record) { success, error in
				XMain.execute { BBAERenderingVC.hide () }
				record.status = success ? .rendered : .toBeRendered
				XMain.execute { vc?.updateLiveData () }
				if !success {
					XMain.execute (after: 0.5) {
						UMAlert.ok (message: "After Effects Render Error", informativeText: error)
					}
				}
			}
		}
	}

	static func saveToDisk (_ record: BBAERecord, project: BBAEProject, vc: BBAEProjectVC) {
		guard let comp = project.getComp (withId: record.compId) else { return }
		UMProgressVC_Type0.show (currentController: vc,
								 imgProgressPrefix: "BBAE_Progress_",
								 status: "Saving Data...")
		Queue.execute {
			record.prepareFiles (inProject: project, comp: comp)
			UMProgressVC_Type0.hide ()
		}
	}

	static func revealInFinder (_ record: BBAERecord, project: BBAEProject) {
		let renderFileUrl = project.renderFileUrl (record, templateGroup: nil, fileExtension: "")
		fu_showInFinder (renderFileUrl.parent)
	}

	static func openTemplate (_ record: BBAERecord, project: BBAEProject) {
		BBAETemplateListVC.showWindow (bbaeProject: project,
									   selectedTemplateId: record.compId)
	}

	static func setStatus (_ records: [BBAERecord], _ status: BBAERecord.Status, vc: BBAEProjectVC) {
		records.forEach { $0.status = status }
		vc.project.save ()
		vc.project.notifyUpdate ()
		vc.updateLiveData ()
	}

	static func outputModule (record: BBAERecord, project: BBAEProject) -> String {
		guard let template = project.getComp (withId: record.compId) else { return "" }
		if template.isGroup == true {
			let t = template.compGroupList?.count ?? 0
			let nActive = template.compGroupList?.filter { $0.active }.count ?? 0
			return "Group, \(nActive) of \(t) active"
		}
		return template.outputModule () ?? ""
	}

	static func subtitle (record: BBAERecord, project: BBAEProject) -> String {
		let compName = project.getComp (withId: record.compId)?.name ?? "No comp"
		return BBAETheme.facts ([compName, outputModule (record: record, project: project)])
	}
}

// MARK: - Status dot

struct BBAERecordStatusDot: View {
	let status: BBAERecord.Status
	@State private var isPulsing = false

	var body: some View {
		Circle ()
			.fill (status.dotColor)
			.frame (width: 8, height: 8)
			.opacity (status == .rendering && isPulsing ? 0.4 : 1)
			.onAppear { updatePulse (status) }
			.onChange (of: status) { updatePulse ($0) }
	}

	private func updatePulse (_ status: BBAERecord.Status) {
		if status == .rendering {
			withAnimation (.easeInOut (duration: 0.8).repeatForever (autoreverses: true)) { isPulsing = true }
		} else {
			withAnimation { isPulsing = false }
		}
	}
}

// MARK: - Comp picker

/// Native menu picker for the record comp. Changing it keeps matching field values.
struct BBAERecordCompPicker: View {
	@ObservedObject var store: BBAERecordObservable

	var body: some View {
		Picker ("", selection: Binding (
			get: { store.record.compId ?? "*" },
			set: { [weak store] val in
				guard let store else { return }
				let newId = val == "*" ? nil : val
				if newId != store.record.compId {
					store.changeCompId (to: newId)
				}
				store.commit ()
			}
		)) {
			Text ("Not Set").tag ("*")
			Divider ()
			ForEach (store.project.compList, id: \.id) { comp in
				Text (comp.name).tag (comp.id)
			}
		}
		.labelsHidden ()
		.pickerStyle (.menu)
		.controlSize (.small)
	}
}

// MARK: - Fields

/// All the field rows of a record, in comp order.
struct BBAERecordFieldsView: View {
	@ObservedObject var store: BBAERecordObservable

	var body: some View {
		if let template = store.project.getComp (withId: store.record.compId) {
			let fields = template.fieldList
			let values = store.record.recordFieldValueList
			VStack (alignment: .leading, spacing: 6) {
				ForEach (Array (fields.enumerated ()), id: \.element.id) { index, field in
					if index < values.count {
						FieldRowView (field: field,
									  fieldValue: values[index],
									  record: store.record,
									  project: store.project,
									  onModified: { [weak store] in
										  store?.commit ()
									  },
									  refreshToken: store.refreshToken)
					}
				}
			}
		} else {
			Text ("Choose a comp to edit this record's fields.")
				.font (.system (size: 11))
				.foregroundColor (.secondary)
				.frame (maxWidth: .infinity, alignment: .leading)
				.padding (.vertical, 8)
		}
	}
}

// MARK: - List row

/// One record in the list. List mode shows a single line; Cards mode also shows the fields inline.
struct BBAERecordListRow: View {

	@ObservedObject var store: BBAERecordObservable
	@ObservedObject var vc: BBAEProjectVC
	let list: [BBAERecord]

	@State private var isHovered = false

	private var record: BBAERecord { store.record }
	private var isSelected: Bool { vc.selectedRecordIds.contains (record.id) }

	var body: some View {
		VStack (alignment: .leading, spacing: 0) {
			header
			if record.displayMode == .normal {
				BBAEHairline ()
				BBAERecordFieldsView (store: store)
					.padding (.horizontal, 12)
					.padding (.vertical, 10)
			}
		}
		.background (RoundedRectangle (cornerRadius: BBAETheme.cardRadius)
			.fill (isSelected ? Color.accentColor.opacity (0.12)
				   : (isHovered ? BBAETheme.cardHover : BBAETheme.cardBackground)))
		.overlay (RoundedRectangle (cornerRadius: BBAETheme.cardRadius)
			.stroke (isSelected ? Color.accentColor.opacity (0.7) : BBAETheme.hairline, lineWidth: 1))
		.contentShape (Rectangle ())
		.simultaneousGesture (TapGesture ().onEnded { [weak vc] in
			vc?.select (recordId: record.id, in: list)
		})
		.onHover { isHovered = $0 }
		.contextMenu { contextMenu }
	}

	private var header: some View {
		HStack (spacing: 10) {
			BBAERecordStatusDot (status: record.status)
			VStack (alignment: .leading, spacing: 1) {
				Text (record.displayId ())
					.font (.system (size: 12, weight: .semibold))
					.lineLimit (1)
				Text (BBAERecordActions.subtitle (record: record, project: store.project))
					.font (.system (size: 11))
					.foregroundColor (.secondary)
					.lineLimit (1)
					.truncationMode (.middle)
			}
			Spacer (minLength: 8)
			BBAERecordStatusPill (status: record.status)
			UMUIMiniSwitch ("", isOn: Binding (
				get: { record.status != .dontRender },
				set: { [weak store] val in
					guard let store else { return }
					store.record.status = val ? .toBeRendered : .dontRender
					store.commitSilent ()
				}))
				.fixedSize ()
				.help ("Include this record in Render")
			UMUIIconButton ("play.fill", help: "Render this record now") { [weak vc] in
				guard let vc else { return }
				BBAERecordActions.render (record, project: store.project, vc: vc)
			}
			UMUIIconButton (record.displayMode == .normal ? "chevron.up" : "chevron.down",
							help: record.displayMode == .normal ? "Collapse" : "Show fields") { [weak store] in
				guard let store else { return }
				store.record.displayMode = store.record.displayMode == .normal ? .compact : .normal
				store.commitSilent ()
			}
		}
		.padding (.horizontal, 12)
		.padding (.vertical, 8)
	}

	@ViewBuilder
	private var contextMenu: some View {
		Button ("Render Now") { [weak vc] in
			guard let vc else { return }
			BBAERecordActions.render (record, project: store.project, vc: vc)
		}
		Divider ()
		Button ("Mark To Render") { [weak vc] in
			guard let vc else { return }
			BBAERecordActions.setStatus (targets (vc), .toBeRendered, vc: vc)
		}
		Button ("Mark Skip") { [weak vc] in
			guard let vc else { return }
			BBAERecordActions.setStatus (targets (vc), .dontRender, vc: vc)
		}
		Button ("Mark Rendered") { [weak vc] in
			guard let vc else { return }
			BBAERecordActions.setStatus (targets (vc), .rendered, vc: vc)
		}
		Divider ()
		Button ("Save Data to Disk") { [weak vc] in
			guard let vc else { return }
			BBAERecordActions.saveToDisk (record, project: store.project, vc: vc)
		}
		Button ("Reveal in Finder") {
			BBAERecordActions.revealInFinder (record, project: store.project)
		}
		Button ("Open Comp Template") {
			BBAERecordActions.openTemplate (record, project: store.project)
		}
		Divider ()
		Button ("Duplicate") { [weak vc] in
			vc?.duplicateRecordInList (record.id)
		}
		Button ("Delete") { [weak vc] in
			vc?.removeRecordFromList (record.id)
		}
	}

	/// The context menu acts on the whole selection when this row is part of it.
	private func targets (_ vc: BBAEProjectVC) -> [BBAERecord] {
		isSelected ? vc.selectedRecords : [record]
	}
}
