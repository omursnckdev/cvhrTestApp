//
//  ProblemLogSheet.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI

// MARK: - Problem Log Sheet
struct ProblemLogSheet: View {
    @Environment(\.dismiss) var dismiss

    let problemLog: [ProblemEntry]
    let onAdd: (ProblemEntry) -> Void

    @State private var showingAddEntry = false

    var body: some View {
        NavigationView {
            List {
                if problemLog.isEmpty {
                    VStack(spacing: 20) {
                        Image(systemName: "checkmark.circle")
                            .font(.system(size: 60))
                            .foregroundColor(.green)

                        Text("No Problems Logged")
                            .font(.title3)
                            .fontWeight(.semibold)

                        Text("Tap + to add a problem entry")
                            .font(.subheadline)
                            .foregroundColor(.gray)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(problemLog) { entry in
                        ProblemEntryRow(entry: entry)
                    }
                }
            }
            .navigationTitle("Problem Log")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddEntry = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddEntry) {
                AddProblemEntrySheet(
                    itemNumber: problemLog.count + 1,
                    onAdd: { entry in
                        onAdd(entry)
                        showingAddEntry = false
                    }
                )
            }
        }
    }
}

// MARK: - Problem Entry Row
struct ProblemEntryRow: View {
    let entry: ProblemEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Item #\(entry.itemNumber)")
                    .font(.headline)

                Spacer()

                if entry.isResolved {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                } else {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundColor(.orange)
                }
            }

            Text(entry.description)
                .font(.body)

            HStack {
                Label(entry.responsibility, systemImage: "person")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                if let deadline = entry.deadline {
                    Label(
                        deadline.formatted(date: .abbreviated, time: .omitted),
                        systemImage: "calendar"
                    )
                    .font(.caption)
                    .foregroundColor(.secondary)
                }
            }

            if !entry.approval.isEmpty {
                Text("Approved by: \(entry.approval)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add Problem Entry Sheet
struct AddProblemEntrySheet: View {
    @Environment(\.dismiss) var dismiss

    let itemNumber: Int
    let onAdd: (ProblemEntry) -> Void

    @State private var description = ""
    @State private var responsibility = ""
    @State private var deadline = Date()
    @State private var approval = ""
    @State private var hasDeadline = false

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Problem Details")) {
                    Text("Item #\(itemNumber)")
                        .font(.headline)

                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                Section(header: Text("Responsibility")) {
                    TextField("Assigned To", text: $responsibility)
                }

                Section(header: Text("Deadline")) {
                    Toggle("Set Deadline", isOn: $hasDeadline)

                    if hasDeadline {
                        DatePicker(
                            "Deadline",
                            selection: $deadline,
                            displayedComponents: .date
                        )
                    }
                }

                Section(header: Text("Approval")) {
                    TextField("Approved By", text: $approval)
                }
            }
            .navigationTitle("Add Problem")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        let entry = ProblemEntry(
                            itemNumber: itemNumber,
                            description: description,
                            responsibility: responsibility,
                            deadline: hasDeadline ? deadline : nil,
                            approval: approval
                        )
                        onAdd(entry)
                    }
                    .disabled(description.isEmpty)
                }
            }
        }
    }
}
