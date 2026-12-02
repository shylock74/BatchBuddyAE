//
//  BBAERecordInspectorView.swift
//  Batch Buddy AE
//
//  Right column of the project window: the selected record, or a summary of a multiple selection.
//

import SwiftUI
import UMOmniaFramework
import UMUIControls

struct BBAERecordInspectorView: View {

	@ObservedObject var vc: BBAEProjectVC

	var body: some View {
		VStack (spacing: 0) {
			if vc.selectedRecordIds.count > 1 {
				BBAEMultiSelectionInspector (vc: vc)
			} else if let record = vc.primarySelectedRecord {
				BBAESingleRecordInspector (store: vc.storeFor (record: record), vc: vc)
					.id (record.id)
			} else {
				UMUIEmptyStateView (systemImage: "sidebar.right",
									title: "No Selection",
									message: "Select a record in the list to edit its fields here.")
					.frame (maxWidth: .infinity, maxHeight: .infinity)
			}
		}
		.background (BBAETheme.windowBackground)
	}
}

// MARK: - Single record

struct BBAESingleRecordInspector: View {

	@ObservedObject var store: BBAERecordObservable
	@ObservedObject var vc: BBAEProjectVC

	private var record: BBAERecord { store.record }

	var body: some View {
		VStack (spacing: 0) {
			header
			BBAEHairline ()
			ScrollView (.vertical, showsIndicators: true) {
				VStack (alignment: .leading, spacing: 4) {
					UMUISubheading ("Comp", topPadding: 0)
					UMUILabeledRow ("Comp", labelWidth: BBAETheme.inspectorLabelWidth) {
						BBAERecordCompPicker (store: store)
					}
					UMUIInspectorRow ("Output",
									  value: BBAERecordActions.outputModule (record: record, project: store.project),
									  labelWidth: BBAETheme.inspectorLabelWidth)
					UMUILabeledRow ("Render", labelWidth: BBAETheme.inspectorLabelWidth) {
						UMUIMiniSwitch ("", isOn: Binding (
							get: { record.status != .dontRender },
							set: { [weak store] val in
								guard let store else { return }
								store.record.status = val ? .toBeRendered : .dontRender
								store.commitSilent ()
							}))
							.fixedSize ()
					}
					UMUISubheading ("Fields")
					BBAERecordFieldsView (store: store)
				}
				.padding (12)
			}
			footer
		}
	}

	private var header: some View {
		HStack (spacing: 10) {
			BBAERecordStatusDot (status: record.status)
			VStack (alignment: .leading, spacing: 1) {
				Text (record.displayId ())
					.font (.system (size: 14, weight: .semibold))
					.lineLimit (1)
					.truncationMode (.middle)
				Text (store.project.getComp (withId: record.compId)?.name ?? "No comp")
					.font (.system (size: 11))
					.foregroundColor (.secondary)
					.lineLimit (1)
			}
			Spacer (minLength: 8)
			BBAERecordStatusPill (status: record.status)
		}
		.padding (.horizontal, 12)
		.padding (.vertical, 10)
	}

	private var footer: some View {
		HStack (spacing: 4) {
			UMUIIconButton ("folder", help: "Reveal render files in Finder") { [weak store] in
				guard let store else { return }
				BBAERecordActions.revealInFinder (store.record, project: store.project)
			}
			UMUIIconButton ("square.and.arrow.down", help: "Save data files to disk") { [weak store, weak vc] in
				guard let store, let vc else { return }
				BBAERecordActions.saveToDisk (store.record, project: store.project, vc: vc)
			}
			UMUIIconButton ("doc.text", help: "Open the comp template") { [weak store] in
				guard let store else { return }
				BBAERecordActions.openTemplate (store.record, project: store.project)
			}
			UMUIIconButton ("plus.square.on.square", help: "Duplicate record") { [weak store, weak vc] in
				guard let store, let vc else { return }
				vc.duplicateRecordInList (store.record.id)
			}
			UMUIIconButton ("trash", help: "Delete record") { [weak store, weak vc] in
				guard let store, let vc else { return }
				vc.removeRecordFromList (store.record.id)
			}
			Spacer (minLength: 8)
			UMUICapsuleButton ("Render", systemImage: "play.fill", style: .accent, size: .small) { [weak store, weak vc] in
				guard let store, let vc else { return }
				BBAERecordActions.render (store.record, project: store.project, vc: vc)
			}
			.fixedSize ()
		}
		.padding (.horizontal, 12)
		.padding (.vertical, 8)
		.overlay (BBAEHairline (), alignment: .top)
	}
}

// MARK: - Multiple selection

struct BBAEMultiSelectionInspector: View {

	@ObservedObject var vc: BBAEProjectVC

	var body: some View {
		let records = vc.selectedRecords
		VStack (alignment: .leading, spacing: 0) {
			HStack (spacing: 10) {
				Image (systemName: "square.stack")
					.foregroundColor (.accentColor)
				Text ("\(records.count) Records Selected")
					.font (.system (size: 14, weight: .semibold))
				Spacer ()
			}
			.padding (.horizontal, 12)
			.padding (.vertical, 10)
			BBAEHairline ()
			VStack (alignment: .leading, spacing: 4) {
				UMUISubheading ("Status", topPadding: 0)
				ForEach ([BBAERecord.Status.toBeRendered, .dontRender, .rendered], id: \.self) { status in
					UMUIInspectorRow (status.pillTitle,
									  value: "\(records.filter { $0.status == status }.count)",
									  isMonospaced: true,
									  labelWidth: BBAETheme.inspectorLabelWidth)
				}
				UMUISubheading ("Set Status")
				HStack (spacing: 6) {
					UMUICapsuleButton ("To Render", style: .accent, size: .small) { [weak vc] in
						guard let vc else { return }
						BBAERecordActions.setStatus (vc.selectedRecords, .toBeRendered, vc: vc)
					}.fixedSize ()
					UMUICapsuleButton ("Skip", style: .gray, size: .small) { [weak vc] in
						guard let vc else { return }
						BBAERecordActions.setStatus (vc.selectedRecords, .dontRender, vc: vc)
					}.fixedSize ()
					UMUICapsuleButton ("Rendered", style: .gray, size: .small) { [weak vc] in
						guard let vc else { return }
						BBAERecordActions.setStatus (vc.selectedRecords, .rendered, vc: vc)
					}.fixedSize ()
				}
				UMUISubheading ("Records")
				ForEach (records, id: \.id) { record in
					HStack (spacing: 8) {
						BBAERecordStatusDot (status: record.status)
						Text (record.displayId ())
							.font (.system (size: 11))
							.lineLimit (1)
						Spacer ()
					}
				}
			}
			.padding (12)
			Spacer (minLength: 0)
			HStack {
				UMUICapsuleButton ("Delete \(records.count) Records", systemImage: "trash", style: .gray, size: .small) { [weak vc] in
					guard let vc else { return }
					guard UMAlert.okCancel (message: "Delete \(vc.selectedRecordIds.count) records?",
										 informativeText: "This can't be undone.", customOk: "Delete") else { return }
					vc.selectedRecords.forEach { vc.removeRecordFromList ($0.id) }
				}.fixedSize ()
				Spacer ()
			}
			.padding (.horizontal, 12)
			.padding (.vertical, 8)
			.overlay (BBAEHairline (), alignment: .top)
		}
	}
}
