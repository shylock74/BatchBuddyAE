//
//  BBAERenderingVC.swift
//  Batch Buddy AE
//
//  Created by Alex Raccuglia on 30/09/2021.
//

import Cocoa
import SwiftUI
import UMOmniaFramework
import UMUIControls

// MARK: - SwiftUI Reactive Model
class BBAERenderingModel : ObservableObject {
	@Published var title: String = "Rendering"
	@Published var record: String = ""
	@Published var status: String = ""
	@Published var stats: String = ""
	@Published var fileSize: String = ""
	@Published var etaString: String = ""
	/// True from the start of a render until it ends, even while the sheet is hidden.
	@Published var isActive = false
	@Published var isSheetVisible = false
	
	@Published var currentItemPercentage: Double = 0.0
	@Published var currentItemN: Double = 0.0
	@Published var totalCount: Double = 1.0 {
		didSet {
			updateCount ()
			if totalCount == 0 {
				eta = LocalETA ()
			}
		}
	}
	
	var eta = LocalETA ()
	
	var globalProgress: Double {
		guard totalCount > 0 else { return 0 }
		return (currentItemN + currentItemPercentage) / totalCount
	}
	
	var counterString: String {
		return "\(Int (currentItemN + 1)) of \(Int (totalCount))"
	}
	
	var itemPercentageString: String {
		return "\(Int (currentItemPercentage * 100))%"
	}
	
	var globalPercentageString: String {
		return "\(Int (globalProgress * 100))%"
	}
	
	func updateCount () {
		etaString = eta.getDiscorsiveEta (percentage: globalProgress)
	}
	
	func reset () {
		title = "Rendering"
		record = ""
		status = ""
		stats = ""
		fileSize = ""
		etaString = ""
		currentItemPercentage = 0.0
		currentItemN = 0.0
		totalCount = 1.0
		eta = LocalETA ()
	}
}

// MARK: - Custom Premium Progress Bar
struct PremiumProgressBar : View {
	var value: Double
	var color: Color = .accentColor
	
	var body: some View {
		GeometryReader { geo in
			ZStack (alignment: .leading) {
				Capsule ()
					.fill (Color.primary.opacity (0.1))
					.frame (height: 6)
				
				Capsule ()
					.fill (
						LinearGradient (
							gradient: Gradient (colors: [color, color.opacity (0.75)]),
							startPoint: .leading,
							endPoint: .trailing
						)
					)
					.frame (width: geo.size.width * CGFloat (min (max (value, 0.0), 1.0)), height: 6)
					.animation (.spring (response: 0.35, dampingFraction: 0.75), value: value)
			}
		}
		.frame (height: 6)
	}
}

// MARK: - SwiftUI View
struct BBAERenderingView : View {
	@ObservedObject var model: BBAERenderingModel
	
	var body: some View {
		VStack (alignment: .leading, spacing: 0) {
			HStack (spacing: 10) {
				ProgressView ()
					.controlSize (.small)
				Text (model.title)
					.font (.system (size: 13, weight: .semibold))
					.lineLimit (1)
				Spacer ()
				Text (model.counterString)
					.font (.system (size: 11, weight: .medium).monospacedDigit ())
					.foregroundColor (.secondary)
			}
			.padding (.horizontal, 16)
			.padding (.vertical, 12)
			BBAEHairline ()
			VStack (alignment: .leading, spacing: 14) {
				VStack (alignment: .leading, spacing: 4) {
					Text (model.record.isEmpty ? "Preparing comp" : model.record)
						.font (.system (size: 12, weight: .semibold))
						.lineLimit (1)
						.truncationMode (.middle)
					HStack (spacing: 6) {
						Text (model.status.isEmpty ? "Setting up" : model.status)
							.font (.system (size: 11))
							.foregroundColor (.secondary)
							.lineLimit (1)
						Spacer (minLength: 8)
						if !model.stats.isEmpty {
							Text (model.stats)
								.font (.system (size: 11).monospacedDigit ())
								.foregroundColor (.secondary)
						}
					}
				}
				.padding (10)
				.frame (maxWidth: .infinity, alignment: .leading)
				.background (RoundedRectangle (cornerRadius: BBAETheme.cardRadius).fill (BBAETheme.cardBackground))
				progressRow ("Current Item", value: model.currentItemPercentage, percent: model.itemPercentageString)
				progressRow ("Batch", value: model.globalProgress, percent: model.globalPercentageString)
			}
			.padding (16)
			Spacer (minLength: 0)
			BBAEHairline ()
			HStack (spacing: 12) {
				Label (model.etaString.isEmpty ? "Estimating time" : model.etaString, systemImage: "clock")
				if !model.fileSize.isEmpty {
					Label (model.fileSize, systemImage: "doc")
						.font (.system (size: 11).monospacedDigit ())
				}
				Spacer ()
				UMUICapsuleButton ("Run in Background", style: .gray, size: .small) {
					BBAERenderingVC.vc?.close ()
				}
				.fixedSize ()
				.help ("Hide this sheet. Progress stays in the status bar.")
			}
			.font (.system (size: 11))
			.foregroundColor (.secondary)
			.padding (.horizontal, 16)
			.padding (.vertical, 8)
		}
		.frame (width: 440, height: 260)
		.background (BBAETheme.windowBackground)
		.tint (.accentColor)
	}
	
