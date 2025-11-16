//
//  FormField.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import Foundation
import CoreGraphics

// MARK: - Form Field Type
enum FormFieldType: String, Codable {
    case text
    case checkbox
    case signature
    case date
}

// MARK: - Form Field
struct FormField: Codable, Identifiable {
    let id: String
    let type: FormFieldType
    let rect: CGRect
    let sectionId: String
    let questionNumber: Int?
    let placeholder: String?

    // For checkbox fields
    let checkboxOption: CheckboxOption?

    init(
        id: String,
        type: FormFieldType,
        rect: CGRect,
        sectionId: String,
        questionNumber: Int? = nil,
        placeholder: String? = nil,
        checkboxOption: CheckboxOption? = nil
    ) {
        self.id = id
        self.type = type
        self.rect = rect
        self.sectionId = sectionId
        self.questionNumber = questionNumber
        self.placeholder = placeholder
        self.checkboxOption = checkboxOption
    }
}

// MARK: - Checkbox Option
enum CheckboxOption: String, Codable {
    case evet = "EVET"
    case hayir = "HAYIR"
    case na = "N/A"

    var answer: Answer {
        switch self {
        case .evet:
            return .evet
        case .hayir:
            return .hayir
        case .na:
            return .na
        }
    }
}

// MARK: - CGRect Codable Extension
extension CGRect: Codable {
    enum CodingKeys: String, CodingKey {
        case x, y, width, height
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let x = try container.decode(CGFloat.self, forKey: .x)
        let y = try container.decode(CGFloat.self, forKey: .y)
        let width = try container.decode(CGFloat.self, forKey: .width)
        let height = try container.decode(CGFloat.self, forKey: .height)

        self.init(x: x, y: y, width: width, height: height)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(origin.x, forKey: .x)
        try container.encode(origin.y, forKey: .y)
        try container.encode(width, forKey: .width)
        try container.encode(height, forKey: .height)
    }
}

// MARK: - Form Template
struct FormTemplate {
    let formType: FormType
    let level: FormLevel
    let fields: [FormField]
    let pdfFileName: String

    init(formType: FormType, level: FormLevel) {
        self.formType = formType
        self.level = level
        self.pdfFileName = "\(formType.pdfTemplateName)_\(level.rawValue).pdf"
        self.fields = FormTemplate.generateFields(for: formType, level: level)
    }

    // MARK: - Field Generation
    static func generateFields(for formType: FormType, level: FormLevel) -> [FormField] {
        switch (formType, level) {
        case (.trafo, .l2):
            return trafoL2Fields()
        case (.topraklama, .l2):
            return topraklamaL2Fields()
        default:
            return []
        }
    }

