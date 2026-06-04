# WasteWise - Quick Setup Checklist

Use this checklist to track your first-time setup progress.

## Prerequisites Checklist

- [ ] Flutter SDK 3.11+ installed (`flutter --version`)
- [ ] Dart SDK 3.11+ installed
- [ ] Python 3.12+ installed (`python3 --version`)
- [ ] Node.js 20+ and npm installed (`node --version`)
- [ ] Firebase CLI installed (`firebase --version`)
- [ ] Android Studio or Xcode installed
- [ ] Git installed
- [ ] Firebase project created at console.firebase.google.com
- [ ] Google Cloud Platform account with billing enabled

---

## Setup Checklist (Follow in Order)

### 1. Project Setup
- [ ] Clone repository
- [ ] Install Flutter dependencies (`flutter pub get`)

### 2. Firebase Configuration
- [ ] Enable Authentication (Email/Password)
- [ ] Create Firestore Database (production mode)
- [ ] Enable Firebase Storage
- [ ] Enable Cloud Functions
- [ ] Add Android app → download `google-services.json`
- [ ] Add iOS app → download `GoogleService-Info.plist`
- [ ] Generate service account key → save as `service-account-key.json`
- [ ] Login to Firebase CLI (`firebase login`)
- [ ] Select project (`firebase use --add`)

### 3. Google Maps Setup
- [ ] Enable Maps SDK for Android
- [ ] Enable Maps SDK for iOS
- [ ] Enable Geocoding API
- [ ] Enable billing on Google Cloud
- [ ] Create API Key
- [ ] Add API key to `AndroidManifest.xml`
- [ ] Add API key to `AppDelegate.swift`

### 4. Deploy Firebase Infrastructure
- [ ] Deploy Firestore rules (`firebase deploy --only firestore:rules`)
- [ ] Deploy Firestore indexes (`firebase deploy --only firestore:indexes`)

### 5. ML Model Setup
- [ ] Create Python virtual environment (`python3 -m venv ml_model/venv`)
- [ ] Activate virtual environment
- [ ] Install Python dependencies (`pip install -r ml_model/requirements.txt`)
- [ ] Create `ml_model/.env` from `.env.template`
- [ ] Update `.env` with your credentials

### 6. Generate Test Data
- [ ] Run synthetic dataset generator (`python3 ml_model/generate_synthetic_dataset.py`)
- [ ] Upload to Firestore (`python3 ml_model/upload_to_firestore.py`)
- [ ] Verify data in Firestore Console

### 7. Train ML Model
- [ ] Train model (`python3 ml_model/train_model.py`)
- [ ] Verify model files created in `ml_model/models/`

### 8. Deploy Cloud Functions
- [ ] Install function dependencies (`cd functions && npm install`)
- [ ] Deploy all functions (`firebase deploy --only functions`)
- [ ] Check deployment status in Firebase Console

### 9. Verification
- [ ] Run setup verification (`python3 ml_model/verify_setup.py`)
- [ ] All checks pass ✅

### 10. Generate Initial Predictions
- [ ] Run manual predictions (`python3 ml_model/run_predictions_manual.py`)
- [ ] Check `ml_predictions` collection in Firestore
- [ ] Predictions exist for test businesses ✅

### 11. Run Flutter App
- [ ] Connect device/emulator (`flutter devices`)
- [ ] Run app (`flutter run`)
- [ ] App launches successfully ✅

### 12. Create Test Users
- [ ] Register test business account
- [ ] Register test customer account
- [ ] Register test charity account
- [ ] All user types can login ✅

---

## Post-Setup Testing

### Test Location Features
- [ ] Business can select location on map during registration
- [ ] Customer sees businesses sorted by distance
- [ ] Distance displayed correctly on business cards
- [ ] Location permission requested on iOS/Android

### Test ML Predictions
- [ ] Login as business
- [ ] Navigate to "AI Predictions" tab
- [ ] See prediction data for menu items
- [ ] Confidence levels displayed correctly

### Test Charity Cart
- [ ] Login as charity
- [ ] Browse available donations
- [ ] Add items to cart
- [ ] View cart shows correct items
- [ ] Submit cart requests successfully
- [ ] Cart clears after submission

