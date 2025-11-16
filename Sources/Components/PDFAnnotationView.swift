//
//  PDFAnnotationView.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI
import PDFKit

// MARK: - PDF Annotation View
struct PDFAnnotationView: View {
    let form: InspectionForm
    @ObservedObject var viewModel: FormViewModel

    @State private var selectedField: FormField?
    @State private var textInput: String = ""
    @State private var showingTextInput = false

    private let template: FormTemplate

    init(form: InspectionForm, viewModel: FormViewModel) {
        self.form = form
        self.viewModel = viewModel
        self.template = FormTemplate(formType: form.formType, level: form.level)
    }

    var body: some View {
        ZStack {
            if let pdfDocument = viewModel.currentPDFDocument {
                PDFViewRepresentable(
                    document: pdfDocument,
                    currentPage: $viewModel.currentPageIndex,
                    onTap: handleTap
                )
                .overlay {
                    // Overlay checkboxes and text fields
                    GeometryReader { geometry in
                        ForEach(template.fields) { field in
                            fieldOverlay(for: field, in: geometry)
                        }
                    }
                }
            } else {
                ProgressView("Loading PDF...")
            }
        }
        .sheet(isPresented: $showingTextInput) {
            if let field = selectedField {
                TextInputSheet(
                    fieldId: field.id,
                    initialValue: textInput,
                    placeholder: field.placeholder ?? "Enter text",
                    onSave: { value in
                        if let questionNumber = field.questionNumber {
                            viewModel.updateResponse(
                                sectionId: field.sectionId,
                                questionNumber: questionNumber,
                                answer: .text(value)
                            )
                        }
                        showingTextInput = false
                    }
                )
            }
        }
    }

    @ViewBuilder
    private func fieldOverlay(for field: FormField, in geometry: GeometryProxy) -> some View {
        let scaledRect = scaleRect(field.rect, to: geometry.size)

        switch field.type {
        case .checkbox:
            CheckboxOverlay(
                field: field,
                isSelected: isCheckboxSelected(field),
                isEnabled: isQuestionEnabled(field),
                onTap: {
                    handleCheckboxTap(field)
                }
            )
            .frame(width: scaledRect.width, height: scaledRect.height)
            .position(x: scaledRect.midX, y: scaledRect.midY)

        case .text:
            TextFieldOverlay(
                field: field,
                value: getTextValue(field),
                onTap: {
                    handleTextFieldTap(field)
                }
            )
            .frame(width: scaledRect.width, height: scaledRect.height)
            .position(x: scaledRect.midX, y: scaledRect.midY)

        default:
            EmptyView()
        }
    }

    private func handleTap(at point: CGPoint) {
        // Find field at tap location
        if let field = PDFService.findField(at: point, in: template) {
            if field.type == .checkbox {
                handleCheckboxTap(field)
            } else if field.type == .text {
                handleTextFieldTap(field)
            }
        }
    }

    private func handleCheckboxTap(_ field: FormField) {
        guard let questionNumber = field.questionNumber,
              let checkboxOption = field.checkboxOption else {
            return
        }

        // Check if question is enabled
        if !isQuestionEnabled(field) {
            return
        }

        viewModel.updateResponse(
            sectionId: field.sectionId,
            questionNumber: questionNumber,
            answer: checkboxOption.answer
        )
    }

    private func handleTextFieldTap(_ field: FormField) {
        selectedField = field
        textInput = getTextValue(field)
        showingTextInput = true
    }

    private func isCheckboxSelected(_ field: FormField) -> Bool {
        guard let questionNumber = field.questionNumber,
              let checkboxOption = field.checkboxOption else {
            return false
        }

        let response = form.responses.first {
            $0.sectionId == field.sectionId && $0.questionNumber == questionNumber
        }

        return response?.answer == checkboxOption.answer
    }

    private func isQuestionEnabled(_ field: FormField) -> Bool {
        guard let questionNumber = field.questionNumber else {
            return true
        }

        return ConditionalLogicEngine.isQuestionEnabled(
            sectionId: field.sectionId,
            questionNumber: questionNumber,
            formType: form.formType,
            level: form.level,
            responses: form.responses
        )
    }

    private func getTextValue(_ field: FormField) -> String {
        guard let questionNumber = field.questionNumber else {
            return ""
        }

        let response = form.responses.first {
            $0.sectionId == field.sectionId && $0.questionNumber == questionNumber
        }

        if case .text(let value) = response?.answer {
            return value
        }

        return ""
    }

    private func scaleRect(_ rect: CGRect, to size: CGSize) -> CGRect {
        guard let page = viewModel.currentPDFDocument?.page(at: viewModel.currentPageIndex) else {
            return rect
        }

        let pageRect = page.bounds(for: .mediaBox)
        let scaleX = size.width / pageRect.width
        let scaleY = size.height / pageRect.height

        return CGRect(
            x: rect.origin.x * scaleX,
            y: rect.origin.y * scaleY,
            width: rect.width * scaleX,
            height: rect.height * scaleY
        )
    }
}

// MARK: - PDFView Representable
struct PDFViewRepresentable: UIViewRepresentable {
    let document: PDFDocument
    @Binding var currentPage: Int
    let onTap: (CGPoint) -> Void

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.document = document
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.displayDirection = .vertical

        // Add tap gesture
        let tapGesture = UITapGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleTap(_:))
        )
        pdfView.addGestureRecognizer(tapGesture)

        context.coordinator.pdfView = pdfView

        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {
        if let page = document.page(at: currentPage) {
            pdfView.go(to: page)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onTap: onTap)
    }

    class Coordinator: NSObject {
        let onTap: (CGPoint) -> Void
        weak var pdfView: PDFView?

        init(onTap: @escaping (CGPoint) -> Void) {
            self.onTap = onTap
        }

        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            guard let pdfView = pdfView else { return }

            let location = gesture.location(in: pdfView)
            let point = pdfView.convert(location, to: pdfView.currentPage!)

            onTap(point)
        }
    }
}

// MARK: - Checkbox Overlay
struct CheckboxOverlay: View {
    let field: FormField
    let isSelected: Bool
    let isEnabled: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(isEnabled ? Color.blue : Color.gray, lineWidth: 2)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(isSelected ? Color.blue.opacity(0.2) : Color.clear)
                    )

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.blue)
                }

                if !isEnabled {
                    Rectangle()
                        .fill(Color.gray.opacity(0.3))
                        .cornerRadius(4)
                }
            }
        }
        .disabled(!isEnabled)
    }
}

// MARK: - Text Field Overlay
struct TextFieldOverlay: View {
    let field: FormField
    let value: String
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.blue, lineWidth: 1)
                    .background(
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.white.opacity(0.8))
                    )

                Text(value.isEmpty ? (field.placeholder ?? "") : value)
                    .font(.system(size: 12))
                    .foregroundColor(value.isEmpty ? .gray : .black)
                    .padding(.horizontal, 4)
                    .lineLimit(1)
            }
        }
    }
}

// MARK: - Text Input Sheet
struct TextInputSheet: View {
    @Environment(\.dismiss) var dismiss

    let fieldId: String
    @State var text: String
    let placeholder: String
    let onSave: (String) -> Void

    init(fieldId: String, initialValue: String, placeholder: String, onSave: @escaping (String) -> Void) {
        self.fieldId = fieldId
        self._text = State(initialValue: initialValue)
        self.placeholder = placeholder
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            VStack {
                TextField(placeholder, text: $text)
                    .textFieldStyle(.roundedBorder)
                    .padding()

                Spacer()
            }
            .navigationTitle("Enter Text")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        onSave(text)
                    }
                }
            }
        }
    }
}
