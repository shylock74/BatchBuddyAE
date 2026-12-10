//
//  BBAEFieldRowView.swift
//  Batch Buddy AE
//
//  Created by Antigravity on 22/06/2026.
//
//  Contains the shared SwiftUI field-row components originally from BBAERecordVC.
//  These are used by both BBAERecordRowView (inline list) and any other future views.
//

import SwiftUI
import UMOmniaFramework
import UMUIControls
import UniformTypeIdentifiers
import UMMovie

// MARK: - Field Row Editor

/// One editable field of a record. Label column shared with the inspector (no trailing colons).
struct FieldRowView: View {
	let field: BBAECompField
	let fieldValue: BBAERecordFieldValue
	let record: BBAERecord
	let project: BBAEProject
	let onModified: () -> Void
	/// Changes whenever the record or project changes, so rows holding the same model objects still redraw.
	var refreshToken: UUID? = nil

	/// Local redraw trigger for edits made in this row.
	@State private var localTick = 0

	private let labelWidth = BBAETheme.inspectorLabelWidth

	var body: some View {
		let _ = localTick
		let _ = refreshToken
		switch field.type {
		case .recordId:
			UMUILabeledRow ("Record ID", labelWidth: labelWidth) {
				HStack (spacing: 6) {
					UMUITextField (placeholder: "Record ID", value: textBinding, size: .small, labelWidth: 0)
					UMUIIconButton ("wand.and.stars", help: "Suggest a record ID") {
						fieldValue.textContent = record.suggestedRecordID ()
						onModified ()
					}
				}
			}

		case .text, .longText:
			if fieldValue.showAsLargeText {
				UMUILabeledRow (field.fieldName, labelWidth: labelWidth, alignment: .top) {
					VStack (alignment: .trailing, spacing: 4) {
						BBAEAutoGrowTextEditor (text: textBinding)
						largeTextSwitch
					}
				}
			} else {
				UMUILabeledRow (field.fieldName, labelWidth: labelWidth) {
					HStack (spacing: 6) {
						UMUITextField (placeholder: "", value: textBinding, size: .small, labelWidth: 0)
							.onChange (of: fieldValue.textContent) { newValue in
								if let nv = newValue, nv.contains ("\n") && !fieldValue.showAsLargeText {
									fieldValue.showAsLargeText = true
									onModified ()
								}
							}
						largeTextSwitch
					}
				}
			}

		case .numericValue:
			numericRow

		case .checkBox:
			UMUILabeledRow (field.fieldName, labelWidth: labelWidth) {
				HStack {
					UMUIMiniSwitch ("", isOn: Binding (
						get: { fieldValue.valueContent == 1 },
						set: { val in
							fieldValue.valueContent = val ? 1 : 0
							onModified ()
						}))
						.fixedSize ()
					Spacer ()
				}
			}

		case .colorFill:
			UMUILabeledRow (field.fieldName, labelWidth: labelWidth) {
				HStack (spacing: 8) {
					colorSwatch
					Picker ("", selection: Binding (
						get: { fieldValue.colorId ?? "*" },
						set: { val in
							fieldValue.colorId = val == "*" ? nil : val
							localTick += 1
							onModified ()
						})) {
						Text ("Custom").tag ("*")
						Divider ()
						ForEach (project.colorList, id: \.id) { colorItem in
							Text (colorItem.name).tag (colorItem.id)
						}
					}
					// The menu-style picker caches its items: rebuild it when the project's colors change.
					.id (colorListSignature)
					.labelsHidden ()
					.pickerStyle (.menu)
					.controlSize (.small)
					.frame (maxWidth: 200)
					Spacer (minLength: 0)
				}
			}

		case .image, .video, .audio, .vectorAI:
			UMUILabeledRow (field.fieldName, labelWidth: labelWidth, alignment: .top) {
				VStack (alignment: .leading, spacing: 4) {
					FileDropPreview (url: fieldValue.url,
									 type: field.type,
									 allowedExtensions: allowedExtensionsForType (field.type)) { newUrl in
						fieldValue.url = newUrl
						onModified ()
						Queue.execute {
							record.prepareVideos (project: project)
						}
					}
					HStack (spacing: 4) {
						Image (nsImage: field.type.image)
							.resizable ()
							.aspectRatio (contentMode: .fit)
							.frame (width: 12, height: 12)
						if let url = fieldValue.url {
							Text (url.lastPathComponent)
								.font (.system (size: 11))
								.lineLimit (1)
								.truncationMode (.middle)
								.help (url.path)
							Spacer (minLength: 4)
							UMUIIconButton ("magnifyingglass", help: "Reveal in Finder") {
								fu_showInFinder (url)
							}
							UMUIIconButton ("xmark.circle", help: "Remove file") {
								fieldValue.url = nil
								onModified ()
							}
						} else {
							Text ("Drop a file or click to choose")
								.font (.system (size: 11))
								.foregroundColor (.secondary)
								.lineLimit (1)
							Spacer (minLength: 0)
						}
					}
					.frame (maxWidth: 240)
				}
			}
		}
	}

