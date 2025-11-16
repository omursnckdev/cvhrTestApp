//
//  FormListView.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI

// MARK: - Form List View
struct FormListView: View {
    @StateObject private var viewModel: FormViewModel
    @State private var showingNewFormSheet = false
    @State private var selectedFormType: FormType?
    @State private var selectedFormLevel: FormLevel?

    init(userId: String) {
        _viewModel = StateObject(wrappedValue: FormViewModel(userId: userId))
    }

    var body: some View {
        NavigationView {
            ZStack {
                if viewModel.isLoading {
                    ProgressView("Loading forms...")
                } else {
                    formsList
                }
            }
            .navigationTitle("Inspection Forms")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingNewFormSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingNewFormSheet) {
                NewFormSheet(
                    onCreateForm: { formType, level in
                        Task {
                            await viewModel.createForm(formType: formType, level: level)
                            showingNewFormSheet = false
                        }
                    }
                )
            }
            .alert("Error", isPresented: $viewModel.showError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(viewModel.error ?? "Unknown error")
            }
            .task {
                await viewModel.loadForms()
            }
        }
    }

    private var formsList: some View {
        List {
            if viewModel.forms.isEmpty {
                emptyState
            } else {
                ForEach(groupedForms.keys.sorted(), id: \.self) { formType in
                    Section(header: Text(formType.displayName)) {
                        ForEach(groupedForms[formType] ?? []) { form in
                            FormRowView(form: form, viewModel: viewModel)
                        }
                    }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 60))
                .foregroundColor(.gray)

            Text("No Forms Yet")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Tap + to create your first inspection form")
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .listRowBackground(Color.clear)
    }

    private var groupedForms: [FormType: [InspectionForm]] {
        Dictionary(grouping: viewModel.forms, by: { $0.formType })
    }
}

// MARK: - Form Row View
struct FormRowView: View {
    let form: InspectionForm
    @ObservedObject var viewModel: FormViewModel

    @State private var isLocked = false

    var body: some View {
        NavigationLink {
            FormDetailView(formId: form.id ?? "", viewModel: viewModel)
        } label: {
            HStack(spacing: 15) {
                // Status indicator
                Circle()
                    .fill(statusColor)
                    .frame(width: 12, height: 12)

                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("\(form.formType.displayName) - \(form.level.displayName)")
                            .font(.headline)

                        if isLocked {
                            Image(systemName: "lock.fill")
                                .foregroundColor(.gray)
                                .font(.caption)
                        }
                    }

                    Text(form.equipmentInfo.name.isEmpty ? "No equipment name" : form.equipmentInfo.name)
                        .font(.subheadline)
                        .foregroundColor(.gray)

                    HStack {
                        Text(form.status.displayName)
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Spacer()

                        Text("\(Int(form.completionPercentage * 100))% complete")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                // Completion indicator
                if form.status == .completed {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                        .font(.title3)
                }
            }
            .padding(.vertical, 8)
        }
        .disabled(isLocked)
        .opacity(isLocked ? 0.5 : 1.0)
        .task {
            // Check if form is locked
            if form.level == .l2 {
                isLocked = await checkIfLocked()
            }
        }
    }

    private var statusColor: Color {
        switch form.status {
        case .notStarted:
            return .gray
        case .inProgress:
            return .orange
        case .completed:
            return .green
        }
    }

    private func checkIfLocked() async -> Bool {
        do {
            let isL1Completed = try await FirebaseService.shared.isL1Completed(
                for: form.userId,
                formType: form.formType
            )
            return !isL1Completed
        } catch {
            return true
        }
    }
}

// MARK: - New Form Sheet
struct NewFormSheet: View {
    @Environment(\.dismiss) var dismiss

    @State private var selectedFormType: FormType = .trafo
    @State private var selectedLevel: FormLevel = .l1

    let onCreateForm: (FormType, FormLevel) -> Void

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Form Type")) {
                    Picker("Type", selection: $selectedFormType) {
                        ForEach(FormType.allCases, id: \.self) { type in
                            Text(type.displayName).tag(type)
                        }
                    }
                    .pickerStyle(.menu)
                }

                Section(header: Text("Level")) {
                    Picker("Level", selection: $selectedLevel) {
                        ForEach(FormLevel.allCases, id: \.self) { level in
                            Text(level.displayName).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    Button("Create Form") {
                        onCreateForm(selectedFormType, selectedLevel)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("New Form")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
        }
    }
}
