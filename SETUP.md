# Setup Guide - iOS Inspection Forms App

## Prerequisites

- Xcode 15.0 or later
- iOS 16.0+ deployment target
- Swift 5.9+
- Firebase account
- CocoaPods or Swift Package Manager

## Firebase Setup

### 1. Create Firebase Project

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Click "Add project"
3. Enter project name: "Inspection Forms"
4. Follow the setup wizard

### 2. Add iOS App to Firebase

1. In Firebase Console, click "Add app" and select iOS
2. Enter Bundle ID: `com.inspection.forms`
3. Download `GoogleService-Info.plist`
4. Replace the template file at `Sources/GoogleService-Info.plist` with your downloaded file

### 3. Enable Firebase Services

#### Firestore Database
1. Go to Firestore Database in Firebase Console
2. Click "Create database"
3. Start in **test mode** (for development)
4. Choose a location close to your users
5. Click "Enable"

#### Firebase Storage
1. Go to Storage in Firebase Console
2. Click "Get started"
3. Start in **test mode** (for development)
4. Click "Done"

#### Firebase Authentication (Optional)
1. Go to Authentication in Firebase Console
2. Click "Get started"
3. Enable "Email/Password" sign-in method

### 4. Firestore Security Rules (Production)

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /inspections/{userId}/forms/{formId} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

### 5. Storage Security Rules (Production)

```javascript
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /templates/{fileName} {
      allow read: if request.auth != null;
    }
    match /filled_forms/{userId}/{fileName} {
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

## Project Setup

### 1. Install Dependencies

Using **Swift Package Manager** (Recommended):
- Open the project in Xcode
- Dependencies are already configured in `Package.swift`
- Xcode will automatically download Firebase SDK

OR using **CocoaPods**:

```bash
pod init
# Add to Podfile:
# pod 'Firebase/Firestore'
# pod 'Firebase/Storage'
# pod 'Firebase/Auth'
pod install
# Open .xcworkspace file instead of .xcodeproj
```

### 2. Add PDF Templates

1. Create PDF form templates for each equipment type
2. Place them in `Sources/Resources/` with these names:
   - `trafo_template_L1.pdf`
   - `trafo_template_L2.pdf`
   - `topraklama_template_L1.pdf`
   - `topraklama_template_L2.pdf`
   - `rmu_template_L1.pdf`
   - `rmu_template_L2.pdf`
   - `ups_template_L1.pdf`
   - `ups_template_L2.pdf`
   - `generator_template_L1.pdf`
   - `generator_template_L2.pdf`

3. Ensure they're added to the target in Xcode

### 3. Configure Coordinate Mappings

The coordinate mappings in `FormField.swift` need to be adjusted for your actual PDF templates:

1. Open each PDF in Preview or Adobe Acrobat
2. Identify the coordinates of each checkbox and text field
3. Update the `FormTemplate.trafoL2Fields()` and `FormTemplate.topraklamaL2Fields()` methods
4. Add similar methods for other form types

**Tips for finding coordinates:**
- Use Preview's Inspector tool (Tools > Show Inspector)
- Measure from top-left corner
- PDF coordinates: origin (0,0) is bottom-left
- You may need to adjust Y coordinates: `pageHeight - actualY`

### 4. Build and Run

1. Open `InspectionFormsApp.xcodeproj` in Xcode
2. Select your target device or simulator
3. Press `Cmd + R` to build and run
4. Use "Continue as Demo User" to skip authentication

## Testing Checklist

- [ ] App launches without crashes
- [ ] Firebase connection works
- [ ] Can create new forms
- [ ] PDF templates load correctly
- [ ] Can fill text fields
- [ ] Can select checkboxes
- [ ] Conditional logic works (test D.1 questions 3, 4, 5)
- [ ] L2 forms are locked until L1 is completed
- [ ] Equipment info saves correctly
- [ ] Attendee signatures work
- [ ] Problem log entries save
- [ ] Form validation works
- [ ] Can complete and export PDF

## Troubleshooting

### Firebase Connection Issues
- Verify `GoogleService-Info.plist` is correct
- Check Bundle ID matches Firebase app
- Ensure Firebase is initialized in `InspectionFormsApp.swift`

### PDF Not Loading
- Verify PDF files are in the bundle
- Check file names match exactly
- Ensure PDFs are added to target

### Coordinate Issues
- PDFs may have different page sizes
- Test on actual device, not just simulator
- Use PDF coordinate debugging (add visual guides)

### Build Errors
- Clean build folder: `Cmd + Shift + K`
- Delete Derived Data
- Restart Xcode
- Verify Swift version and deployment target

## Production Deployment

Before releasing to production:

1. **Update Firebase Security Rules** (see above)
2. **Enable Firebase Authentication** properly
3. **Add proper error handling and logging**
4. **Test on multiple device sizes**
5. **Add analytics and crash reporting**
6. **Implement proper user management**
7. **Add data backup/export features**
8. **Test offline functionality**
9. **Optimize PDF rendering performance**
10. **Add app icons and splash screens**

## Support

For issues or questions:
- Check the README.md
- Review Firebase documentation
- Check Xcode console for errors
- Verify all setup steps completed
