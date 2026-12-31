// swift-tools-version:5.3

import PackageDescription

let package = Package(
	name: "Alderis",
	platforms: [
		.iOS(.v12)
	],
	products: [
		.library(name: "Alderis", targets: ["Alderis"]),
	],
	targets: [
		.target(name: "Alderis",
                path: "Alderis",
                exclude: ["Info.plist"],
                resources: [
                    .process("Assets.xcassets")
                ])
	]
)
