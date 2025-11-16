//
//  AttendeesSheet.swift
//  InspectionFormsApp
//
//  Created on 2025-11-16.
//

import SwiftUI
import PencilKit

// MARK: - Attendees Sheet
struct AttendeesSheet: View {
    @Environment(\.dismiss) var dismiss

    let attendees: [Attendee]
    let onAdd: (Attendee) -> Void
    let onRemove: (Int) -> Void

    @State private var showingAddAttendee = false

    var body: some View {
        NavigationView {
            List {
                ForEach(Array(attendees.enumerated()), id: \.element.id) { index, attendee in
                    AttendeeRow(attendee: attendee)
                }
                .onDelete { indexSet in
                    indexSet.forEach { onRemove($0) }
                }

                Button {
                    showingAddAttendee = true
                } label: {
                    Label("Add Attendee", systemImage: "plus.circle.fill")
                }
            }
            .navigationTitle("Attendees")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $showingAddAttendee) {
                AddAttendeeSheet(onAdd: { attendee in
                    onAdd(attendee)
                    showingAddAttendee = false
                })
            }
        }
    }
}

// MARK: - Attendee Row
struct AttendeeRow: View {
    let attendee: Attendee

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(attendee.name)
                        .font(.headline)

                    Text(attendee.role)
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Text(attendee.company)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                if attendee.signatureData != nil {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }
            }

            if let signatureData = attendee.signatureData,
               let image = UIImage(data: signatureData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 60)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(8)
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Add Attendee Sheet
struct AddAttendeeSheet: View {
    @Environment(\.dismiss) var dismiss

    @State private var name = ""
    @State private var role = ""
    @State private var company = ""
    @State private var showingSignaturePad = false
    @State private var signatureData: Data?

    let onAdd: (Attendee) -> Void

    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Attendee Information")) {
                    TextField("Name", text: $name)
                    TextField("Role", text: $role)
                    TextField("Company", text: $company)
                }

                Section(header: Text("Signature")) {
                    if let data = signatureData, let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 100)

                        Button("Clear Signature") {
                            signatureData = nil
                        }
                        .foregroundColor(.red)
                    } else {
                        Button {
                            showingSignaturePad = true
                        } label: {
                            Label("Add Signature", systemImage: "pencil.tip")
                        }
                    }
                }
            }
            .navigationTitle("Add Attendee")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        let attendee = Attendee(
                            name: name,
                            role: role,
                            company: company,
                            signatureData: signatureData
                        )
                        onAdd(attendee)
                    }
                    .disabled(!isValid)
                }
            }
            .sheet(isPresented: $showingSignaturePad) {
                SignaturePadView(onSave: { data in
                    signatureData = data
                    showingSignaturePad = false
                })
            }
        }
    }

    private var isValid: Bool {
        !name.isEmpty && !role.isEmpty && signatureData != nil
    }
}

// MARK: - Signature Pad View
struct SignaturePadView: View {
    @Environment(\.dismiss) var dismiss

    @State private var canvasView = PKCanvasView()

    let onSave: (Data) -> Void

    var body: some View {
        NavigationView {
            VStack {
                Text("Sign below")
                    .font(.headline)
                    .padding()

                CanvasView(canvasView: $canvasView)
                    .border(Color.gray, width: 1)
                    .padding()
            }
            .navigationTitle("Signature")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Clear") {
                        canvasView.drawing = PKDrawing()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        let image = canvasView.drawing.image(
                            from: canvasView.drawing.bounds,
                            scale: 2.0
                        )

                        if let data = image.pngData() {
                            onSave(data)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Canvas View
struct CanvasView: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.tool = PKInkingTool(.pen, color: .black, width: 2)
        canvasView.drawingPolicy = .anyInput
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {}
}