	// MARK: Pieces

	private var textBinding: Binding<String> {
		Binding (get: { fieldValue.textContent ?? "" },
				 set: { val in
					 if val != fieldValue.textContent {
						 fieldValue.textContent = val
						 onModified ()
					 }
				 })
	}

	private var largeTextSwitch: some View {
		UMUIIconToggle ("text.alignleft", isOn: Binding (
			get: { fieldValue.showAsLargeText },
			set: { val in
				fieldValue.showAsLargeText = val
				localTick += 1
				if val {
					fieldValue.textContent = fieldValue.textContent?.replace (BBAESettings.shared.carriageReturnString, with: "\n")
				} else {
					fieldValue.textContent = fieldValue.textContent?.replace ("\n", with: BBAESettings.shared.carriageReturnString)
				}
				onModified ()
			}), help: "Multi-line text: switch between a single-line field and a text box that grows with its content")
	}

	private var colorListSignature: String {
		project.colorList.map { "\($0.id)|\($0.name)" }.joined (separator: ";")
	}

	@ViewBuilder
	private var colorSwatch: some View {
		let fill: Color = {
			if let colorId = fieldValue.colorId, let projectColor = project.getColor (colorId) {
				return Color (projectColor.color.getColor ())
			}
			return Color.black
		}()
		RoundedRectangle (cornerRadius: 4)
			.fill (fill)
			.frame (width: 18, height: 18)
			.overlay (RoundedRectangle (cornerRadius: 4).stroke (BBAETheme.hairline, lineWidth: 1))
	}

	@ViewBuilder
	private var numericRow: some View {
		let settings = field.numericFieldSettings
		switch settings.appearance {
		case .field:
			UMUILabeledRow (field.fieldName, labelWidth: labelWidth) {
				UMUITextField (placeholder: "0.0",
							   value: Binding (
								get: {
									fieldValue.type () == .text
										? (fieldValue.textContent ?? "")
										: (fieldValue.valueContentString ?? "")
								},
								set: { val in
									if fieldValue.type () == .text {
										fieldValue.textContent = val
									} else {
										fieldValue.valueContent = Double (val)
									}
									onModified ()
								}),
							   size: .small,
							   labelWidth: 0)
			}

		case .slider:
			UMUILabeledRow (field.fieldName, labelWidth: labelWidth) {
				HStack (spacing: 8) {
					UMUISlider (value: Binding (
									get: { fieldValue.valueContent ?? 0.0 },
									set: { val in
										fieldValue.valueContent = val
										onModified ()
									}),
								range: settings.minValue ... settings.maxValue,
								size: .small,
								labelWidth: 0)
					Text (String (format: "%.1f", fieldValue.valueContent ?? 0.0))
						.font (.system (size: 11).monospacedDigit ())
						.frame (width: 44, alignment: .trailing)
				}
			}

		case .stepper:
			UMUILabeledRow (field.fieldName, labelWidth: labelWidth) {
				HStack (spacing: 6) {
					if fieldValue.iterator {
						Text ("\(Int (settings.minValue)) → \(Int (settings.maxValue))")
							.font (.system (size: 11).monospacedDigit ())
							.foregroundColor (.secondary)
					} else {
						UMUIIconButton ("minus", help: "Decrease by \(settings.step.string)") {
							fieldValue.valueContent = max ((fieldValue.valueContent ?? 0) - settings.step, settings.minValue)
							onModified ()
						}
						Text (String (format: "%.1f", fieldValue.valueContent ?? 0.0))
							.font (.system (size: 11).monospacedDigit ())
							.frame (minWidth: 44)
						UMUIIconButton ("plus", help: "Increase by \(settings.step.string)") {
							fieldValue.valueContent = min ((fieldValue.valueContent ?? 0) + settings.step, settings.maxValue)
							onModified ()
						}
					}
					Spacer (minLength: 4)
					if field.isIterator {
						UMUISmallSwitch ("Iterate", isOn: Binding (
							get: { fieldValue.iterator },
							set: { val in
								fieldValue.iterator = val
								onModified ()
							}))
							.fixedSize ()
							.help ("Render once for every value from min to max")
					}
				}
			}
		}
	}

