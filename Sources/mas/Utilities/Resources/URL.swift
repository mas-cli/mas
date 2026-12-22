//
// URL.swift
// mas
//
// Copyright © 2024 mas-cli. All rights reserved.
//

internal import AppKit
private import Foundation
private import ObjectiveC

extension URL {
	var filePath: String {
		if // swiftformat:disable:this wrap wrapArguments
			let path = // swiftformat:disable:next indent
				unsafe withUnsafeFileSystemRepresentation({ unsafe $0.flatMap(unsafe String.init(validatingCString:)) })
		{
			return path
		}
		let path = path(percentEncoded: false).dropLast { $0 == "/" }
		return path.isEmpty ? "/" : .init(path)
	}

	/// The sizes of all the files in this folder, like Spotlight calculates them.
	var folderSizes: (logical: Int, physical: Int) {
		let keys = Set([URLResourceKey.fileSizeKey, .fileAllocatedSizeKey, .isDirectoryKey])
		return FileManager.default.enumerator(at: self, includingPropertiesForKeys: .init(keys)).map { enumerator in
			enumerator.reduce(into: (0, 0)) { sizes, item in
				if let values = try? (item as? Self)?.resourceValues(forKeys: keys), values.isDirectory != true {
					sizes.0 += values.fileSize ?? 0
					sizes.1 += values.fileAllocatedSize ?? 0
				}
			}
		}
			?? (0, 0)
	}

	init(folderPath path: String, relativeTo base: Self? = nil) {
		self.init(filePath: path, directoryHint: .isDirectory, relativeTo: base)
	}

	func open(configuration: NSWorkspace.OpenConfiguration = .init()) async throws -> NSRunningApplication {
		try await NSWorkspace.shared.open(self, configuration: configuration)
	}
}
