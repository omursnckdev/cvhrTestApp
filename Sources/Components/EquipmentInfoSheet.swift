//
//  EquipmentInfoSheet.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI

// MARK: - Equipment Info Sheet
struct EquipmentInfoSheet: View {
    @Environment(\.dismiss) var dismiss

    @State private var equipmentInfo: EquipmentInfo
    let onSave: (EquipmentInfo) -> Void

    init(equipmentInfo: EquipmentInfo, onSave: @escaping (EquipmentInfo) -> Void) {
        _equipmentInfo = State(initialValue: equipmentInfo)
        self.onSave = onSave
    }

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Basic Information")) {
                    TextField("Equipment Name", text: $equipmentInfo.name)
                    TextField("Tag Number", text: $equipmentInfo.tag)
                    TextField("Serial Number", text: $equipmentInfo.serialNumber)
                    TextField("Location", text: $equipmentInfo.location)
                }

                Section(header: Text("Details")) {
                    TextField("Manufacturer", text: $equipmentInfo.manufacturer)
                    TextField("Model", text: $equipmentInfo.model)

                    DatePicker(
                        "Test Date",
                        selection: $equipmentInfo.testDate,
                        displayedComponents: .date
                    )

                    DatePicker(
                        "Installation Date",
                        selection: Binding(
                            get: { equipmentInfo.installationDate ?? Date() },
                            set: { equipmentInfo.installationDate = $0 }
                        ),
                        displayedComponents: .date
                    )
                }
            }
            .navigationTitle("Equipment Info")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        onSave(equipmentInfo)
                    }
                    .disabled(!isValid)
                }
            }
        }
    }

    private var isValid: Bool {
        !equipmentInfo.name.isEmpty &&
        !equipmentInfo.location.isEmpty &&
        !equipmentInfo.tag.isEmpty
    }
}
