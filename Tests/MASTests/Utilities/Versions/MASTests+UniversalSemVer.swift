//
// MASTests+UniversalSemVer.swift
// mas
//
// Copyright © 2026 mas-cli. All rights reserved.
//

private import Foundation
@testable private import mas
internal import Testing

private extension MASTests {
	@Test(arguments: [
		("1.09.1", "1.9.2"),
		("1.09", "1.9.1"),
		("1.09.1+3", "1.9.2+2"),
		("1.0-rc.02.1", "1.0-rc.2.2"),
		("1+02.1", "1+2.2"),
	])
	func `compares past equal numeric elements`(lower: String, higher: String) {
		let lower = UniversalSemVer(rawValue: lower)
		let higher = UniversalSemVer(rawValue: higher)
		#expect(lower.compareSemVerAndBuild(to: higher) == .orderedAscending)
		#expect(higher.compareSemVerAndBuild(to: lower) == .orderedDescending)
	}

	@Test(arguments: ["1.9.1", "1.09.1", "1.9.1.0", "1.9.1.00"])
	func `ignores numeric padding & trailing zeros`(version: String) {
		let version = UniversalSemVer(rawValue: version)
		#expect(version.compareSemVerAndBuild(to: "1.9.1") == .orderedSame)
		#expect(version.compareSemVerAndBuild(to: "1.9.1.0") == .orderedSame)
	}
}
