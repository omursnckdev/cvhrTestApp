# Implementation Guide - iOS Inspection Forms App

## Project Architecture

This iOS app follows the MVVM (Model-View-ViewModel) architecture pattern with SwiftUI and Combine for reactive programming.

### Directory Structure

```
Sources/
├── Models/                     # Data models
│   ├── FormTypes.swift        # Enums: FormType, FormLevel, FormStatus, Answer
│   ├── InspectionForm.swift   # Main form model with equipment info, responses
│   └── FormField.swift        # PDF field coordinates and templates
│
├── Views/                     # SwiftUI views
│   ├── FormListView.swift     # Main list of all forms
│   ├── FormDetailView.swift   # Form filling interface
│   └── ContentView.swift      # Root view with auth check
│
├── ViewModels/                # Business logic
│   └── FormViewModel.swift    # Form state management
│
├── Services/                  # External services
│   ├── FirebaseService.swift        # Firestore and Storage operations
│   ├── ConditionalLogicEngine.swift # Question dependency rules
│   └── PDFService.swift             # PDF generation and rendering
│
├── Components/                # Reusable UI components
│   ├── PDFAnnotationView.swift      # Interactive PDF viewer
│   ├── EquipmentInfoSheet.swift     # Equipment details form
│   ├── AttendeesSheet.swift         # Signature collection
│   └── ProblemLogSheet.swift        # Problem tracking
│
├── Utils/                     # Helper utilities
│   └── Extensions.swift       # Swift extensions
│
└── InspectionFormsApp.swift   # App entry point
```

## Core Components

### 1. Data Models

#### InspectionForm
The main data model representing a single inspection form:
- Stores form type, level, status
- Contains equipment information
- Holds question responses
- Tracks problem log and attendees
- Calculates completion percentage
- Validates form before submission

#### QuestionResponse
Represents an answer to a single question:
- Links to section ID and question number
- Stores answer (EVET/HAYIR/N/A/text)
- Tracks enabled/disabled state
- Marks if required

#### FormField
Defines a fillable field on the PDF:
- Type: checkbox, text, signature, date
- CGRect coordinates on PDF
- Links to question or equipment info
- Checkbox option if applicable

#### FormTemplate
Maps form types to PDF fields:
- Loads appropriate PDF file
- Generates field coordinates
- Different templates for each FormType + FormLevel combination

### 2. Services

#### FirebaseService
Handles all Firebase operations:
- **Firestore**: Save/load forms, check L1 completion
- **Storage**: Upload/download PDFs
- **Real-time listeners**: Monitor form changes

**Key Methods:**
```swift
func fetchForms(for userId: String) async throws -> [InspectionForm]
func saveForm(_ form: InspectionForm, for userId: String) async throws
func isL1Completed(for userId: String, formType: FormType) async throws -> Bool
func uploadFilledPDF(data: Data, userId: String, formId: String) async throws -> URL
```

#### ConditionalLogicEngine
Implements business rules for question dependencies:

**Example Rules:**
- If D.1.3 AND D.1.4 = EVET → D.1.5 disabled
- If B.2 = HAYIR → B.3 and B.4 disabled
- If C.1 = N/A → C.2 disabled

**Adding New Rules:**
```swift
ConditionalRule(sectionId: "D.1", targetQuestion: 5) { responses in
    let q3 = responses.first { $0.sectionId == "D.1" && $0.questionNumber == 3 }
    let q4 = responses.first { $0.sectionId == "D.1" && $0.questionNumber == 4 }

    if case .evet = q3?.answer, case .evet = q4?.answer {
        return false // Disable question 5
    }
    return true
}
```

#### PDFService
Handles PDF rendering and generation:
- Loads PDF templates from bundle or Firebase
- Renders pages as images
- Creates fillable overlays
- Generates completed PDFs with annotations
- Finds fields at tap coordinates

### 3. ViewModels

#### FormViewModel
Central state manager for forms:
- Loads and saves forms
- Updates responses with conditional logic
- Manages equipment info and attendees
- Validates forms before completion
- Auto-saves every 30 seconds
- Exports PDFs

