//
//  PDFService.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import Foundation
import PDFKit
import UIKit

// MARK: - PDF Service
class PDFService {

    // MARK: - PDF Generation

    /// Create a filled PDF from template and form data
    static func generateFilledPDF(
        template: FormTemplate,
        form: InspectionForm
    ) throws -> Data {
        // Load the template PDF
        guard let templateURL = Bundle.main.url(forResource: template.pdfFileName, withExtension: nil),
              let pdfDocument = PDFDocument(url: templateURL) else {
            throw PDFError.templateNotFound
        }

        // Create a copy for annotation
        let filledDocument = pdfDocument.copy() as! PDFDocument

        // Add annotations for each response
        for response in form.responses {
            guard let field = template.fields.first(where: {
                $0.sectionId == response.sectionId && $0.questionNumber == response.questionNumber
            }) else {
                continue
            }

            // Determine which page this field is on (for multi-page PDFs)
            let pageIndex = calculatePageIndex(for: field, in: filledDocument)

            guard let page = filledDocument.page(at: pageIndex) else {
                continue
            }

            // Add annotation based on field type
            switch field.type {
            case .checkbox:
                if let checkboxAnnotation = createCheckboxAnnotation(
                    for: field,
                    answer: response.answer,
                    on: page
                ) {
                    page.addAnnotation(checkboxAnnotation)
                }

            case .text:
                if let textAnnotation = createTextAnnotation(
                    for: field,
                    answer: response.answer,
                    on: page
                ) {
                    page.addAnnotation(textAnnotation)
                }

            default:
                break
            }
        }

        // Add equipment info
        if let firstPage = filledDocument.page(at: 0) {
            addEquipmentInfo(form.equipmentInfo, to: firstPage, template: template)
        }

        // Add attendee signatures
        if let lastPage = filledDocument.page(at: filledDocument.pageCount - 1) {
            addAttendeeSignatures(form.attendees, to: lastPage)
        }

        // Convert to data
        guard let data = filledDocument.dataRepresentation() else {
            throw PDFError.generationFailed
        }

        return data
    }

    // MARK: - Annotation Creation

    private static func createCheckboxAnnotation(
        for field: FormField,
        answer: Answer,
        on page: PDFPage
    ) -> PDFAnnotation? {
        // Only create annotation if this checkbox matches the answer
        guard let checkboxOption = field.checkboxOption,
              checkboxOption.answer == answer else {
            return nil
        }

        let annotation = PDFAnnotation(bounds: field.rect, forType: .widget, withProperties: nil)
        annotation.widgetFieldType = .button
        annotation.buttonWidgetState = .onState

        // Create checkmark appearance
        let checkmarkLayer = createCheckmarkLayer(in: field.rect)
        annotation.setValue(checkmarkLayer, forAnnotationKey: .appearance)

        return annotation
    }

    private static func createTextAnnotation(
        for field: FormField,
        answer: Answer,
        on page: PDFPage
    ) -> PDFAnnotation? {
        guard case .text(let value) = answer, !value.isEmpty else {
            return nil
        }

        let annotation = PDFAnnotation(bounds: field.rect, forType: .freeText, withProperties: nil)
        annotation.contents = value
        annotation.font = UIFont.systemFont(ofSize: 12)
        annotation.fontColor = .black
        annotation.color = .clear

        return annotation
    }

    private static func createCheckmarkLayer(in rect: CGRect) -> CALayer {
        let layer = CAShapeLayer()
        layer.frame = rect

        // Create checkmark path
        let path = UIBezierPath()
        let scale = min(rect.width, rect.height)

        path.move(to: CGPoint(x: rect.width * 0.2, y: rect.height * 0.5))
        path.addLine(to: CGPoint(x: rect.width * 0.4, y: rect.height * 0.7))
        path.addLine(to: CGPoint(x: rect.width * 0.8, y: rect.height * 0.3))

        layer.path = path.cgPath
        layer.strokeColor = UIColor.black.cgColor
        layer.lineWidth = 2
        layer.fillColor = UIColor.clear.cgColor

        return layer
    }

    // MARK: - Equipment Info

