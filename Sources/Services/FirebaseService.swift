//
//  FirebaseService.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import Foundation
import FirebaseFirestore
import FirebaseFirestoreSwift
import FirebaseStorage
import Combine

// MARK: - Firebase Service
class FirebaseService: ObservableObject {
    static let shared = FirebaseService()

    private let db = Firestore.firestore()
    private let storage = Storage.storage()

    private init() {}

    // MARK: - Form Operations

    /// Fetch all forms for a user
    func fetchForms(for userId: String) async throws -> [InspectionForm] {
        let snapshot = try await db.collection("inspections")
            .document(userId)
            .collection("forms")
            .order(by: "createdAt", descending: true)
            .getDocuments()

        return try snapshot.documents.compactMap { document in
            try document.data(as: InspectionForm.self)
        }
    }

    /// Fetch a specific form
    func fetchForm(userId: String, formId: String) async throws -> InspectionForm? {
        let document = try await db.collection("inspections")
            .document(userId)
            .collection("forms")
            .document(formId)
            .getDocument()

        return try document.data(as: InspectionForm.self)
    }

    /// Save or update a form
    func saveForm(_ form: InspectionForm, for userId: String) async throws {
        var updatedForm = form
        updatedForm.updatedAt = Date()

        let formId = form.id ?? UUID().uuidString
        try db.collection("inspections")
            .document(userId)
            .collection("forms")
            .document(formId)
            .setData(from: updatedForm, merge: true)
    }

    /// Delete a form
    func deleteForm(userId: String, formId: String) async throws {
        try await db.collection("inspections")
            .document(userId)
            .collection("forms")
            .document(formId)
            .delete()
    }

    /// Check if L1 form is completed (for L2 lock logic)
    func isL1Completed(for userId: String, formType: FormType) async throws -> Bool {
        let snapshot = try await db.collection("inspections")
            .document(userId)
            .collection("forms")
            .whereField("formType", isEqualTo: formType.rawValue)
            .whereField("level", isEqualTo: FormLevel.l1.rawValue)
            .whereField("status", isEqualTo: FormStatus.completed.rawValue)
            .getDocuments()

        return !snapshot.documents.isEmpty
    }

    // MARK: - PDF Storage Operations

    /// Upload PDF template
    func uploadPDFTemplate(data: Data, fileName: String) async throws -> URL {
        let ref = storage.reference().child("templates/\(fileName)")

        _ = try await ref.putDataAsync(data)
        return try await ref.downloadURL()
    }

    /// Download PDF template
    func downloadPDFTemplate(fileName: String) async throws -> Data {
        let ref = storage.reference().child("templates/\(fileName)")
        let maxSize: Int64 = 10 * 1024 * 1024 // 10MB

        return try await ref.data(maxSize: maxSize)
    }

    /// Upload filled PDF
    func uploadFilledPDF(data: Data, userId: String, formId: String) async throws -> URL {
        let fileName = "\(formId)_\(Date().timeIntervalSince1970).pdf"
        let ref = storage.reference().child("filled_forms/\(userId)/\(fileName)")

        _ = try await ref.putDataAsync(data)
        return try await ref.downloadURL()
    }

    // MARK: - Real-time Listeners

    /// Listen to forms for a user
    func listenToForms(for userId: String) -> AnyPublisher<[InspectionForm], Error> {
        let subject = PassthroughSubject<[InspectionForm], Error>()

        let listener = db.collection("inspections")
            .document(userId)
            .collection("forms")
            .order(by: "createdAt", descending: true)
            .addSnapshotListener { snapshot, error in
                if let error = error {
                    subject.send(completion: .failure(error))
                    return
                }

                guard let snapshot = snapshot else {
                    subject.send([])
                    return
                }

                do {
                    let forms = try snapshot.documents.compactMap { document in
                        try document.data(as: InspectionForm.self)
                    }
                    subject.send(forms)
                } catch {
                    subject.send(completion: .failure(error))
                }
            }

        return subject
            .handleEvents(receiveCancel: {
                listener.remove()
            })
            .eraseToAnyPublisher()
    }
}