**Key Features:**
- `@Published` properties for reactive UI updates
- Async/await for Firebase operations
- Automatic validation
- L1/L2 lock checking

### 4. Views

#### FormListView
Displays all user forms:
- Grouped by form type
- Shows status badges
- Displays completion percentage
- Lock indicator for L2 forms
- Create new form button

#### FormDetailView
Main form-filling interface:
- Shows PDF with interactive overlays
- Progress bar
- Equipment info, attendees, problem log menus
- Complete form button with validation
- Export options (share/save)

#### PDFAnnotationView
Interactive PDF viewer:
- Renders PDF pages
- Overlays checkboxes and text fields
- Handles tap gestures
- Scales coordinates to screen size
- Applies visual feedback for enabled/disabled questions
- Shows selected checkboxes

#### Component Sheets
- **EquipmentInfoSheet**: Form for equipment details
- **AttendeesSheet**: Manage attendees with signatures
- **ProblemLogSheet**: Track and document problems
- **SignaturePadView**: PencilKit-based signature capture

## Key Features Implementation

### 1. Conditional Logic

The conditional logic system automatically enables/disables questions based on previous answers:

```swift
// In FormViewModel.updateResponse()
func updateResponse(sectionId: String, questionNumber: Int, answer: Answer) {
    // Update the specific response
    form.responses[index].answer = answer

    // Apply conditional logic - this will evaluate all rules
    ConditionalLogicEngine.applyConditionalLogic(
        to: &form.responses,
        formType: form.formType,
        level: form.level
    )
}
```

### 2. L1 → L2 Locking

L2 forms are locked until the corresponding L1 form is completed:

```swift
// Check before opening L2 form
if level == .l2 {
    let isL1Completed = try await firebaseService.isL1Completed(
        for: userId,
        formType: formType
    )

    if !isL1Completed {
        // Show alert: "Complete L1 first"
        return
    }
}
```

### 3. PDF Coordinate Mapping

Each form type has coordinate mappings for fields:

```swift
// Define coordinates for each field
FormField(
    id: "b1_evet",
    type: .checkbox,
    rect: CGRect(x: 650, y: 250, width: 30, height: 30),
    sectionId: "B",
    questionNumber: 1,
    checkboxOption: .evet
)
```

**Finding Coordinates:**
1. Open PDF in Preview
2. Use Inspector to get coordinates (Tools > Show Inspector)
3. Note: PDF coordinates start at bottom-left (0,0)
4. You may need to convert: `adjustedY = pageHeight - actualY`

### 4. Form Validation

Multi-level validation before completion:

```swift
// Equipment info validation
if info.name.isEmpty || info.location.isEmpty {
    errors.append("Required field missing")
}

// Response validation
for response in responses where response.isRequired && response.isEnabled {
    if case .none = response.answer {
        errors.append("Question \(response.sectionId).\(questionNumber) required")
    }
}

// Attendee validation
if attendees.isEmpty || attendees[0].signatureData == nil {
    errors.append("At least one signed attendee required")
}
```

### 5. Auto-Save

Forms automatically save every 30 seconds:

```swift
private func setupAutoSave() {
    autoSaveTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { _ in
        Task { @MainActor in
            if self.isDirty {
                await self.saveForm()
            }
        }
    }
}
```

### 6. PDF Export

Generate filled PDF with all responses:

```swift
func exportPDF() async -> Data? {
    let template = FormTemplate(formType: form.formType, level: form.level)

    // Generate PDF with annotations
    let pdfData = try PDFService.generateFilledPDF(
        template: template,
        form: form
    )

    // Upload to Firebase Storage
    let url = try await firebaseService.uploadFilledPDF(
        data: pdfData,
        userId: userId,
        formId: formId
    )

    return pdfData
}
```

## Customization Guide

### Adding New Form Types

1. **Add enum case** in `FormTypes.swift`:
```swift
enum FormType: String, CaseIterable {
    case newType = "NewType"
}
```

2. **Create PDF template mapping**:
```swift
var pdfTemplateName: String {
    case .newType: return "newtype_template"
}
```

