//
//  FormViewModel.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import Foundation
import SwiftUI
import Combine
import PDFKit

// MARK: - Form View Model
@MainActor
class FormViewModel: ObservableObject {

    // MARK: - Published Properties
    @Published var forms: [InspectionForm] = []
    @Published var currentForm: InspectionForm?
    @Published var isLoading = false
    @Published var error: String?
    @Published var showError = false
    @Published var validationErrors: [String] = []

    // PDF Display
    @Published var currentPDFDocument: PDFDocument?
    @Published var currentPageIndex = 0

    // Form editing
    @Published var isDirty = false

    // MARK: - Private Properties
    private let firebaseService = FirebaseService.shared
    private var cancellables = Set<AnyCancellable>()
    private var autoSaveTimer: Timer?
    private let userId: String

    // MARK: - Initialization
    init(userId: String) {
        self.userId = userId
        setupAutoSave()
    }

    // MARK: - Form Loading

    /// Load all forms for the user
    func loadForms() async {
        isLoading = true
        defer { isLoading = false }

        do {
            forms = try await firebaseService.fetchForms(for: userId)

            // Update lock states for L2 forms
            await updateFormLockStates()
        } catch {
            self.error = error.localizedDescription
            self.showError = true
        }
    }

    /// Load a specific form
    func loadForm(formId: String) async {
        isLoading = true
        defer { isLoading = false }

        do {
            guard let form = try await firebaseService.fetchForm(userId: userId, formId: formId) else {
                throw FormError.formNotFound
            }

            currentForm = form

            // Load PDF template
            await loadPDFTemplate(for: form)
        } catch {
            self.error = error.localizedDescription
            self.showError = true
        }
    }

    /// Create a new form
    func createForm(formType: FormType, level: FormLevel) async {
        // Check if L2 is locked
        if level == .l2 {
            do {
                let isL1Completed = try await firebaseService.isL1Completed(for: userId, formType: formType)

                if !isL1Completed {
                    error = "You must complete Level 1 before accessing Level 2"
                    showError = true
                    return
                }
            } catch {
                self.error = error.localizedDescription
                self.showError = true
                return
            }
        }

        // Create template and initialize responses
        let template = FormTemplate(formType: formType, level: level)
        let responses = initializeResponses(from: template)

        var form = InspectionForm(
            formType: formType,
            level: level,
            responses: responses,
            userId: userId
        )

        // Save to Firebase
        do {
            try await firebaseService.saveForm(form, for: userId)
            currentForm = form

            // Load PDF template
            await loadPDFTemplate(for: form)

            // Reload forms list
            await loadForms()
        } catch {
            self.error = error.localizedDescription
            self.showError = true
        }
    }

    // MARK: - Form Updates

    /// Update a response
    func updateResponse(sectionId: String, questionNumber: Int, answer: Answer) {
        guard var form = currentForm else { return }

        // Find and update the response
        if let index = form.responses.firstIndex(where: {
            $0.sectionId == sectionId && $0.questionNumber == questionNumber
        }) {
            form.responses[index].answer = answer

            // Apply conditional logic
            ConditionalLogicEngine.applyConditionalLogic(
                to: &form.responses,
                formType: form.formType,
                level: form.level
            )

            // Update status
            if form.status == .notStarted {
                form.status = .inProgress
            }

            currentForm = form
            isDirty = true
        }
    }

    /// Update equipment info
    func updateEquipmentInfo(_ info: EquipmentInfo) {
        guard var form = currentForm else { return }

        form.equipmentInfo = info

        if form.status == .notStarted {
            form.status = .inProgress
        }

        currentForm = form
        isDirty = true
    }

    /// Add attendee
    func addAttendee(_ attendee: Attendee) {
        guard var form = currentForm else { return }

        form.attendees.append(attendee)
        currentForm = form
        isDirty = true
    }

    /// Remove attendee
    func removeAttendee(at index: Int) {
        guard var form = currentForm else { return }

        form.attendees.remove(at: index)
        currentForm = form
        isDirty = true
    }

    /// Add problem entry
    func addProblemEntry(_ entry: ProblemEntry) {
        guard var form = currentForm else { return }

        form.problemLog.append(entry)
        currentForm = form
        isDirty = true
    }

