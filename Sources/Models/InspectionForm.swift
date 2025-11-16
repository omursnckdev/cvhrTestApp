//
//  InspectionForm.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import Foundation
import FirebaseFirestore
import FirebaseFirestoreSwift

// MARK: - Inspection Form
struct InspectionForm: Codable, Identifiable {
    @DocumentID var id: String?
    let formType: FormType
    let level: FormLevel
    var equipmentInfo: EquipmentInfo
    var status: FormStatus
    var responses: [QuestionResponse]
    var problemLog: [ProblemEntry]
    var attendees: [Attendee]
    let createdAt: Date
    var updatedAt: Date
    var completedAt: Date?
    let userId: String

    // MARK: - Computed Properties
    var isLocked: Bool {
        // L2 is locked if corresponding L1 is not completed
        if level == .l2 {
            // This will be checked against the user's forms in Firebase
            return false // Will be determined by FormViewModel
        }
        return false
    }

    var completionPercentage: Double {
        guard !responses.isEmpty else { return 0.0 }

        let totalQuestions = responses.count
        let answeredQuestions = responses.filter { response in
            switch response.answer {
            case .none:
                return false
            case .text(let str):
                return !str.isEmpty
            default:
                return true
            }
        }.count

        return Double(answeredQuestions) / Double(totalQuestions)
    }

    var isValid: Bool {
        // Check if all required fields are filled
        guard !equipmentInfo.name.isEmpty,
              !equipmentInfo.location.isEmpty,
              !attendees.isEmpty else {
            return false
        }

        // Check if all questions are answered
        for response in responses where response.isRequired {
            if case .none = response.answer {
                return false
            }
        }

        return true
    }

    // MARK: - Initialization
    init(
        id: String? = nil,
        formType: FormType,
        level: FormLevel,
        equipmentInfo: EquipmentInfo = EquipmentInfo(),
        status: FormStatus = .notStarted,
        responses: [QuestionResponse] = [],
        problemLog: [ProblemEntry] = [],
        attendees: [Attendee] = [],
        userId: String
    ) {
        self.id = id
        self.formType = formType
        self.level = level
        self.equipmentInfo = equipmentInfo
        self.status = status
        self.responses = responses
        self.problemLog = problemLog
        self.attendees = attendees
        self.createdAt = Date()
        self.updatedAt = Date()
        self.completedAt = nil
        self.userId = userId
    }
}

// MARK: - Equipment Info
struct EquipmentInfo: Codable {
    var name: String
    var tag: String
    var serialNumber: String
    var location: String
    var testDate: Date
    var manufacturer: String
    var model: String
    var installationDate: Date?

    init(
        name: String = "",
        tag: String = "",
        serialNumber: String = "",
        location: String = "",
        testDate: Date = Date(),
        manufacturer: String = "",
        model: String = "",
        installationDate: Date? = nil
    ) {
        self.name = name
        self.tag = tag
        self.serialNumber = serialNumber
        self.location = location
        self.testDate = testDate
        self.manufacturer = manufacturer
        self.model = model
        self.installationDate = installationDate
    }
}

// MARK: - Question Response
struct QuestionResponse: Codable, Identifiable {
    var id: String { "\(sectionId)_\(questionNumber)" }
    let sectionId: String // "B", "C", "D.1", etc.
    let questionNumber: Int
    var answer: Answer
    var isEnabled: Bool
    var isRequired: Bool
    let questionText: String

    init(
        sectionId: String,
        questionNumber: Int,
        answer: Answer = .none,
        isEnabled: Bool = true,
        isRequired: Bool = true,
        questionText: String = ""
    ) {
        self.sectionId = sectionId
        self.questionNumber = questionNumber
        self.answer = answer
        self.isEnabled = isEnabled
        self.isRequired = isRequired
        self.questionText = questionText
    }
}

// MARK: - Problem Entry
struct ProblemEntry: Codable, Identifiable {
    var id: String = UUID().uuidString
    var itemNumber: Int
    var description: String
    var responsibility: String
    var deadline: Date?
    var approval: String
    var isResolved: Bool

    init(
        itemNumber: Int,
        description: String = "",
        responsibility: String = "",
        deadline: Date? = nil,
        approval: String = "",
        isResolved: Bool = false
    ) {
        self.itemNumber = itemNumber
        self.description = description
        self.responsibility = responsibility
        self.deadline = deadline
        self.approval = approval
        self.isResolved = isResolved
    }
}

// MARK: - Attendee
struct Attendee: Codable, Identifiable {
    var id: String = UUID().uuidString
    var name: String
    var role: String
    var company: String
    var signatureData: Data? // Base64 encoded signature image
    var signedAt: Date

    init(
        name: String = "",
        role: String = "",
        company: String = "",
        signatureData: Data? = nil,
        signedAt: Date = Date()
    ) {
        self.name = name
        self.role = role
        self.company = company
        self.signatureData = signatureData
        self.signedAt = signedAt
    }
}