    private static func addEquipmentInfo(
        _ info: EquipmentInfo,
        to page: PDFPage,
        template: FormTemplate
    ) {
        let fields = [
            ("equipment_name", info.name),
            ("equipment_tag", info.tag),
            ("serial_number", info.serialNumber),
            ("location", info.location)
        ]

        for (fieldId, value) in fields {
            guard let field = template.fields.first(where: { $0.id == fieldId }) else {
                continue
            }

            let annotation = PDFAnnotation(bounds: field.rect, forType: .freeText, withProperties: nil)
            annotation.contents = value
            annotation.font = UIFont.systemFont(ofSize: 12)
            annotation.fontColor = .black
            annotation.color = .clear

            page.addAnnotation(annotation)
        }
    }

    // MARK: - Signatures

    private static func addAttendeeSignatures(_ attendees: [Attendee], to page: PDFPage) {
        let startY: CGFloat = page.bounds(for: .mediaBox).height - 200
        let signatureHeight: CGFloat = 50
        let signatureWidth: CGFloat = 150
        let spacing: CGFloat = 20

        for (index, attendee) in attendees.enumerated() {
            let yPosition = startY - CGFloat(index) * (signatureHeight + spacing)

            // Add signature image
            if let signatureData = attendee.signatureData,
               let signatureImage = UIImage(data: signatureData) {
                let bounds = CGRect(
                    x: 100,
                    y: yPosition,
                    width: signatureWidth,
                    height: signatureHeight
                )

                addImageAnnotation(signatureImage, bounds: bounds, to: page)
            }

            // Add attendee info text
            let textBounds = CGRect(
                x: 100,
                y: yPosition - 20,
                width: 300,
                height: 15
            )

            let infoText = "\(attendee.name) - \(attendee.role) - \(attendee.company)"
            let textAnnotation = PDFAnnotation(bounds: textBounds, forType: .freeText, withProperties: nil)
            textAnnotation.contents = infoText
            textAnnotation.font = UIFont.systemFont(ofSize: 10)
            textAnnotation.fontColor = .black
            textAnnotation.color = .clear

            page.addAnnotation(textAnnotation)
        }
    }

    private static func addImageAnnotation(_ image: UIImage, bounds: CGRect, to page: PDFPage) {
        let annotation = PDFAnnotation(bounds: bounds, forType: .stamp, withProperties: nil)

        // Convert image to PDF appearance
        if let imageData = image.pngData() {
            annotation.setValue(imageData, forAnnotationKey: .imageData)
        }

        page.addAnnotation(annotation)
    }

    // MARK: - Helper Methods

    private static func calculatePageIndex(for field: FormField, in document: PDFDocument) -> Int {
        // For single-page templates, always return 0
        // For multi-page templates, calculate based on field Y position
        // This is a simplified version - in production, you'd have page mappings in FormTemplate

        if document.pageCount == 1 {
            return 0
        }

        // Estimate page based on Y coordinate
        let estimatedPage = Int(field.rect.origin.y / 1000) // Assuming ~1000 points per page

        return min(estimatedPage, document.pageCount - 1)
    }

    // MARK: - PDF Rendering for Display

    /// Render PDF page as image for SwiftUI display
    static func renderPage(_ page: PDFPage, scale: CGFloat = 2.0) -> UIImage? {
        let pageRect = page.bounds(for: .mediaBox)
        let scaledSize = CGSize(
            width: pageRect.width * scale,
            height: pageRect.height * scale
        )

        UIGraphicsBeginImageContextWithOptions(scaledSize, false, 0)
        guard let context = UIGraphicsGetCurrentContext() else {
            return nil
        }

        context.setFillColor(UIColor.white.cgColor)
        context.fill(CGRect(origin: .zero, size: scaledSize))

        context.scaleBy(x: scale, y: scale)
        context.translateBy(x: 0, y: pageRect.height)
        context.scaleBy(x: 1, y: -1)

        page.draw(with: .mediaBox, to: context)

        let image = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()

        return image
    }

    // MARK: - Field Detection

    /// Find field at a specific point (for tap detection)
    static func findField(
        at point: CGPoint,
        in template: FormTemplate,
        pageIndex: Int = 0
    ) -> FormField? {
        return template.fields.first { field in
            // Adjust for page if multi-page
            let adjustedRect = field.rect

            return adjustedRect.contains(point)
        }
    }
}

// MARK: - PDF Errors
enum PDFError: LocalizedError {
    case templateNotFound
    case generationFailed
    case invalidData

    var errorDescription: String? {
        switch self {
        case .templateNotFound:
            return "PDF template not found"
        case .generationFailed:
            return "Failed to generate PDF"
        case .invalidData:
            return "Invalid PDF data"
        }
    }
}