	private func progressRow (_ title: String, value: Double, percent: String) -> some View {
		VStack (alignment: .leading, spacing: 4) {
			HStack {
				Text (title)
					.font (.system (size: 11))
					.foregroundColor (.secondary)
				Spacer ()
				Text (percent)
					.font (.system (size: 11, weight: .medium).monospacedDigit ())
			}
			PremiumProgressBar (value: value, color: .accentColor)
		}
	}
}

// MARK: - AppKit / SwiftUI Hybrid ViewController
class BBAERenderingVC : UMViewController {
	
	static let storyboardId = 	"BBAERenderingVC"
	static let storyboardName =	"BBAERenderingVC"
	
	// Keep outlets as optionals for Storyboard compatibility (prevents AppKit runtime load crashes)
	@IBOutlet weak var lblRenderingStatus: NSTextField?
	@IBOutlet weak var lblRecord: NSTextField?
	@IBOutlet weak var lblStatus: NSTextField?
	@IBOutlet weak var lblStats: NSTextField?
	@IBOutlet weak var barItemProgress: NSProgressIndicator?
	@IBOutlet weak var barGlobalProgress: NSProgressIndicator?
	@IBOutlet weak var lblCounter: NSTextField?
	@IBOutlet weak var lblPercentage: NSTextField?
	@IBOutlet weak var lblGlobalPercentage: NSTextField?
	@IBOutlet weak var lblEta: NSTextField?
	@IBOutlet weak var lblFileSize: NSTextField?
	
	// Static Observable Model instance
	static let model = BBAERenderingModel ()
	static var vc : BBAERenderingVC? = nil
	
	// MARK: - View Cycle
	override func viewDidLoad () {
		super.viewDidLoad ()
		
		// Remove all existing subviews loaded from the storyboard to prevent overlapping!
		self.view.subviews.forEach { $0.removeFromSuperview () }
		
		// Set the preferredContentSize of the ViewController to match our SwiftUI frame exactly
		self.preferredContentSize = CGSize (width: 440, height: 260)
		
		// Seamlessly embed the modern SwiftUI View inside NSHostingView
		let hostingView = NSHostingView (rootView: BBAERenderingView (model: Self.model))
		hostingView.translatesAutoresizingMaskIntoConstraints = false
		
		self.view.addSubview (hostingView)
		
		NSLayoutConstraint.activate ([
			hostingView.leadingAnchor.constraint (equalTo: self.view.leadingAnchor),
			hostingView.trailingAnchor.constraint (equalTo: self.view.trailingAnchor),
			hostingView.topAnchor.constraint (equalTo: self.view.topAnchor),
			hostingView.bottomAnchor.constraint (equalTo: self.view.bottomAnchor)
		])
	}
	
	override func willAppear () {
		super.willAppear ()
	}
	
	override func willDisppear () {
		BBAERenderingVC.vc = nil
		Self.model.isSheetVisible = false
	}
	
	// MARK: - Fully Transparent Static Setters
	static func setTitle (_ s : String) {
		XMain.execute {
			model.title = s
		}
	}

	static func setStatus (_ s : String) {
		XMain.execute {
			model.status = s
		}
	}
	
	static func setStats (_ s : String) {
		XMain.execute {
			model.stats = s
		}
	}

	static func setRecord (_ s : String) {
		XMain.execute {
			model.record = s
		}
	}
	
	static func setItemPercentage (_ p : Double) {
		XMain.execute {
			model.currentItemPercentage = p
			model.updateCount ()
		}
	}
	
	static func setTotalCount (_ n : Int) {
		XMain.execute {
			model.totalCount = Double (n)
			model.updateCount ()
		}
	}
	
	static func setCurrentItemN (_ i : Int) {
		XMain.execute {
			model.currentItemN = Double (i)
			model.currentItemPercentage = 0
			model.updateCount ()
		}
	}
	
	static func setFileSize (_ size : Int) {
		XMain.execute {
			model.fileSize = fu_getReadableFileSizeBySizeShort (size)
			model.updateCount ()
		}
	}
	
	// MARK: - Sheet Control Methods
	static func showSheet (currentController : NSViewController) {
		guard vc == nil else { return }
		if !model.isActive {
			model.reset ()
			model.isActive = true
		}
		model.isSheetVisible = true
		_ = UMWindows.sheet (Self.storyboardId,
							 Self.storyboardName,
							 currentViewController: currentController,
							 disableResize: true) { vc in
			guard let vc = vc as? Self else { return }
			BBAERenderingVC.vc = vc
		}
	}
	
	static func hide () {
		XMain.execute {
			model.isActive = false
			model.isSheetVisible = false
			vc?.close ()
		}
	}
}
