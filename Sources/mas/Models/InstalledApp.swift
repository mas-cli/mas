//
// InstalledApp.swift
// mas
//
// Copyright © 2018 mas-cli. All rights reserved.
//

private import CoreFoundation
private import CoreServices
private import Foundation
internal import JSONAST
private import JSONParsing
private import ObjectiveC
private import Subprocess
private import System // swiftlint:disable:this unused_import

struct InstalledApp {
	let adamID: ADAMID
	let bundleID: String
	let name: String
	let path: String
	let version: String

	private let jsonObjectRaw: JSON.Object
	private let lazyJSONObject: Lazy<JSON.Object>
	private let lazyJSON: Lazy<String>

	var jsonObject: JSON.Object {
		lazyJSONObject.value
	}

	fileprivate init(for valueByAttribute: [String: Any]) {
		adamID = valueByAttribute["kMDItemAppStoreAdamID"] as? ADAMID ?? 0
		bundleID = .init(describing: valueByAttribute[NSMetadataItemCFBundleIdentifierKey] ?? "")
		name = .init(describing: valueByAttribute["_kMDItemDisplayNameWithExtensions"] ?? "").removingSuffix(".app")
		path = valueByAttribute[NSMetadataItemPathKey].map { URL(folderPath: .init(describing: $0)).canonicalFilePath }
			?? ""
		version = .init(describing: valueByAttribute[NSMetadataItemVersionKey] ?? "")

		jsonObjectRaw = .init(valueByAttribute.map { (.init(rawValue: $0.key), .init(for: $0.value)) })
		let jsonObjectRaw = jsonObjectRaw
		let name = name
		lazyJSONObject = .init(
			.init(
				(jsonObjectRaw.fields.map { ($0.normalized, $1) } + [("name", .string(name))])
					.sorted(using: KeyPathComparator(\.0.rawValue, comparator: NumericStringComparator.forward)),
			),
		)
		let lazyJSONObject = lazyJSONObject
		lazyJSON = .init(.init(lazyJSONObject.value))
	}

	/// Creates an instance from the app folder instead of from Spotlight.
	///
	/// - Parameters:
	///   - path: The path of the app folder.
	///   - valueByAttribute: Additional Spotlight attributes for the app.
	fileprivate init?(path: String, valueByAttribute: [String: Any] = .init()) {
		let url = URL(folderPath: path)
		guard let adamID = (try? Data(contentsOf: url.receiptURL))?.receiptPayload?.receiptADAMID else {
			MAS.printer.warning("Failed to read the App Store receipt of", path)
			return nil
		}

		let bundle = Bundle(url: url)
		self.init(
			for: valueByAttribute.merging(
				[
					"kMDItemAppStoreAdamID": adamID,
					NSMetadataItemCFBundleIdentifierKey: bundle?.bundleIdentifier,
					"_kMDItemDisplayNameWithExtensions":
						"\(FileManager.default.displayName(atPath: path).removingSuffix(".app")).app",
					NSMetadataItemPathKey: path,
					NSMetadataItemVersionKey:
						bundle?.infoDictionary?["CFBundleShortVersionString"] ?? bundle?.infoDictionary?["CFBundleVersion"],
				]
				.compactMapValues(\.self),
			) { $1 },
		)
	}

	func matches(_ appID: AppID) -> Bool {
		switch appID {
		case let .adamID(adamID):
			self.adamID == adamID
		case let .bundleID(bundleID):
			self.bundleID == bundleID
		}
	}
}

extension InstalledApp: CustomStringConvertible {
	var description: String {
		lazyJSON.value
	}
}

private extension JSON.Node {
	init(for value: Any?) {
		self = switch value {
		case let jsonNode as Self:
			jsonNode
		case let number as NSNumber: // swiftlint:disable:this legacy_objc_type
			number === kCFBooleanTrue || number === kCFBooleanFalse
				? .bool(number.boolValue)
				: .init(.init(describing: number)) ?? .null
		case let date as Date:
			.string(date.formatted(.iso8601))
		case let data as Data:
			data.isEmpty // swiftlint:disable:next void_function_in_ternary
				? .string("")
				: {
					var hex = "0x"
					hex.reserveCapacity(2 + data.count * 2)
					return .string(
						data.reduce(into: hex) { hex, byte in
							let byteHex = String(byte, radix: 16)
							if byteHex.count < 2 {
								hex += "0"
							}
							hex += byteHex
						},
					)
				}()
		case let array as [Any?]:
			.array(.init(array.map { .init(for: $0) }))
		default:
			value.map { .string(.init(describing: $0)) } ?? .null
		}
	}
}

