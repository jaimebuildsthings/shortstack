// swift-tools-version:6.0
// Only for the tests: "swift test". The install script builds the apps without it.

import PackageDescription

let package = Package(
  name: "shortstack",
  platforms: [.macOS(.v14)],
  targets: [
    .executableTarget(name: "Daemon", path: "src/daemon"),
    .executableTarget(name: "Windows", path: "src/windows"),
    .testTarget(name: "DaemonTests", dependencies: ["Daemon"], path: "tests/daemon"),
    .testTarget(name: "WindowsTests", dependencies: ["Windows"], path: "tests/windows"),
  ],
  // As swiftc builds them in the install script
  swiftLanguageModes: [.v5]
)
