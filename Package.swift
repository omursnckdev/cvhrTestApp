// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "InspectionFormsApp",
    platforms: [
        .iOS(.v16)
    ],
    products: [
        .library(
            name: "InspectionFormsApp",
            targets: ["InspectionFormsApp"])
    ],
    dependencies: [
        .package(url: "https://github.com/firebase/firebase-ios-sdk.git", from: "10.18.0")
    ],
    targets: [
        .target(
            name: "InspectionFormsApp",
            dependencies: [
                .product(name: "FirebaseFirestore", package: "firebase-ios-sdk"),
                .product(name: "FirebaseFirestoreSwift", package: "firebase-ios-sdk"),
                .product(name: "FirebaseStorage", package: "firebase-ios-sdk"),
                .product(name: "FirebaseAuth", package: "firebase-ios-sdk")
            ],
            path: "Sources"
        )
    ]
)