private extension JSON.Key {
	var normalized: Self {
		switch rawValue {
		case NSMetadataItemCFBundleIdentifierKey:
			"bundleID"
		case "_kMDItemDisplayNameWithExtensions":
			"displayNameWithExtensions"
		case "_kMDItemEngagementData":
			"engagementData"
		case "_kMDItemRecentOutOfSpotlightEngagementDates":
			"recentOutOfSpotlightEngagementDates"
		case "kMDItemAlternateNames":
			"alternateNames"
		case "kMDItemAppStoreAdamID":
			"adamID"
		case "kMDItemAppStoreCategory":
			"category"
		case "kMDItemAppStoreCategoryType":
			"categoryType"
		case "kMDItemAppStoreHasMetadataPlist":
			"hasMetadataPlist"
		case "kMDItemAppStoreHasReceipt":
			"hasReceipt"
		case "kMDItemAppStoreInstallerVersionID":
			"installerVersionID"
		case "kMDItemAppStoreIsAppleSigned":
			"isAppleSigned"
		case "kMDItemAppStoreParentalControls":
			"parentalControls"
		case "kMDItemAppStorePurchaseDate":
			"purchaseDate"
		case "kMDItemAppStoreReceiptIsMachineLicensed":
			"receiptIsMachineLicensed"
		case "kMDItemAppStoreReceiptIsRevoked":
			"receiptIsRevoked"
		case "kMDItemAppStoreReceiptIsVPPLicensed":
			"receiptIsVPPLicensed"
		case "kMDItemAppStoreReceiptType":
			"receiptType"
		case NSMetadataItemContentCreationDateKey:
			"contentCreationDate"
		case "kMDItemContentCreationDate_Ranking":
			"contentCreationDate_Ranking"
		case NSMetadataItemContentModificationDateKey:
			"contentModificationDate"
		case NSMetadataItemContentTypeKey:
			"contentType"
		case NSMetadataItemContentTypeTreeKey:
			"contentTypeTree"
		case NSMetadataItemCopyrightKey:
			"copyright"
		case NSMetadataItemDateAddedKey:
			"dateAdded"
		case NSMetadataItemDescriptionKey:
			"description"
		case NSMetadataItemDisplayNameKey:
			"displayName"
		case "kMDItemDocumentIdentifier":
			"documentIdentifier"
		case NSMetadataItemExecutableArchitecturesKey:
			"executableArchitectures"
		case NSMetadataItemExecutablePlatformKey:
			"executablePlatform"
		case NSMetadataItemFSContentChangeDateKey:
			"fileSystemContentChangeDate"
		case NSMetadataItemFSCreationDateKey:
			"fileSystemCreationDate"
		case "kMDItemFSCreatorCode":
			"fileSystemCreatorCode"
		case "kMDItemFSFinderFlags":
			"fileSystemFinderFlags"
		case "kMDItemFSHasCustomIcon":
			"fileSystemHasCustomIcon"
		case "kMDItemFSInvisible":
			"fileSystemInvisible"
		case "kMDItemFSIsExtensionHidden":
			"fileSystemIsExtensionHidden"
		case "kMDItemFSIsStationery":
			"fileSystemIsStationery"
		case "kMDItemFSLabel":
			"fileSystemLabel"
		case NSMetadataItemFSNameKey:
			"fileSystemName"
		case "kMDItemFSNodeCount":
			"fileSystemNodeCount"
		case "kMDItemFSOwnerGroupID":
			"fileSystemOwnerGroupID"
		case "kMDItemFSOwnerUserID":
			"fileSystemOwnerUserID"
		case NSMetadataItemFSSizeKey:
			"fileSystemSize"
		case "kMDItemFSTypeCode":
			"fileSystemTypeCode"
		case "kMDItemInterestingDate_Ranking":
			"interestingDate_Ranking"
		case NSMetadataItemKeywordsKey:
			"keywords"
		case NSMetadataItemKindKey:
			"kind"
		case NSMetadataItemLastUsedDateKey:
			"lastUsedDate"
		case "kMDItemLastUsedDate_Ranking":
			"lastUsedDate_Ranking"
		case "kMDItemLogicalSize":
			"logicalSize"
		case "kMDItemPhysicalSize":
			"physicalSize"
		case "kMDItemUseCount":
			"useCount"
		case "kMDItemUsedDates":
			"usedDates"
		case NSMetadataItemVersionKey:
			"version"
		default:
			.init(
				rawValue: rawValue.replacing(keyRegex) { match in
					let output = match.output
					return output.1?.isEmpty == false ? "fileSystem" : output.2?.lowercased() ?? ""
				},
			)
		}
	}
}