### Test Cloud Functions
- [ ] Check function logs (`firebase functions:log`)
- [ ] No errors in logs
- [ ] Functions execute on schedule

---

## Daily Operations Checklist

### For Development
- [ ] Start Flutter app (`flutter run`)
- [ ] Monitor function logs (optional)
- [ ] Re-generate predictions if testing ML changes

### For Production
- [ ] Monitor Firebase Console for errors
- [ ] Check daily prediction generation (3 AM)
- [ ] Review sales aggregation logs (2 AM)
- [ ] Monitor API usage and costs

---

## New Business Onboarding Checklist

When a real business joins:

### Initial Setup
- [ ] Business completes registration in app
- [ ] Business selects location on map
- [ ] Business uploads logo/photos
- [ ] Business adds menu items
- [ ] Business configures discount rules

### Monitoring (First 30 Days)
- [ ] Verify business document in Firestore
- [ ] Check location data (lat/long) exists
- [ ] Monitor sales logs collection
- [ ] Weekly check-in with business owner
- [ ] Gather feedback on features

### After 30 Days
- [ ] Check ML predictions appearing
- [ ] Review prediction confidence levels
- [ ] Analyze waste reduction metrics
- [ ] Optimize discount strategies

### After 60 Days
- [ ] High confidence predictions available
- [ ] Full analytics available
- [ ] Review business performance
- [ ] Plan optimizations

---

## Troubleshooting Quick Reference

### App Won't Build
```bash
flutter clean
flutter pub get
flutter run
```

### Maps Not Loading
- Check API key in AndroidManifest.xml and AppDelegate.swift
- Verify billing enabled in Google Cloud Console
- Check APIs are enabled

### Predictions Not Appearing
```bash
cd ml_model
python3 verify_setup.py
python3 run_predictions_manual.py
```

### Cloud Functions Failing
```bash
firebase functions:log --only fetchDailyPredictions
firebase deploy --only functions
```

### Firestore Permission Denied
```bash
firebase deploy --only firestore:rules
```

---

## Essential Commands Reference

### Flutter
```bash
flutter pub get              # Install dependencies
flutter run                  # Run app
flutter clean                # Clean build
flutter analyze              # Check for issues
flutter doctor               # Check setup
```

### Firebase
```bash
firebase login               # Login to Firebase
firebase use --add           # Select project
firebase deploy              # Deploy everything
firebase deploy --only firestore:rules    # Deploy rules only
firebase deploy --only functions          # Deploy functions only
firebase functions:log       # View function logs
```

### Python (from ml_model/)
```bash
python3 verify_setup.py               # Verify configuration
python3 train_model.py                # Train ML model
python3 run_predictions_manual.py     # Generate predictions
python3 generate_synthetic_dataset.py # Create test data
python3 upload_to_firestore.py        # Upload test data
```

### Virtual Environment
```bash
# Activate (Mac/Linux)
source venv/bin/activate

# Activate (Windows)
venv\Scripts\activate

# Deactivate
deactivate
```

---

## Important Files to Keep Secure

**NEVER commit these to Git:**
- `service-account-key.json`
- `ml_model/.env`
- `.env` (if you create one)
- Any files ending in `.key` or `.pem`

**Already in .gitignore:**
- `google-services.json` (Android)
- `GoogleService-Info.plist` (iOS)
- `venv/` directories
- `node_modules/` directories

---

## Success Indicators

You know setup is successful when:

✅ Flutter app runs without errors
✅ All three user types can register and login
✅ Google Maps loads and shows locations
✅ Businesses can add items and see predictions
✅ Customers see distance to businesses
✅ Charities can request donations via cart
✅ Cloud Functions execute on schedule
✅ Firestore collections populate correctly
✅ No errors in Firebase Console

---

## Getting Help

1. Check main `README.md` for detailed documentation
2. Review specific guides in root directory (*.md files)
3. Run verification scripts to diagnose issues
4. Check Firebase Console for errors
5. Review function logs for backend issues

---

**Last Updated:** May 2026
**Version:** 1.0.0

For detailed information, see the main [README.md](README.md)
