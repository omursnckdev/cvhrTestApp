//
//  ContentView.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI

// MARK: - Content View
struct ContentView: View {
    @EnvironmentObject var authManager: AuthManager

    var body: some View {
        Group {
            if authManager.isAuthenticated, let userId = authManager.currentUserId {
                FormListView(userId: userId)
            } else {
                LoginView()
            }
        }
    }
}

// MARK: - Login View
struct LoginView: View {
    @EnvironmentObject var authManager: AuthManager

    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var error: String?

    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // App Logo/Title
                VStack(spacing: 8) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 80))
                        .foregroundColor(.blue)

                    Text("Inspection Forms")
                        .font(.title)
                        .fontWeight(.bold)

                    Text("Electrical Equipment Inspection")
                        .font(.subheadline)
                        .foregroundColor(.gray)
                }
                .padding(.top, 60)
                .padding(.bottom, 40)

                // Login Form
                VStack(spacing: 16) {
                    TextField("Email", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.emailAddress)
                        .autocapitalization(.none)
                        .keyboardType(.emailAddress)

                    SecureField("Password", text: $password)
                        .textFieldStyle(.roundedBorder)
                        .textContentType(.password)

                    if let error = error {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }

                    Button {
                        Task {
                            await signIn()
                        }
                    } label: {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(.circular)
                                .tint(.white)
                        } else {
                            Text("Sign In")
                                .fontWeight(.semibold)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    .disabled(isLoading || email.isEmpty || password.isEmpty)

                    // Demo mode button
                    Button {
                        // Auto-login for demo
                        authManager.isAuthenticated = true
                        authManager.currentUserId = "demo_user"
                    } label: {
                        Text("Continue as Demo User")
                            .font(.subheadline)
                            .foregroundColor(.blue)
                    }
                }
                .padding(.horizontal, 40)

                Spacer()
            }
            .navigationBarHidden(true)
        }
    }

    private func signIn() async {
        isLoading = true
        error = nil

        do {
            try await authManager.signIn(email: email, password: password)
        } catch {
            self.error = error.localizedDescription
        }

        isLoading = false
    }
}
