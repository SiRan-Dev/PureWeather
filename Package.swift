// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "PureWeather",
    platforms: [
        // 只支持 iOS 26 及以上，全面使用 Liquid Glass
        .iOS("26.0"),
    ],
    products: [
        // xtool 要求有且只有一个 library product 代表主 App
        .library(
            name: "PureWeather",
            targets: ["PureWeather"]
        ),
    ],
    targets: [
        // 纯逻辑层：只依赖 Foundation，可以在 Linux 上 swift test
        .target(
            name: "PureWeatherCore",
            resources: [
                .copy("Resources/ChinaDistricts.json"),
            ]
        ),
        // 界面层
        .target(
            name: "PureWeather",
            dependencies: ["PureWeatherCore"]
        ),
    ]
)