    // MARK: - Form Saving

    /// Save current form
    func saveForm() async {
        guard var form = currentForm else { return }

        isLoading = true
        defer { isLoading = false }

        do {
            try await firebaseService.saveForm(form, for: userId)
            isDirty = false

            // Reload forms list
            await loadForms()
        } catch {
            self.error = error.localizedDescription
            self.showError = true
        }
    }

    /// Complete form (with validation)
    func completeForm() async {
        guard var form = currentForm else { return }

        // Validate form
        let validation = FormValidator.validateForm(form)

        if !validation.isValid {
            validationErrors = validation.errors
            error = "Please fix validation errors before completing"
            showError = true
            return
        }

        // Mark as completed
        form.status = .completed
        form.completedAt = Date()

        do {
            try await firebaseService.saveForm(form, for: userId)
            currentForm = form
            isDirty = false

            // Reload forms to update lock states
            await loadForms()
        } catch {
            self.error = error.localizedDescription
            self.showError = true
        }
    }

    // MARK: - PDF Operations

    private func loadPDFTemplate(for form: InspectionForm) async {
        let template = FormTemplate(formType: form.formType, level: form.level)

        // Try to load from bundle first
        if let url = Bundle.main.url(forResource: template.pdfFileName, withExtension: nil),
           let document = PDFDocument(url: url) {
            currentPDFDocument = document
            return
        }

        // Otherwise, download from Firebase Storage
        do {
            let data = try await firebaseService.downloadPDFTemplate(fileName: template.pdfFileName)

            if let document = PDFDocument(data: data) {
                currentPDFDocument = document
            }
        } catch {
            self.error = "Failed to load PDF template"
            self.showError = true
        }
    }

    /// Export filled PDF
    func exportPDF() async -> Data? {
        guard let form = currentForm else { return nil }

        let template = FormTemplate(formType: form.formType, level: form.level)

        do {
            let pdfData = try PDFService.generateFilledPDF(template: template, form: form)

            // Upload to Firebase Storage
            _ = try await firebaseService.uploadFilledPDF(
                data: pdfData,
                userId: userId,
                formId: form.id ?? UUID().uuidString
            )

            return pdfData
        } catch {
            self.error = error.localizedDescription
            self.showError = true
            return nil
        }
    }

    // MARK: - Auto-Save

    private func setupAutoSave() {
        autoSaveTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor in
                if self?.isDirty == true {
                    await self?.saveForm()
                }
            }
        }
    }

    // MARK: - Helper Methods

    private func initializeResponses(from template: FormTemplate) -> [QuestionResponse] {
        var responses: [QuestionResponse] = []

        // Group fields by section and question
        let questionFields = template.fields.filter { $0.questionNumber != nil }
        let uniqueQuestions = Set(questionFields.map { ($0.sectionId, $0.questionNumber!) })

        for (sectionId, questionNumber) in uniqueQuestions.sorted(by: { $0.0 < $1.0 || ($0.0 == $1.0 && $0.1 < $1.1) }) {
            responses.append(QuestionResponse(
                sectionId: sectionId,
                questionNumber: questionNumber,
                answer: .none,
                isEnabled: true,
                isRequired: true,
                questionText: "Question \(sectionId).\(questionNumber)"
            ))
        }

        return responses
    }

    private func updateFormLockStates() async {
        for index in forms.indices {
            if forms[index].level == .l2 {
                do {
                    let isL1Completed = try await firebaseService.isL1Completed(
                        for: userId,
                        formType: forms[index].formType
                    )

                    // Note: InspectionForm.isLocked is computed, so we'd need to handle this differently
                    // For now, we'll just track it separately or add a mutable property
                } catch {
                    // Handle error silently for now
                }
            }
        }
    }

    // MARK: - Cleanup
    deinit {
        autoSaveTimer?.invalidate()
    }
}

// MARK: - Form Error
enum FormError: LocalizedError {
    case formNotFound
    case invalidData
    case saveFailed

    var errorDescription: String? {
        switch self {
        case .formNotFound:
            return "Form not found"
        case .invalidData:
            return "Invalid form data"
        case .saveFailed:
            return "Failed to save form"
        }
    }
}
