//
//  InspectionFormsApp.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI
import FirebaseCore

// MARK: - Main App
@main
struct InspectionFormsApp: App {
    @StateObject private var authManager = AuthManager()

    init() {
        // Configure Firebase
        FirebaseApp.configure()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(authManager)
        }
    }
}

// MARK: - Auth Manager
class AuthManager: ObservableObject {
    @Published var isAuthenticated = false
    @Published var currentUserId: String?

    init() {
        // For demo purposes, create a mock user
        // In production, integrate with FirebaseAuth
        self.isAuthenticated = true
        self.currentUserId = "demo_user_\(UUID().uuidString)"
    }

    func signIn(email: String, password: String) async throws {
        // Implement Firebase Auth sign in
        // For now, just mock it
        self.isAuthenticated = true
        self.currentUserId = "user_\(UUID().uuidString)"
    }

    func signOut() {
        self.isAuthenticated = false
        self.currentUserId = nil
    }
}
