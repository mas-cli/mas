//
// MASTests+CatalogApp.swift
// mas
//
// Copyright © 2020 mas-cli. All rights reserved.
//

private import Foundation
@testable private import mas
private import ObjectiveC
internal import Testing

private extension MASTests {
	@Test
	func `parses catalog app from things that go bump JSON`() async throws {
		let actual = try await consequencesOf(try decode(CatalogApp.self, fromResource: "things-lookup").adamID)
		let expected = Consequences(ADAMID(1_472_954_003))
		#expect(actual == expected)
	}

	@Test
	func `iTunes searches for slack`() async throws {
		let actual = try await consequencesOf(
			try await Environment.$current.withValue(.init { _ in (try .init(fromResource: "slack"), .init()) }) {
				try await search(for: "slack").count
			},
		)
		let expected = Consequences(39)
		#expect(actual == expected)
	}

	@Test
	func `looks up slack`() async throws {
		let adamID = ADAMID(803_453_959)
		let actual = try await consequencesOf(
			try await Environment.$current.withValue(.init { _ in (try .init(fromResource: "slack-lookup"), .init()) }) {
				try await lookup(appID: .adamID(adamID))
			},
		)
		#expect(actual.error == nil)
		#expect(actual.stdout.isEmpty)
		#expect(actual.stderr.isEmpty)
		let catalogApp = try #require(actual.value)
		#expect(catalogApp.adamID == adamID)
		#expect(catalogApp.appStorePageURLString == "https://apps.apple.com/us/app/slack-for-desktop/id803453959?mt=12")
		#expect(catalogApp.minimumOSVersion == "10.9")
		#expect(catalogApp.name == "Slack")
		#expect(catalogApp.sellerURLString == "https://slack.com")
		#expect(catalogApp.version == "3.3.3")
	}

	@Test(arguments: [429, 503])
	func `lookup reports HTTP errors without falling back`(statusCode: Int) async {
		_ = await confirmation { requested in
			await #expect {
				try await Environment.$current.withValue(.init { url in
					requested()
					let data = statusCode == 429 ? Data("{}".utf8) : try Data(fromResource: "slack-lookup")
					let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)
					return (data, try #require(response))
				}) {
					try await lookup(appID: .adamID(803_453_959))
				}
			} throws: { error in
				String(describing: error) == "App Store catalog request failed (HTTP \(statusCode))"
			}
		}
	}

	@Test
	func `lookup falls back after an empty successful response`() async {
		_ = await confirmation(expectedCount: 2) { requested in
			await #expect {
				try await Environment.$current.withValue(.init { url in
					requested()
					let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)
					return (.init(#"{"resultCount":0,"results":[]}"#.utf8), try #require(response))
				}) {
					try await lookup(appID: .adamID(1))
				}
			} throws: { error in
				if case MASError.unknownAppID = error { true } else { false }
			}
		}
	}
}