private extension URL {
	var canonicalFilePath: String {
		(try? resourceValues(forKeys: [.canonicalPathKey]))?.canonicalPath ?? filePath
	}

	var receiptURL: Self {
		appending(path: "Contents/_MASReceipt/receipt", directoryHint: .notDirectory)
	}

	var installedAppURLs: [Self] {
		FileManager.default
			.enumerator(at: self, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])
			.map { enumerator in
				enumerator.compactMap { item in
					guard
						let url = item as? Self,
						url.pathExtension == "app",
						(try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
					else {
						return Self?.none
					}

					enumerator.skipDescendants()
					return try? url.receiptURL
						.resourceValues(forKeys: [.fileSizeKey])
						.fileSize
						.flatMap { $0 > 0 ? url : nil }
				}
			}
			?? .init()
	}
}

private extension Date {
	var startOfUTCDay: Self {
		.init(timeIntervalSince1970: (timeIntervalSince1970 / 86400).rounded(.down) * 86400)
	}
}

private extension [String: Any] {
	/// The value for the best matching preferred language, falling back to the
	/// unlocalized value, whose key is the empty string.
	var localizedValue: Any? {
		let languages = Locale.preferredLanguages
		return Bundle.preferredLocalizations(from: keys.filter { !$0.isEmpty }, forPreferences: languages)
			.first { localization in
				languages.contains { language in
					Locale(identifier: language).language.languageCode == Locale(identifier: localization).language.languageCode
				}
			}
			.flatMap { self[$0] }
			?? self[""]
	}
}

func installedApps(
	withAppIDs appIDs: [AppID],
	withFullJSON: Bool,
	unresolvedAppIDHandler handleUnresolvedAppID: (AppID) -> Void,
) async -> [InstalledApp] {
	let installedApps = await installedApps(matching: appIDs, withFullJSON: withFullJSON)
	for appID in appIDs where !installedApps.contains(where: { $0.matches(appID) }) {
		handleUnresolvedAppID(appID)
	}
	return appIDs.isEmpty ? installedApps.filter { $0.adamID != 0 } : installedApps // Remove TestFlight apps
}

func installedApps(matching appIDs: [AppID], withFullJSON: Bool) async -> [InstalledApp] {
	let indexedApps = await indexedInstalledApps(matching: appIDs, withFullJSON: withFullJSON)
	return (
		indexedApps
			+ (await unindexedInstalledApps(
				matching: appIDs,
				withFullJSON: withFullJSON,
				indexedAppPathSet: .init(indexedApps.map(\.path)),
			)),
	)
	.sorted(using: KeyPathComparator(\.name, comparator: .localizedStandard))
}