3. **Add coordinate mapping** in `FormField.swift`:
```swift
static func newTypeL2Fields() -> [FormField] {
    // Define all fields with coordinates
}
```

4. **Add conditional rules** if needed in `ConditionalLogicEngine.swift`:
```swift
static let newTypeL2Rules: [ConditionalRule] = [
    // Define rules
]
```

### Adding New Validation Rules

In `FormValidator.swift`:
```swift
static func validateCustomField(_ field: CustomType) -> [String] {
    var errors: [String] = []

    if field.property.isEmpty {
        errors.append("Property is required")
    }

    return errors
}
```

### Adding New Sections to Forms

1. Update `FormField` coordinate mappings
2. Add questions to `QuestionResponse` initialization
3. Update validation if needed
4. Add conditional logic rules if questions depend on each other

## Testing Strategy

### Unit Tests
- Test conditional logic rules
- Test form validation
- Test coordinate transformations

### Integration Tests
- Test Firebase operations
- Test PDF generation
- Test form state management

### UI Tests
- Test form creation flow
- Test checkbox selection
- Test L1→L2 locking
- Test form completion

### Manual Testing Checklist

1. **Form Creation**
   - [ ] Can create L1 forms for all types
   - [ ] L2 forms are locked initially
   - [ ] Forms appear in list immediately

2. **Form Filling**
   - [ ] Checkboxes are mutually exclusive per row
   - [ ] Text fields open keyboard
   - [ ] Equipment info saves correctly
   - [ ] Conditional logic disables questions

3. **Validation**
   - [ ] Cannot complete without required fields
   - [ ] Cannot complete without attendee signature
   - [ ] Validation errors are clear

4. **L1→L2 Flow**
   - [ ] L2 locked before L1 completion
   - [ ] L2 unlocks after L1 completed
   - [ ] Lock icon shows correctly

5. **PDF Export**
   - [ ] Exported PDF shows all answers
   - [ ] Checkmarks render correctly
   - [ ] Text fields display values
   - [ ] Signatures appear

## Performance Optimization

### PDF Rendering
- Use image caching for rendered pages
- Render at appropriate scale (2x for Retina)
- Only render visible page for multi-page PDFs

### Firebase
- Use pagination for large form lists
- Implement offline persistence
- Batch write operations when possible

### Memory
- Release PDF documents when not needed
- Compress signature images before storage
- Clean up listeners on view dismissal

## Security Considerations

### Firebase Rules
- Ensure users can only access their own data
- Validate data on server side
- Use Firebase Auth for production

### Data Privacy
- Don't store sensitive data in plain text
- Encrypt signatures and personal info
- Implement data retention policies

### Code Security
- Validate all user inputs
- Sanitize text before PDF generation
- Use HTTPS for all network calls

## Deployment Checklist

- [ ] Replace GoogleService-Info.plist with production config
- [ ] Update Firebase security rules
- [ ] Enable Firebase Authentication
- [ ] Add app icons and launch screen
- [ ] Test on multiple device sizes
- [ ] Implement analytics
- [ ] Add crash reporting
- [ ] Enable offline mode
- [ ] Optimize PDF templates
- [ ] Add localization (Turkish/English)
- [ ] Submit to App Store

## Troubleshooting

### Common Issues

**PDF not rendering:**
- Check PDF file is in bundle
- Verify file name matches template
- Check PDF is valid (open in Preview)

**Checkboxes not working:**
- Verify coordinates are correct
- Check PDF coordinate system (bottom-left origin)
- Test on actual device, not just simulator

**Firebase errors:**
- Check GoogleService-Info.plist
- Verify internet connection
- Check Firestore rules allow access

**Conditional logic not working:**
- Add debug logs to rule evaluation
- Check question IDs match exactly
- Verify responses are updating

## Future Enhancements

- Offline mode with local database
- Multi-language support (Turkish/English)
- Cloud sync across devices
- PDF template editor
- Bulk form operations
- Analytics dashboard
- Form templates library
- Photo attachments
- Voice notes
- NFC equipment tagging