	private func allowedExtensionsForType (_ type: BBAECompField.FieldType) -> [String] {
		switch type {
		case .image: return ["png", "jpg", "jpeg", "tif", "tiff", "psd"]
		case .video: return ["mov", "mp4", "m4v"]
		case .audio: return ["wav", "wave"]
		case .vectorAI: return ["ai"]
		default: return []
		}
	}
}

// MARK: - Auto-growing text editor

/// A text box as tall as its content: no fixed maximum, so long texts never scroll inside the field.
struct BBAEAutoGrowTextEditor: View {
	@Binding var text: String
	var minHeight: CGFloat = 36

	@State private var contentHeight: CGFloat = 36

	var body: some View {
		UMUITextEditor (value: $text, size: .small, minHeight: contentHeight, maxHeight: contentHeight)
			.background (alignment: .topLeading) {
				// Invisible copy of the text, laid out like the editor's, to measure the height it needs.
				Text (measuredText)
					.font (.caption)
					.padding (.horizontal, 9)
					.fixedSize (horizontal: false, vertical: true)
					.frame (maxWidth: .infinity, alignment: .leading)
					.hidden ()
					.background (GeometryReader { proxy in
						Color.clear.preference (key: BBAETextHeightKey.self, value: proxy.size.height)
					})
			}
			.onPreferenceChange (BBAETextHeightKey.self) { measured in
				let height = max (minHeight, ceil (measured) + 8)
				if abs (height - contentHeight) > 0.5 {
					contentHeight = height
				}
			}
	}

	private var measuredText: String {
		if text.isEmpty { return " " }
		return text.hasSuffix ("\n") ? text + " " : text
	}
}

private struct BBAETextHeightKey: PreferenceKey {
	static var defaultValue: CGFloat = 0
	static func reduce (value: inout CGFloat, nextValue: () -> CGFloat) {
		value = max (value, nextValue ())
	}
}

// MARK: - File Drop Area Preview

struct FileDropPreview: View {
	let url: URL?
	let type: BBAECompField.FieldType
	let allowedExtensions: [String]
	let onFileSelected: (URL) -> Void
	
	@State private var isTargeted = false
	@State private var thumbnail: NSImage? = nil
	@State private var loadId = UUID()
	
