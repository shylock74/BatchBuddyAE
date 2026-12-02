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
