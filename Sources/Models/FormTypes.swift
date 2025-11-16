//
//  FormTypes.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import Foundation

// MARK: - Form Type
enum FormType: String, Codable, CaseIterable {
    case trafo = "TRAFO"
    case topraklama = "Topraklama"
    case rmu = "RMU"
    case ups = "UPS"
    case generator = "Generator"

    var displayName: String {
        rawValue
    }

    var pdfTemplateName: String {
        switch self {
        case .trafo:
            return "trafo_template"
        case .topraklama:
            return "topraklama_template"
        case .rmu:
            return "rmu_template"
        case .ups:
            return "ups_template"
        case .generator:
            return "generator_template"
        }
    }
}

// MARK: - Form Level
enum FormLevel: String, Codable, CaseIterable {
    case l1 = "L1"
    case l2 = "L2"

    var displayName: String {
        rawValue
    }

    var description: String {
        switch self {
        case .l1:
            return "Level 1 Inspection"
        case .l2:
            return "Level 2 Inspection"
        }
    }
}

// MARK: - Form Status
enum FormStatus: String, Codable {
    case notStarted = "not_started"
    case inProgress = "in_progress"
    case completed = "completed"

    var displayName: String {
        switch self {
        case .notStarted:
            return "Not Started"
        case .inProgress:
            return "In Progress"
        case .completed:
            return "Completed"
        }
    }

    var color: String {
        switch self {
        case .notStarted:
            return "gray"
        case .inProgress:
            return "orange"
        case .completed:
            return "green"
        }
    }
}

// MARK: - Answer Type
enum Answer: Codable, Equatable {
    case evet // Yes
    case hayir // No
    case na // N/A
    case text(String)
    case none

    enum CodingKeys: String, CodingKey {
        case type, value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)

        switch type {
        case "evet":
            self = .evet
        case "hayir":
            self = .hayir
        case "na":
            self = .na
        case "text":
            let value = try container.decode(String.self, forKey: .value)
            self = .text(value)
        default:
            self = .none
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        switch self {
        case .evet:
            try container.encode("evet", forKey: .type)
        case .hayir:
            try container.encode("hayir", forKey: .type)
        case .na:
            try container.encode("na", forKey: .type)
        case .text(let value):
            try container.encode("text", forKey: .type)
            try container.encode(value, forKey: .value)
        case .none:
            try container.encode("none", forKey: .type)
        }
    }

    var displayName: String {
        switch self {
        case .evet:
            return "EVET"
        case .hayir:
            return "HAYIR"
        case .na:
            return "N/A"
        case .text(let value):
            return value
        case .none:
            return ""
        }
    }
}
