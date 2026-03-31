// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "PhotoGenerator",
    dependencies: [
        .package(url: "https://github.com/firebase/firebase-ios-sdk", from: "10.24.0")
    ],
    targets: [
        .executableTarget(
            name: "PhotoGenerator",
            dependencies: [
                .product(name: "FirebaseStorage", package: "firebase-ios-sdk"),
                .product(name: "FirebaseFirestore", package: "firebase-ios-sdk"),
                .product(name: "FirebaseFirestoreSwift", package: "firebase-ios-sdk")
            ]
        )
    ]
)

//# 1. Create the package
//mkdir PhotoGenerator
//cd PhotoGenerator                    # ← Enter THIS folder
//
//# 2. Initialize package
//swift package init --name PhotoGenerator --type executable
//
//# 3. Edit Package.swift (add Firebase dependencies)
//# Edit Sources/PhotoGenerator/main.swift (add your code)
//
//# 4. Run from HERE (where Package.swift lives)
//swift run                           # Debug
//swift build -c release
//./.build/release/PhotoGenerator     # Release


// Verify you're in right folder
//pwd                          # Should show /path/to/PhotoGenerator
//ls -la | grep Package.swift  # Should show Package.swift
