//
//  BBAETheme.swift
//  Batch Buddy AE
//
//  Shared design tokens and small chrome components used by every redesigned view.
//  Dark-first, one accent (AccentColor asset), semantic colors kept separate from the accent.
//

import SwiftUI
import UMUIControls

// MARK: - Tokens

enum BBAETheme {

	// Label columns
	static let inspectorLabelWidth: CGFloat =	96
	static let sheetLabelWidth: CGFloat =		120

	// Spacing
	static let barHPadding: CGFloat =			12
	static let barHeight: CGFloat =				40
	static let statusBarHeight: CGFloat =		28
	static let cardRadius: CGFloat =			8

	// Surfaces (system colors: correct in dark and light)
	static let windowBackground =	Color(nsColor: .windowBackgroundColor)
	static let contentBackground =	Color(nsColor: .underPageBackgroundColor)
	static let barBackground =		Color(nsColor: .windowBackgroundColor)
	static let cardBackground =		Color.primary.opacity(0.04)
	static let cardHover =			Color.primary.opacity(0.07)
	static let hairline =			Color.primary.opacity(0.10)

	// Semantic colors (never the accent)
	static let success =	Color.green
	static let warning =	Color.orange
	static let danger =		Color.red
	static let idle =		Color.secondary

	/// Joins the non-empty facts with " · ".
	static func facts (_ parts: [String?]) -> String {
		parts.compactMap { $0 }.filter { !$0.isEmpty }.joined (separator: " · ")
	}
}

// MARK: - Record status presentation

extension BBAERecord.Status {

	var pillTitle: String {
		switch self {
			case .toBeRendered:	return "To Render"
			case .dontRender:	return "Skip"
			case .rendering:	return "Rendering"
			case .rendered:		return "Rendered"
		}
	}

	var pillStyle: UMUIStatusPillStyle {
		switch self {
			case .toBeRendered:	return .accent
			case .dontRender:	return .neutral
			case .rendering:	return .warning
			case .rendered:		return .success
		}
	}

	var pillIcon: String? {
		switch self {
			case .toBeRendered:	return "circle.dashed"
			case .dontRender:	return "pause.circle"
			case .rendering:	return nil
			case .rendered:		return "checkmark.circle.fill"
		}
	}

	var dotColor: Color {
		switch self {
			case .toBeRendered:	return .accentColor
			case .dontRender:	return BBAETheme.idle
			case .rendering:	return BBAETheme.warning
			case .rendered:		return BBAETheme.success
		}
	}
}

struct BBAERecordStatusPill: View {
	let status: BBAERecord.Status

	var body: some View {
		UMUIStatusPill (status.pillTitle,
						systemImage: status.pillIcon,
						style: status.pillStyle,
						isPulsing: status == .rendering)
			.fixedSize ()
	}
}

// MARK: - Chrome

/// In-content top bar: leading (search, tabs), centered title, trailing actions.
struct BBAETopBar<Leading: View, Center: View, Trailing: View>: View {
	@ViewBuilder var leading: () -> Leading
	@ViewBuilder var center: () -> Center
	@ViewBuilder var trailing: () -> Trailing

	var body: some View {
		ZStack {
			HStack (spacing: 8) {
				leading ()
				Spacer (minLength: 8)
				trailing ()
			}
			center ()
				.allowsHitTesting (true)
		}
		.padding (.horizontal, BBAETheme.barHPadding)
		.frame (height: BBAETheme.barHeight)
		.background (BBAETheme.barBackground)
		.overlay (BBAEHairline (), alignment: .bottom)
	}
}

/// Bottom status bar: caption on the left, progress/actions on the right.
struct BBAEStatusBar<Leading: View, Trailing: View>: View {
	@ViewBuilder var leading: () -> Leading
	@ViewBuilder var trailing: () -> Trailing

	var body: some View {
		HStack (spacing: 8) {
			leading ()
			Spacer (minLength: 8)
			trailing ()
		}
		.font (.system (size: 11).monospacedDigit ())
		.foregroundColor (.secondary)
		.padding (.horizontal, BBAETheme.barHPadding)
		.frame (height: BBAETheme.statusBarHeight)
		.background (BBAETheme.barBackground)
		.overlay (BBAEHairline (), alignment: .top)
	}
}

/// Footer for sheets and editors: secondary content on the left, Cancel + Done on the right.
struct BBAESheetFooter<Leading: View>: View {
	var cancelTitle: String? =	"Cancel"
	var doneTitle: String =		"Done"
	var doneIcon: String? =		nil
	var onCancel: (() -> Void)? = nil
	var onDone: () -> Void
	@ViewBuilder var leading: () -> Leading