	var body: some View {
		ZStack {
			RoundedRectangle(cornerRadius: 4)
				.fill(isTargeted ? Color.accentColor.opacity(0.15) : Color.black.opacity(0.3)) // "pozzo" background
            
            CheckerboardPattern()
                .opacity(0.1)
                .clipShape(RoundedRectangle(cornerRadius: 4))
			
			if let img = thumbnail {
				Image(nsImage: img)
					.resizable()
					.aspectRatio(contentMode: .fit)
					.frame(maxWidth: .infinity, maxHeight: .infinity)
					.padding(2)
			} else {
				Image(systemName: placeholderIconName(type))
					.font(.system(size: 24))
					.foregroundColor(.secondary)
			}
		}
		.frame(width: 144, height: 81) // 16:9 aspect ratio
		.clipShape(RoundedRectangle(cornerRadius: 4))
		.overlay(
			RoundedRectangle(cornerRadius: 4)
				.stroke(isTargeted ? Color.accentColor : BBAETheme.hairline, style: StrokeStyle(lineWidth: isTargeted ? 2 : 1, dash: url == nil ? [4, 3] : []))
		)
		.onTapGesture {
			browseFile()
		}
		.onDrop(of: [UTType.fileURL], isTargeted: $isTargeted) { providers in
			guard let provider = providers.first else { return false }
			_ = provider.loadObject(ofClass: URL.self) { loadedUrl, error in
				if let loadedUrl = loadedUrl {
					let ext = loadedUrl.pathExtension.lowercased()
					if allowedExtensions.isEmpty || allowedExtensions.contains(ext) {
						XMain.execute {
							onFileSelected(loadedUrl)
						}
					}
				}
			}
			return true
		}
		.onAppear {
			loadThumbnail()
		}
		.onChange(of: url) { _ in
			loadThumbnail()
		}
	}
	
	private func placeholderIconName(_ type: BBAECompField.FieldType) -> String {
		switch type {
		case .image: return "photo"
		case .video: return "video"
		case .audio: return "music.note"
		case .vectorAI: return "doc.richtext"
		default: return "doc"
		}
	}
	
	private func loadThumbnail() {
		guard let url = url else {
			thumbnail = nil
			return
		}
		let currentLoadId = UUID()
		loadId = currentLoadId
		
		if type == .audio {
			thumbnail = Draw.getImage("Icn_AudioFile")
			return
		}
		
		Queue.execute {
			let img: NSImage?
			if type == .image || type == .vectorAI {
				let imageSourceOptions = [kCGImageSourceShouldCache: false] as CFDictionary
				if let imageSource = CGImageSourceCreateWithURL(url as CFURL, imageSourceOptions),
				   let downsampledImage = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, [
					kCGImageSourceCreateThumbnailFromImageAlways: true,
					kCGImageSourceShouldCacheImmediately: true,
					kCGImageSourceCreateThumbnailWithTransform: true,
					kCGImageSourceThumbnailMaxPixelSize: 160
				   ] as CFDictionary) {
					img = NSImage(cgImage: downsampledImage, size: .zero)
				} else {
					img = NSImage(contentsOf: url)
				}
			} else if type == .video {
				let generator = UMMovieUtilsImageGenerator(url: url)
				img = generator.getUMImage(at: 0, speculativeExecution: false)?.image
			} else {
				img = nil
			}
			
			XMain.execute {
				if loadId == currentLoadId {
					thumbnail = img
				}
			}
		}
	}
	
	private func browseFile() {
		UMFileDialogs.open(
			title: "Select File",
			message: "Choose file of type: \(type)",
			availableExtensions: allowedExtensions
		) { selectedUrl in
			onFileSelected(selectedUrl)
		}
	}
}

// MARK: - Checkerboard Pattern

struct CheckerboardPattern: View {
    var squareSize: CGFloat = 8
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                Color.black.opacity(0.4)
                
                Path { path in
                    let columns = Int(geometry.size.width / squareSize) + 1
                    let rows = Int(geometry.size.height / squareSize) + 1
                    for row in 0..<rows {
                        for col in 0..<columns {
                            if (row + col).isMultiple(of: 2) {
                                path.addRect(CGRect(x: CGFloat(col) * squareSize, 
                                                    y: CGFloat(row) * squareSize, 
                                                    width: squareSize, 
                                                    height: squareSize))
                            }
                        }
                    }
                }
                .fill(Color.white.opacity(0.4))
            }
        }
    }
}

