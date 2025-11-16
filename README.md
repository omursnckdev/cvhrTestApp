# iOS Electrical Inspection Forms App

A comprehensive SwiftUI application for completing Turkish electrical equipment inspection forms on mobile devices.

## Features

- **PDF Form Management**: Display and annotate PDF templates for TRAFO, Topraklama, RMU, UPS, and Generator tests
- **Interactive Forms**: Fill text fields and checkboxes directly on PDF documents
- **Conditional Logic**: Automatically enable/disable questions based on previous answers
- **Level Dependencies**: L1 forms must be completed before L2 forms are accessible
- **Cloud Storage**: Firebase Firestore for form data and Firebase Storage for PDFs
- **Form Validation**: Required field validation and completion rules
- **PDF Export**: Generate filled PDFs with all responses

## Technical Stack

- **SwiftUI**: Modern declarative UI framework
- **PDFKit**: PDF rendering and annotation
- **Firebase**: Cloud storage and authentication
- **Combine**: Reactive data flow

## Project Structure

```
Sources/
├── Models/              # Data models and types
├── Views/               # SwiftUI views
├── ViewModels/          # Business logic and state management
├── Services/            # Firebase and PDF services
├── Components/          # Reusable UI components
├── Utils/               # Helper functions and extensions
└── Resources/           # PDF templates and assets
```

## Setup

1. Add your `GoogleService-Info.plist` to the project
2. Install dependencies via Swift Package Manager
3. Build and run on iOS 16.0+

## Business Rules

### Level Dependencies
- L1 forms must be completed before L2 forms can be accessed
- Visual indicators show locked forms
- Alerts notify users of missing prerequisites

### Question Dependencies
- Conditional logic disables questions based on previous answers
- Example: If Q3 AND Q4 are "EVET", Q5 is disabled

### Validation
- Required fields must be filled
- One checkbox selection per row
- At least one attendee signature required

## Form Types

- **TRAFO**: Transformer inspection
- **Topraklama**: Grounding tests
- **RMU**: Ring main unit inspection
- **UPS**: Uninterruptible power supply tests
- **Generator**: Generator inspection

## License

Proprietary - All rights reserved
