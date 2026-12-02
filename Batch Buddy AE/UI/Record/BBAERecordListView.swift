//
//  BBAERecordListView.swift
//  Batch Buddy AE
//
//  Middle column of the project window: header with counts + Render All, then the record list.
//

import SwiftUI
import UMOmniaFramework
import UMUIControls

struct BBAERecordListView: View {

	@ObservedObject var vc: BBAEProjectVC

	var body: some View {
		let records = vc.itemFoundList ()
		VStack (spacing: 0) {
			header (records)
			BBAEHairline ()
			BBAEProjectSetupChecklist (vc: vc)
			if records.isEmpty {
				emptyState
			} else {
				ScrollView (.vertical, showsIndicators: true) {
					LazyVStack (spacing: 6) {
						ForEach (records, id: \.id) { record in
							BBAERecordListRow (store: vc.storeFor (record: record),
											   vc: vc,
											   list: records)
								.id (record.id)
						}
					}
					.padding (10)
				}
			}
		}
		.background (BBAETheme.contentBackground)
		.id (vc.listRefreshId)
	}

	private func header (_ records: [BBAERecord]) -> some View {
		let toRender = records.filter { $0.status == .toBeRendered }.count
		return HStack (spacing: 8) {
			Text (scopeTitle)
				.font (.system (size: 13, weight: .semibold))
				.lineLimit (1)
			Text (BBAETheme.facts (["\(records.count) records", "\(toRender) to render"]))
				.font (.system (size: 11).monospacedDigit ())
				.foregroundColor (.secondary)
				.lineLimit (1)
			Spacer (minLength: 8)
			UMUISmallSwitch ("Render All",
							 isOn: Binding (get: { vc.renderAll },
											set: { [weak vc] newValue in
												guard let vc else { return }
												vc.renderAll = newValue
												vc.itemFoundList ().forEach {
													$0.status = newValue ? .toBeRendered : .rendered
												}
												vc.updateLiveData ()
											}))
				.fixedSize ()
				.help ("Mark every visible record To Render (on) or Rendered (off)")
		}
		.padding (.horizontal, 12)
		.frame (height: 36)
	}

	private var scopeTitle: String {
		var title = vc.showToBeRenderedOnly ? "To Render" : "All Records"
		if vc.searchComp != "*", let comp = vc.project?.getComp (withId: vc.searchComp) {
			title += " · " + comp.name
		}
		return title
	}

	@ViewBuilder
	private var emptyState: some View {
		if (vc.project?.recordList.isEmpty ?? true) {
			UMUIEmptyStateView (systemImage: "tray",
								title: "No Records",
								message: "A record fills the fields of a comp with your data. Add one to start.",
								actionTitle: "Add Record") { [weak vc] in
				guard let vc else { return }
				vc.btnaddItemPressed (vc)
			}
			.frame (maxWidth: .infinity, maxHeight: .infinity)
		} else {
			UMUIEmptyStateView (systemImage: "line.3.horizontal.decrease.circle",
								title: "No Matching Records",
								message: "Nothing matches the current search and filters.",
								actionTitle: "Clear Filters") { [weak vc] in
				vc?.searchText = ""
				vc?.searchComp = "*"
				vc?.showToBeRenderedOnly = false
				vc?.performSearch ()
			}
			.frame (maxWidth: .infinity, maxHeight: .infinity)
		}
	}
}


// MARK: - Setup checklist

/// Shows only what still blocks a render, each with a one-click fix. Hidden when setup is complete.
struct BBAEProjectSetupChecklist: View {
	@ObservedObject var vc: BBAEProjectVC

	private struct Item: Identifiable {
		let id: String
		let icon: String
		let text: String
		let action: String
		let run: () -> Void
	}

	private var items: [Item] {
		guard let project = vc.project else { return [] }
		var list = [Item] ()
		if !project.aepFilePresent () {
			list.append (Item (id: "aep", icon: "doc.badge.ellipsis",
							   text: "The After Effects project file is missing.",
							   action: "Project Settings") { [weak vc] in
				guard let vc else { return }
				BBAEProjectSettingsVC.showSheet (currentController: vc, project: vc.project)
			})
		}
		if !BBAESettings.shared.aeRenderExists () {
			list.append (Item (id: "aerender", icon: "terminal",
							   text: "aerender isn't set, so nothing can render yet.",
							   action: "Find aerender") {
				AERenderSearcherVC.showWindow ()
			})
		}
		if project.compList.isEmpty {
			list.append (Item (id: "comps", icon: "square.stack.3d.up",
							   text: "No comp templates yet. Records need one to fill.",
							   action: "Comp Templates") { [weak vc] in
				guard let vc else { return }
				BBAETemplateListVC.showWindow (bbaeProject: vc.project, selectedTemplateId: nil)
			})
		}
		return list
	}

	var body: some View {
		let items = items
		if !items.isEmpty {
			VStack (alignment: .leading, spacing: 6) {
				HStack (spacing: 6) {
					Text ("Before You Render")
						.font (.system (size: 11, weight: .semibold))
					UMUIPopoverInfo ("Setup",
									 icon: "info.circle",
									 text: "Batch Buddy fills After Effects comps with record data and renders them with aerender. These steps are needed once per project.")
					Spacer ()
				}
				ForEach (items) { item in
					HStack (spacing: 8) {
						Image (systemName: item.icon)
							.foregroundColor (BBAETheme.warning)
							.frame (width: 16)
						Text (item.text)
							.font (.system (size: 11))
							.frame (maxWidth: .infinity, alignment: .leading)
						UMUICapsuleButton (item.action, style: .gray, size: .small) { item.run () }
							.fixedSize ()
					}
				}
			}
			.padding (10)
			.background (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).fill (BBAETheme.warning.opacity (0.08)))
			.overlay (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).stroke (BBAETheme.warning.opacity (0.3), lineWidth: 1))
			.padding ([.horizontal, .top], 10)
		}
	}
}
