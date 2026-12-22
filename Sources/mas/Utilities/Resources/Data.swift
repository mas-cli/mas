//
// Data.swift
// mas
//
// Copyright © 2026 mas-cli. All rights reserved.
//

internal import Foundation
private import Security

extension Data {
	/// The payload of the PKCS #7 container that is an App Store receipt.
	var receiptPayload: Self? {
		var decoder = CMSDecoder?.none
		var payload = CFData?.none
		guard
			unsafe CMSDecoderCreate(&decoder) == errSecSuccess,
			let decoder,
			unsafe withUnsafeBytes({ buffer in
				unsafe buffer.baseAddress.map { unsafe CMSDecoderUpdateMessage(decoder, $0, buffer.count) }
			}) == errSecSuccess,
			CMSDecoderFinalizeMessage(decoder) == errSecSuccess,
			unsafe CMSDecoderCopyContent(decoder, &payload) == errSecSuccess
		else {
			return nil
		}

		return payload as Self?
	}

	/// The ADAM ID in a receipt payload, which is a set of attributes that are
	/// each a sequence of type, version & value.
	///
	/// Apple does not document that the ADAM ID is the attribute of type 1.
	var receiptADAMID: ADAMID? {
		asn1Contents.first?.asn1Contents.lazy
			.map(\.asn1Contents)
			.first { $0.count == 3 && $0[0].elementsEqual([1]) }?[2]
			.asn1Contents
			.first?
			.reduce(0) { $0 << 8 | ADAMID($1) }
	}

	/// The contents of each of the consecutive ASN.1 DER elements in this data,
	/// or empty if malformed.
	private var asn1Contents: [Self] {
		var contents = [Self]()
		var remaining = self
		while remaining.popFirst() != nil {
			guard var length = remaining.popFirst().map(Int.init) else {
				return .init()
			}

			if length >= 0x80 {
				let lengthByteCount = length - 0x80
				guard 1...4 ~= lengthByteCount, remaining.count >= lengthByteCount else {
					return .init()
				}

				length = remaining.prefix(lengthByteCount).reduce(0) { $0 << 8 | Int($1) }
				remaining = remaining.dropFirst(lengthByteCount)
			}
			guard remaining.count >= length else {
				return .init()
			}

			contents.append(remaining.prefix(length))
			remaining = remaining.dropFirst(length)
		}
		return contents
	}
}
