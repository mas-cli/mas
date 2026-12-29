//
// UniversalSemVer.swift
// mas
//
// Copyright © 2026 mas-cli. All rights reserved.
//

private import BigInt
internal import Foundation

struct UniversalSemVer: SemVerSyntax, ExpressibleByStringLiteral {
	let coreElements: [String]
	let prereleaseElements: [String]
	let buildElements: [String]
	let rawValue: String

	init(rawValue: String) {
		guard let match = rawValue.wholeMatch(of: universalSemVerRegex) else {
			preconditionFailure("Failed to match regex \(universalSemVerRegex)")
		}

		coreElements = match.1.elements
		prereleaseElements = match.2.elements
		buildElements = match.3.elements
		self.rawValue = rawValue
	}

	init(stringLiteral value: String) {
		self.init(rawValue: value)
	}
}

private extension BigUInt {
	func compare(to that: Self) -> ComparisonResult {
		self < that ? .orderedAscending : self == that ? .orderedSame : .orderedDescending
	}
}

private extension String {
	func compareSemVerElement(
		to that: Self,
		options mask: CompareOptions = .init(),
		range: Range<Self.Index>? = nil,
		locale: Locale? = nil,
	) -> ComparisonResult {
		let thatInteger = BigUInt(that)
		return BigUInt(self).map { thatInteger.map($0.compare) ?? .orderedAscending }
			?? thatInteger.map { _ in .orderedDescending }
			?? compare(that, options: mask, range: range, locale: locale)
	}
}

private extension [String] {
	func compareSemVerElements(to that: Self) -> ComparisonResult {
		zip(padding(toCount: that.count, with: "0"), that.padding(toCount: count, with: "0"))
			.lazy
			.filter { $0 != $1 }
			.map { $0.compareSemVerElement(to: $1) }
			.first { $0 != .orderedSame }
			?? .orderedSame
	}
}

extension Substring? {
	var elements: [String] {
		map { $0.split(separator: ".") }?.map(String.init) ?? .init()
	}
}

extension Version {
	func compareSemVer(to that: Self) -> ComparisonResult {
		let coreComparison = coreElements.compareSemVerElements(to: that.coreElements)
		return coreComparison != .orderedSame
			? coreComparison
			: prereleaseElements.isEmpty != that.prereleaseElements.isEmpty // swiftformat:disable:next wrap wrapArguments
				? prereleaseElements.isEmpty ? .orderedDescending : .orderedAscending
				: prereleaseElements.compareSemVerElements(to: that.prereleaseElements)
	}

	func compareSemVerAndBuild(to that: Self) -> ComparisonResult {
		let semVerComparison = compareSemVer(to: that)
		return semVerComparison == .orderedSame
			? buildElements.compareSemVerElements(to: that.buildElements)
			: semVerComparison
	}
}

let universalSemVerRegex = /([^-+]*+)?+(?:-([^+]*+))?+(?:\+(.*+))?+/
