//
// MAS.List.swift
// mas
//
// Copyright © 2015 mas-cli. All rights reserved.
//

internal import ArgumentParser

extension MAS {
	/// Lists all apps installed from the App Store.
	struct List: AsyncParsableCommand {
		static let configuration = CommandConfiguration(
			abstract: "List apps installed from the App Store",
		)

		@OptionGroup
		private var outputFormatOptionGroup: OutputFormatOptionGroup
		@OptionGroup
		private var installedAppsOptionGroup: InstalledAppsOptionGroup

		func run() async {
			run(
				installedApps: // swiftformat:disable:next indent
					await installedAppsOptionGroup.installedApps(withFullJSON: outputFormatOptionGroup.shouldOutputJSON),
			)
		}

		func run(installedApps: [InstalledApp]) {
			guard !installedApps.isEmpty else {
				printer.warning("No installed apps found")
				return
			}

			outputFormatOptionGroup.info(installedApps.map(String.init).joined(separator: "\n"))
		}
	}
}