/// Finds, without using the Spotlight index, installed apps that Spotlight did
/// not find because it is disabled, incomplete, or unresponsive.
private func unindexedInstalledApps(
	matching appIDs: [AppID],
	withFullJSON: Bool,
	indexedAppPathSet: Set<String>,
) async -> [InstalledApp] {
	let unindexedApps = Set(applicationsFolderURLs.flatMap(\.installedAppURLs).map(\.canonicalFilePath))
		.subtracting(indexedAppPathSet)
		.sorted()
		.compactMap { InstalledApp(path: $0) }
		.filter { appIDs.isEmpty || appIDs.contains(where: $0.matches) }

	if !["1", "true", "yes"].contains(ProcessInfo.processInfo.environment["MAS_NO_AUTO_INDEX"]?.lowercased()) {
		// If Spotlight is disabled, no MDItem can be created, so there is no index to update
		let indexablePaths = unindexedApps.map(\.path).filter { MDItemCreate(nil, $0 as CFString) != nil }
		if !indexablePaths.isEmpty {
			// Not run via Subprocess, which can deadlock if mas exits before a subprocess finishes
			let process = Process()
			process.executableURL = .init(filePath: "/usr/bin/mdimport", directoryHint: .notDirectory)
			process.arguments = indexablePaths
			process.standardOutput = FileHandle.nullDevice
			process.standardError = FileHandle.nullDevice
			do {
				try process.run()
			} catch {
				MAS.printer.warning("Failed to index apps in Spotlight", error: error)
			}
		}
	}

	return withFullJSON
		? await unindexedApps.concurrentCompactMap { unindexedApp in
			do {
				return .init(
					path: unindexedApp.path,
					valueByAttribute: try await importedValueByAttribute(for: unindexedApp.path),
				)
			} catch {
				MAS.printer.warning("Failed to read all metadata of", unindexedApp.path, error: error)
				return unindexedApp
			}
		}
		: unindexedApps
}

/// The attributes that Spotlight would index for the app at the given path.
///
/// `mdimport -t` runs the Spotlight importer without using the index, so it works
/// even if indexing is disabled. The only attributes missing are those that
/// Spotlight derives from app usage, e.g., the last used date.
private func importedValueByAttribute(for path: String) async throws -> [String: Any] {
	async let folderSizes = URL(folderPath: path).folderSizes
	let output = try await run(
		.path("/usr/bin/mdimport"),
		"-t",
		"-d2",
		path,
		errorMessage: "Failed to import the Spotlight data for \(path)",
	)
	.outString
	guard
		let propertyListStartIndex = output.firstRange(of: "\n{")?.lowerBound,
		let importedValueByKey = try unsafe PropertyListSerialization
			.propertyList(from: .init(output[propertyListStartIndex...].utf8), format: nil) as? [String: Any]
	else {
		throw MASError.error("Failed to parse the Spotlight data for \(path)", cause: output)
	}

	var valueByAttribute = [String: Any]()
	for (key, value) in importedValueByKey where value as? String != "<null>" {
		if let attribute = attributeByImportedKey[key] ?? (key.hasPrefix("kMDItem") ? key : nil) {
			valueByAttribute[attribute] = attributeValue(for: value, of: attribute)
		}
	}
	for attribute in [
		NSMetadataItemContentCreationDateKey,
		NSMetadataItemContentModificationDateKey,
		NSMetadataItemDateAddedKey,
	] {
		valueByAttribute["\(attribute)_Ranking"] = (valueByAttribute[attribute] as? Date)?.startOfUTCDay
	}
	valueByAttribute["kMDItemInterestingDate_Ranking"] =
		valueByAttribute["\(NSMetadataItemContentModificationDateKey)_Ranking"]
	if let finderFlags = valueByAttribute["kMDItemFSFinderFlags"] as? Int {
		// Spotlight omits the custom icon & stationery attributes if they are false
		valueByAttribute["kMDItemFSHasCustomIcon"] = finderFlags & 0x0400 == 0 ? nil : true
		valueByAttribute["kMDItemFSInvisible"] = finderFlags & 0x4000 != 0
		valueByAttribute["kMDItemFSIsStationery"] = finderFlags & 0x0800 == 0 ? nil : true
	}
	// Unlike mdimport, honors the user setting to show all file extensions
	valueByAttribute[NSMetadataItemDisplayNameKey] = FileManager.default.displayName(atPath: path)
	let (logicalSize, physicalSize) = await folderSizes
	valueByAttribute[NSMetadataItemFSSizeKey] = logicalSize
	valueByAttribute["kMDItemLogicalSize"] = logicalSize
	valueByAttribute["kMDItemPhysicalSize"] = physicalSize
	return valueByAttribute
}