	var body: some View {
		HStack (spacing: 8) {
			leading ()
			Spacer (minLength: 8)
			if let cancelTitle, let onCancel {
				UMUICapsuleButton (cancelTitle, style: .gray, size: .normal, action: onCancel)
					.keyboardShortcut (.cancelAction)
			}
			if let doneIcon {
				UMUICapsuleButton (doneTitle, systemImage: doneIcon, style: .accent, size: .normal, action: onDone)
					.keyboardShortcut (.defaultAction)
			} else {
				UMUICapsuleButton (doneTitle, style: .accent, size: .normal, action: onDone)
					.keyboardShortcut (.defaultAction)
			}
		}
		.padding (.horizontal, 16)
		.padding (.vertical, 10)
		.background (BBAETheme.barBackground)
		.overlay (BBAEHairline (), alignment: .top)
	}
}

extension BBAESheetFooter where Leading == EmptyView {
	init (cancelTitle: String? = "Cancel",
		  doneTitle: String = "Done",
		  doneIcon: String? = nil,
		  onCancel: (() -> Void)? = nil,
		  onDone: @escaping () -> Void) {
		self.cancelTitle = cancelTitle
		self.doneTitle = doneTitle
		self.doneIcon = doneIcon
		self.onCancel = onCancel
		self.onDone = onDone
		self.leading = { EmptyView () }
	}
}

/// Sheet / editor header: icon, bold title, secondary subtitle.
struct BBAESheetHeader: View {
	let icon: String
	let title: String
	var subtitle: String? = nil

	var body: some View {
		HStack (spacing: 10) {
			Image (systemName: icon)
				.font (.system (size: 14, weight: .semibold))
				.foregroundColor (.accentColor)
				.frame (width: 28, height: 28)
				.background (RoundedRectangle (cornerRadius: 7).fill (Color.accentColor.opacity (0.15)))
			VStack (alignment: .leading, spacing: 1) {
				Text (title)
					.font (.system (size: 14, weight: .semibold))
				if let subtitle, !subtitle.isEmpty {
					Text (subtitle)
						.font (.system (size: 11))
						.foregroundColor (.secondary)
						.lineLimit (1)
						.truncationMode (.middle)
				}
			}
			Spacer ()
		}
		.padding (.horizontal, 16)
		.padding (.vertical, 12)
		.overlay (BBAEHairline (), alignment: .bottom)
	}
}

/// Small gray uppercase caption that heads a sidebar group.
struct BBAESidebarCaption: View {
	let title: String

	init (_ title: String) { self.title = title }

	var body: some View {
		Text (title.uppercased ())
			.font (.system (size: 10, weight: .semibold))
			.tracking (0.6)
			.foregroundColor (.secondary)
			.frame (maxWidth: .infinity, alignment: .leading)
			.padding (.horizontal, 10)
			.padding (.top, 12)
			.padding (.bottom, 4)
	}
}

/// Count badge in a small rounded box, for sidebar rows.
struct BBAECountBadge: View {
	let count: Int
	var highlighted: Bool = false

	var body: some View {
		Text ("\(count)")
			.font (.system (size: 10, weight: .semibold).monospacedDigit ())
			.foregroundColor (highlighted ? .accentColor : .secondary)
			.padding (.horizontal, 6)
			.padding (.vertical, 1)
			.background (RoundedRectangle (cornerRadius: 4)
				.fill (highlighted ? Color.accentColor.opacity (0.15) : Color.primary.opacity (0.08)))
	}
}

/// One-pixel separator.
struct BBAEHairline: View {
	var vertical = false

	var body: some View {
		Rectangle ()
			.fill (BBAETheme.hairline)
			.frame (width: vertical ? 1 : nil, height: vertical ? nil : 1)
	}
}

/// Tinted banner for warnings and errors.
struct BBAEBanner: View {
	enum Kind { case warning, error, info }
	let kind: Kind
	let text: String

	private var color: Color {
		switch kind {
			case .warning:	return BBAETheme.warning
			case .error:	return BBAETheme.danger
			case .info:		return .accentColor
		}
	}

	private var icon: String {
		switch kind {
			case .warning:	return "exclamationmark.triangle.fill"
			case .error:	return "xmark.octagon.fill"
			case .info:		return "info.circle.fill"
		}
	}

	var body: some View {
		HStack (alignment: .top, spacing: 8) {
			Image (systemName: icon)
				.foregroundColor (color)
			Text (text)
				.font (.system (size: 11, design: .monospaced))
				.foregroundColor (.primary)
				.textSelection (.enabled)
				.frame (maxWidth: .infinity, alignment: .leading)
		}
		.padding (10)
		.background (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).fill (color.opacity (0.12)))
	}
}
