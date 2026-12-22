//
// MASTests+MAS.List.swift
// mas
//
// Copyright © 2018 mas-cli. All rights reserved.
//

private import ArgumentParser
@testable private import mas
internal import Testing

private extension MASTests {
	@Test
	func `lists apps`() async throws {
		let actual = try await consequencesOf(try MAS.main(try MAS.List.parse(.init())) { $0.run(installedApps: .init()) })
		let expected = Consequences(nil, "", "Warning: No installed apps found\n")
		#expect(actual == expected)
	}
}