/// Converts a value output by `mdimport`, which outputs all scalars as strings,
/// to the type that Spotlight uses for the attribute.
private func attributeValue(for value: Any, of attribute: String) -> Any? {
	if let valueByLocalization = value as? [String: Any] {
		return valueByLocalization.localizedValue
	}
	guard let string = value as? String else {
		return value
	}

	return if attribute.contains("Date") {
		try? Date.ISO8601FormatStyle(dateTimeSeparator: .space).parse(string.replacing(" +0000", with: "Z"))
	} else if attribute.contains(booleanAttributeRegex) {
		string == "1"
	} else if
		attribute == "kMDItemDocumentIdentifier"
		|| attribute.hasPrefix("kMDItemFS") && attribute != NSMetadataItemFSNameKey
	{
		Int(string)
	} else {
		string
	}
}

@MainActor
private func indexedInstalledApps(matching appIDs: [AppID], withFullJSON: Bool) async -> [InstalledApp] {
	let query = NSMetadataQuery()
	let predicates = appIDs.map { appID in
		switch appID {
		case let .adamID(adamID): // swiftlint:disable:next legacy_objc_type
			NSPredicate(format: "kMDItemAppStoreAdamID = %@", NSNumber(value: adamID))
		case let .bundleID(bundleID):
			NSPredicate(format: "kMDItemCFBundleIdentifier = %@", bundleID)
		}
	}
	query.predicate = switch predicates.count {
	case 0:
		.init(format: "kMDItemAppStoreAdamID LIKE '*'")
	case 1:
		predicates[0]
	default:
		NSCompoundPredicate(orPredicateWithSubpredicates: predicates)
	}
	query.searchScopes = applicationsFolderURLs
	let notifications = NotificationCenter.default.notifications(named: .NSMetadataQueryDidFinishGathering, object: nil)
	guard query.start() else {
		return .init()
	}

	// If Spotlight is broken, the query might never finish, so use whatever was found by the deadline
	Task {
		try? await Task.sleep(for: .seconds(10))
		NotificationCenter.default.post(name: .NSMetadataQueryDidFinishGathering, object: query)
	}
	for await notification in notifications where (notification.object as? NSMetadataQuery) === query {
		break
	}
	query.stop()
	return query.results.compactMap { result in
		(result as? NSMetadataItem)
			.flatMap { item in
				item.values(
					forAttributes: withFullJSON
						? item.attributes + [NSMetadataItemPathKey]
						: [
							"kMDItemAppStoreAdamID",
							NSMetadataItemCFBundleIdentifierKey,
							"_kMDItemDisplayNameWithExtensions",
							NSMetadataItemPathKey,
							NSMetadataItemVersionKey,
						],
				)
			}
			.map(InstalledApp.init)
	}
}

private let attributeByImportedKey = [
	"_kMDItemContentChangeDate": NSMetadataItemFSContentChangeDateKey,
	"_kMDItemCreationDate": NSMetadataItemFSCreationDateKey,
	"_kMDItemCreatorCode": "kMDItemFSCreatorCode",
	"_kMDItemFileName": NSMetadataItemFSNameKey,
	"_kMDItemFinderFlags": "kMDItemFSFinderFlags",
	"_kMDItemFinderLabel": "kMDItemFSLabel",
	"_kMDItemIsExtensionHidden": "kMDItemFSIsExtensionHidden",
	"_kMDItemNodeCount": "kMDItemFSNodeCount",
	"_kMDItemOwnerGroupID": "kMDItemFSOwnerGroupID",
	"_kMDItemOwnerUserID": "kMDItemFSOwnerUserID",
	"_kMDItemTypeCode": "kMDItemFSTypeCode",
]

private let booleanAttributeRegex = /(?:Has|Is)\p{Upper}/

// swiftformat:disable:next docComments
// editorconfig-checker-disable-next-line
private let keyRegex = /^_?kMDItem(?:(FS)|(?:AppStore)?(\p{Upper}(?=\p{Lower})|\p{Upper}+(?=$|\p{Upper}\p{Lower}))?)?/