    // MARK: - TRAFO L2 Fields
    static func trafoL2Fields() -> [FormField] {
        var fields: [FormField] = []

        // Equipment Info Fields (Top of form)
        fields.append(FormField(
            id: "equipment_name",
            type: .text,
            rect: CGRect(x: 200, y: 100, width: 300, height: 30),
            sectionId: "equipment",
            placeholder: "Ekipman Adı"
        ))

        fields.append(FormField(
            id: "equipment_tag",
            type: .text,
            rect: CGRect(x: 200, y: 140, width: 300, height: 30),
            sectionId: "equipment",
            placeholder: "Tag No"
        ))

        fields.append(FormField(
            id: "serial_number",
            type: .text,
            rect: CGRect(x: 200, y: 180, width: 300, height: 30),
            sectionId: "equipment",
            placeholder: "Seri No"
        ))

        fields.append(FormField(
            id: "location",
            type: .text,
            rect: CGRect(x: 200, y: 220, width: 300, height: 30),
            sectionId: "equipment",
            placeholder: "Lokasyon"
        ))

        // Section B - Başlangıç Koşulları (Starting Conditions)
        // Questions 1-10 with EVET/HAYIR/N/A checkboxes
        for i in 1...10 {
            let baseY: CGFloat = 300 + CGFloat((i - 1) * 40)

            // EVET checkbox
            fields.append(FormField(
                id: "b\(i)_evet",
                type: .checkbox,
                rect: CGRect(x: 650, y: baseY, width: 30, height: 30),
                sectionId: "B",
                questionNumber: i,
                checkboxOption: .evet
            ))

            // HAYIR checkbox
            fields.append(FormField(
                id: "b\(i)_hayir",
                type: .checkbox,
                rect: CGRect(x: 690, y: baseY, width: 30, height: 30),
                sectionId: "B",
                questionNumber: i,
                checkboxOption: .hayir
            ))

            // N/A checkbox
            fields.append(FormField(
                id: "b\(i)_na",
                type: .checkbox,
                rect: CGRect(x: 730, y: baseY, width: 30, height: 30),
                sectionId: "B",
                questionNumber: i,
                checkboxOption: .na
            ))
        }

        // Section C - Tespitler (Findings)
        for i in 1...15 {
            let baseY: CGFloat = 750 + CGFloat((i - 1) * 40)

            fields.append(FormField(
                id: "c\(i)_evet",
                type: .checkbox,
                rect: CGRect(x: 650, y: baseY, width: 30, height: 30),
                sectionId: "C",
                questionNumber: i,
                checkboxOption: .evet
            ))

            fields.append(FormField(
                id: "c\(i)_hayir",
                type: .checkbox,
                rect: CGRect(x: 690, y: baseY, width: 30, height: 30),
                sectionId: "C",
                questionNumber: i,
                checkboxOption: .hayir
            ))

            fields.append(FormField(
                id: "c\(i)_na",
                type: .checkbox,
                rect: CGRect(x: 730, y: baseY, width: 30, height: 30),
                sectionId: "C",
                questionNumber: i,
                checkboxOption: .na
            ))
        }

        // Section D.1 - Detailed Tests (with conditional logic example)
        for i in 1...8 {
            let baseY: CGFloat = 1400 + CGFloat((i - 1) * 40)

            fields.append(FormField(
                id: "d1_\(i)_evet",
                type: .checkbox,
                rect: CGRect(x: 650, y: baseY, width: 30, height: 30),
                sectionId: "D.1",
                questionNumber: i,
                checkboxOption: .evet
            ))

            fields.append(FormField(
                id: "d1_\(i)_hayir",
                type: .checkbox,
                rect: CGRect(x: 690, y: baseY, width: 30, height: 30),
                sectionId: "D.1",
                questionNumber: i,
                checkboxOption: .hayir
            ))

            fields.append(FormField(
                id: "d1_\(i)_na",
                type: .checkbox,
                rect: CGRect(x: 730, y: baseY, width: 30, height: 30),
                sectionId: "D.1",
                questionNumber: i,
                checkboxOption: .na
            ))
        }

        return fields
    }

    // MARK: - Topraklama L2 Fields
    static func topraklamaL2Fields() -> [FormField] {
        var fields: [FormField] = []

        // Equipment Info Fields
        fields.append(FormField(
            id: "equipment_name",
            type: .text,
            rect: CGRect(x: 200, y: 100, width: 300, height: 30),
            sectionId: "equipment",
            placeholder: "Ekipman Adı"
        ))

        fields.append(FormField(
            id: "equipment_tag",
            type: .text,
            rect: CGRect(x: 200, y: 140, width: 300, height: 30),
            sectionId: "equipment",
            placeholder: "Tag No"
        ))

        fields.append(FormField(
            id: "location",
            type: .text,
            rect: CGRect(x: 200, y: 180, width: 300, height: 30),
            sectionId: "equipment",
            placeholder: "Lokasyon"
        ))

        // Section B - Grounding Tests
        for i in 1...12 {
            let baseY: CGFloat = 300 + CGFloat((i - 1) * 40)

            fields.append(FormField(
                id: "b\(i)_evet",
                type: .checkbox,
                rect: CGRect(x: 650, y: baseY, width: 30, height: 30),
                sectionId: "B",
                questionNumber: i,
                checkboxOption: .evet
            ))

            fields.append(FormField(
                id: "b\(i)_hayir",
                type: .checkbox,
                rect: CGRect(x: 690, y: baseY, width: 30, height: 30),
                sectionId: "B",
                questionNumber: i,
                checkboxOption: .hayir
            ))

            fields.append(FormField(
                id: "b\(i)_na",
                type: .checkbox,
                rect: CGRect(x: 730, y: baseY, width: 30, height: 30),
                sectionId: "B",
                questionNumber: i,
                checkboxOption: .na
            ))
        }

        return fields
    }
}
