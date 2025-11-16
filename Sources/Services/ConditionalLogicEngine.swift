//
//  ConditionalLogicEngine.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import Foundation

// MARK: - Conditional Logic Engine
class ConditionalLogicEngine {

    // MARK: - Rule Definition
    struct ConditionalRule {
        let sectionId: String
        let targetQuestion: Int
        let condition: ([QuestionResponse]) -> Bool

        init(sectionId: String, targetQuestion: Int, condition: @escaping ([QuestionResponse]) -> Bool) {
            self.sectionId = sectionId
            self.targetQuestion = targetQuestion
            self.condition = condition
        }
    }

    // MARK: - Predefined Rules

    /// Rules for TRAFO L2 form
    static let trafoL2Rules: [ConditionalRule] = [
        // Rule: If D.1.3 AND D.1.4 are both EVET, disable D.1.5
        ConditionalRule(sectionId: "D.1", targetQuestion: 5) { responses in
            let q3 = responses.first { $0.sectionId == "D.1" && $0.questionNumber == 3 }
            let q4 = responses.first { $0.sectionId == "D.1" && $0.questionNumber == 4 }

            // If both are EVET, question 5 should be disabled
            if case .evet = q3?.answer, case .evet = q4?.answer {
                return false // Disable
            }
            return true // Enable
        },

        // Rule: If B.2 is HAYIR, disable B.3 and B.4
        ConditionalRule(sectionId: "B", targetQuestion: 3) { responses in
            let q2 = responses.first { $0.sectionId == "B" && $0.questionNumber == 2 }

            if case .hayir = q2?.answer {
                return false
            }
            return true
        },

        ConditionalRule(sectionId: "B", targetQuestion: 4) { responses in
            let q2 = responses.first { $0.sectionId == "B" && $0.questionNumber == 2 }

            if case .hayir = q2?.answer {
                return false
            }
            return true
        },

        // Rule: If C.1 is N/A, disable C.2
        ConditionalRule(sectionId: "C", targetQuestion: 2) { responses in
            let q1 = responses.first { $0.sectionId == "C" && $0.questionNumber == 1 }

            if case .na = q1?.answer {
                return false
            }
            return true
        }
    ]

    /// Rules for Topraklama L2 form
    static let topraklamaL2Rules: [ConditionalRule] = [
        // Rule: If B.1 is HAYIR, disable B.2 and B.3
        ConditionalRule(sectionId: "B", targetQuestion: 2) { responses in
            let q1 = responses.first { $0.sectionId == "B" && $0.questionNumber == 1 }

            if case .hayir = q1?.answer {
                return false
            }
            return true
        },

        ConditionalRule(sectionId: "B", targetQuestion: 3) { responses in
            let q1 = responses.first { $0.sectionId == "B" && $0.questionNumber == 1 }

            if case .hayir = q1?.answer {
                return false
            }
            return true
        }
    ]

    // MARK: - Rule Evaluation

    /// Get rules for a specific form type and level
    static func getRules(for formType: FormType, level: FormLevel) -> [ConditionalRule] {
        switch (formType, level) {
        case (.trafo, .l2):
            return trafoL2Rules
        case (.topraklama, .l2):
            return topraklamaL2Rules
        default:
            return []
        }
    }

    /// Evaluate all rules and return enabled/disabled state for questions
    static func evaluateRules(
        formType: FormType,
        level: FormLevel,
        responses: [QuestionResponse]
    ) -> [String: Bool] {
        let rules = getRules(for: formType, level: level)
        var enabledStates: [String: Bool] = [:]

        for rule in rules {
            let questionId = "\(rule.sectionId)_\(rule.targetQuestion)"
            let isEnabled = rule.condition(responses)
            enabledStates[questionId] = isEnabled
        }

        return enabledStates
    }

    /// Update responses based on conditional logic
    static func applyConditionalLogic(
        to responses: inout [QuestionResponse],
        formType: FormType,
        level: FormLevel
    ) {
        let enabledStates = evaluateRules(formType: formType, level: level, responses: responses)

        for (index, response) in responses.enumerated() {
            let questionId = "\(response.sectionId)_\(response.questionNumber)"

            if let isEnabled = enabledStates[questionId] {
                responses[index].isEnabled = isEnabled

                // Clear answer if question becomes disabled
                if !isEnabled {
                    responses[index].answer = .none
                }
            }
        }
    }

    /// Check if a specific question should be enabled
    static func isQuestionEnabled(
        sectionId: String,
        questionNumber: Int,
        formType: FormType,
        level: FormLevel,
        responses: [QuestionResponse]
    ) -> Bool {
        let enabledStates = evaluateRules(formType: formType, level: level, responses: responses)
        let questionId = "\(sectionId)_\(questionNumber)"

        return enabledStates[questionId] ?? true // Default to enabled
    }
}

// MARK: - Form Validator
class FormValidator {

    /// Validate equipment info
    static func validateEquipmentInfo(_ info: EquipmentInfo) -> [String] {
        var errors: [String] = []

        if info.name.isEmpty {
            errors.append("Equipment name is required")
        }

        if info.location.isEmpty {
            errors.append("Location is required")
        }

        if info.tag.isEmpty {
            errors.append("Tag number is required")
        }

        return errors
    }

    /// Validate responses
    static func validateResponses(_ responses: [QuestionResponse]) -> [String] {
        var errors: [String] = []

        for response in responses where response.isRequired && response.isEnabled {
            if case .none = response.answer {
                errors.append("Question \(response.sectionId).\(response.questionNumber) is required")
            }
        }

        return errors
    }

    /// Validate attendees
    static func validateAttendees(_ attendees: [Attendee]) -> [String] {
        var errors: [String] = []

        if attendees.isEmpty {
            errors.append("At least one attendee is required")
        } else {
            for (index, attendee) in attendees.enumerated() {
                if attendee.name.isEmpty {
                    errors.append("Attendee \(index + 1) name is required")
                }

                if attendee.role.isEmpty {
                    errors.append("Attendee \(index + 1) role is required")
                }

                if attendee.signatureData == nil {
                    errors.append("Attendee \(index + 1) signature is required")
                }
            }
        }

        return errors
    }

    /// Validate entire form
    static func validateForm(_ form: InspectionForm) -> (isValid: Bool, errors: [String]) {
        var allErrors: [String] = []

        allErrors.append(contentsOf: validateEquipmentInfo(form.equipmentInfo))
        allErrors.append(contentsOf: validateResponses(form.responses))
        allErrors.append(contentsOf: validateAttendees(form.attendees))

        return (allErrors.isEmpty, allErrors)
    }
}
