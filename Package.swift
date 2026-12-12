// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Aidente",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Aidente", targets: ["Aidente"]),
        .executable(name: "AidenteReader", targets: ["AidenteReader"]),
        .executable(name: "AidenteControl", targets: ["AidenteControl"]),
        .executable(name: "aidente-cli", targets: ["AidenteCLI"]),
        .executable(name: "aidente-updater", targets: ["AidenteUpdater"]),
    ],
    dependencies: [
        .package(path: "Vendor/Defaults"),
        .package(path: "Vendor/SMCKit"),
    ],
    targets: [
        .target(
            name: "AidenteShared",
            path: "Shared"
        ),
        .target(
            name: "smc_power",
            dependencies: [
                .product(name: "SMCKit", package: "SMCKit")
            ],
            path: "SMCPower"
        ),
        .executableTarget(
            name: "AidenteReader",
            dependencies: [
                "AidenteShared",
                "smc_power",
            ],
            path: "Helper",
            exclude: [
                "HelperProtocol.swift",
                "Info.plist",
            ]
        ),
        .target(
            name: "NativePowerUI",
            path: "ChargingHelper",
            sources: ["NativePowerUI.m"],
            publicHeadersPath: "."
        ),
        .executableTarget(
            name: "AidenteControl",
            dependencies: [
                "AidenteShared",
                "smc_power",
                "NativePowerUI",
                .product(name: "SMCKit", package: "SMCKit"),
            ],
            path: "ChargingHelper",
            exclude: [
                "NativePowerUI.h",
                "NativePowerUI.m",
                "ChargingHelperProtocol.swift",
                "com.aidente.app.control.plist",
            ]
        ),
        .executableTarget(
            name: "Aidente",
            dependencies: [
                "AidenteShared",
                "smc_power",
                .product(name: "Defaults", package: "Defaults"),
            ],
            path: "Aidente",
            exclude: [
                "Assets.xcassets",
                "L10n",
            ]
        ),
        .executableTarget(
            name: "AidenteCLI",
            path: "CLI"
        ),
        .executableTarget(
            name: "AidenteUpdater",
            path: "UpdaterHelper"
        ),
    ]
)
