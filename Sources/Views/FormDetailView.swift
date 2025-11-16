//
//  FormDetailView.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI
import PDFKit

// MARK: - Form Detail View
struct FormDetailView: View {
    let formId: String
    @ObservedObject var viewModel: FormViewModel

    @State private var showingEquipmentSheet = false
    @State private var showingAttendeesSheet = false
    @State private var showingProblemLogSheet = false
    @State private var showingValidationErrors = false
    @State private var showingExportOptions = false

    var body: some View {
        ZStack {
            if viewModel.isLoading {
                ProgressView("Loading form...")
            } else if let form = viewModel.currentForm {
                formContent(form: form)
            } else {
                Text("Form not found")
            }
        }
        .navigationTitle(viewModel.currentForm?.formType.displayName ?? "Form")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showingEquipmentSheet = true
                    } label: {
                        Label("Equipment Info", systemImage: "info.circle")
                    }

                    Button {
                        showingAttendeesSheet = true
                    } label: {
                        Label("Attendees", systemImage: "person.2")
                    }

                    Button {
                        showingProblemLogSheet = true
                    } label: {
                        Label("Problem Log", systemImage: "exclamationmark.triangle")
                    }

                    Divider()

                    Button {
                        Task {
                            await viewModel.saveForm()
                        }
                    } label: {
                        Label("Save", systemImage: "square.and.arrow.down")
                    }

                    Button {
                        showingExportOptions = true
                    } label: {
                        Label("Export PDF", systemImage: "square.and.arrow.up")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingEquipmentSheet) {
            EquipmentInfoSheet(
                equipmentInfo: viewModel.currentForm?.equipmentInfo ?? EquipmentInfo(),
                onSave: { info in
                    viewModel.updateEquipmentInfo(info)
                    showingEquipmentSheet = false
                }
            )
        }
        .sheet(isPresented: $showingAttendeesSheet) {
            if let form = viewModel.currentForm {
                AttendeesSheet(
                    attendees: form.attendees,
                    onAdd: { attendee in
                        viewModel.addAttendee(attendee)
                    },
                    onRemove: { index in
                        viewModel.removeAttendee(at: index)
                    }
                )
            }
        }
        .sheet(isPresented: $showingProblemLogSheet) {
            if let form = viewModel.currentForm {
                ProblemLogSheet(
                    problemLog: form.problemLog,
                    onAdd: { entry in
                        viewModel.addProblemEntry(entry)
                    }
                )
            }
        }
        .alert("Validation Errors", isPresented: $showingValidationErrors) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.validationErrors.joined(separator: "\n"))
        }
        .confirmationDialog("Export Options", isPresented: $showingExportOptions) {
            Button("Share PDF") {
                Task {
                    await exportAndShare()
                }
            }

            Button("Save to Files") {
                Task {
                    await exportAndSave()
                }
            }

            Button("Cancel", role: .cancel) {}
        }
        .task {
            await viewModel.loadForm(formId: formId)
        }
    }

    @ViewBuilder
    private func formContent(form: InspectionForm) -> some View {
        VStack(spacing: 0) {
            // Progress bar
            FormProgressBar(percentage: form.completionPercentage)

            // PDF View with annotations
            PDFAnnotationView(
                form: form,
                viewModel: viewModel
            )

            // Complete button
            if form.status != .completed {
                Button {
                    Task {
                        await viewModel.completeForm()

                        if !viewModel.validationErrors.isEmpty {
                            showingValidationErrors = true
                        }
                    }
                } label: {
                    Text("Complete Form")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(form.isValid ? Color.green : Color.gray)
                        .cornerRadius(10)
                }
                .padding()
                .disabled(!form.isValid)
            } else {
                HStack {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)

                    Text("Form Completed")
                        .font(.headline)
                        .foregroundColor(.green)
                }
                .padding()
            }
        }
    }

    private func exportAndShare() async {
        guard let pdfData = await viewModel.exportPDF() else { return }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("inspection_form.pdf")

        try? pdfData.write(to: tempURL)

        await MainActor.run {
            let activityVC = UIActivityViewController(
                activityItems: [tempURL],
                applicationActivities: nil
            )

            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first,
               let rootVC = window.rootViewController {
                rootVC.present(activityVC, animated: true)
            }
        }
    }

    private func exportAndSave() async {
        guard let pdfData = await viewModel.exportPDF() else { return }

        let tempURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("inspection_form.pdf")

        try? pdfData.write(to: tempURL)

        // Present document picker to save
        await MainActor.run {
            let documentPicker = UIDocumentPickerViewController(forExporting: [tempURL])

            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first,
               let rootVC = window.rootViewController {
                rootVC.present(documentPicker, animated: true)
            }
        }
    }
}

// MARK: - Form Progress Bar
struct FormProgressBar: View {
    let percentage: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Progress")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Text("\(Int(percentage * 100))%")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))

                    Rectangle()
                        .fill(Color.blue)
                        .frame(width: geometry.size.width * percentage)
                }
            }
            .frame(height: 8)
            .cornerRadius(4)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
    }
}
