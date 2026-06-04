# WasteWise - Command Reference Guide

Quick reference for common operations and commands.

---

## Table of Contents
- [Flutter Commands](#flutter-commands)
- [Firebase Commands](#firebase-commands)
- [ML Model Commands](#ml-model-commands)
- [Development Workflow](#development-workflow)
- [Deployment](#deployment)
- [Monitoring & Debugging](#monitoring--debugging)

---

## Flutter Commands

### Setup & Dependencies
```bash
# Install dependencies
flutter pub get

# Update dependencies
flutter pub upgrade

# Clean build cache
flutter clean

# Analyze code for issues
flutter analyze

# Check Flutter setup
flutter doctor

# Fix common setup issues
flutter doctor -v
```

### Running the App
```bash
# List available devices
flutter devices

# Run on default device
flutter run

# Run on specific device
flutter run -d <device-id>

# Run in release mode
flutter run --release

# Run with verbose logging
flutter run -v

# Hot reload (during development)
# Press 'r' in terminal

# Hot restart (during development)
# Press 'R' in terminal
```

### Building
```bash
# Build Android APK
flutter build apk

# Build Android App Bundle
flutter build appbundle

# Build iOS app
flutter build ios

# Build for release
flutter build apk --release
flutter build ios --release
```

### Testing
```bash
# Run all tests
flutter test

# Run specific test file
flutter test test/widget_test.dart

# Run tests with coverage
flutter test --coverage
```

---

## Firebase Commands

### Authentication & Setup
```bash
# Install Firebase CLI
npm install -g firebase-tools

# Check version
firebase --version

# Login to Firebase
firebase login

# Logout
firebase logout

# Select project
firebase use --add

# Show current project
firebase use

# List all projects
firebase projects:list
```

### Deployment
```bash
# Deploy everything
firebase deploy

# Deploy specific services
firebase deploy --only firestore:rules
firebase deploy --only firestore:indexes
firebase deploy --only functions
firebase deploy --only storage

# Deploy specific function
firebase deploy --only functions:fetchDailyPredictions
firebase deploy --only functions:aggregateDailySales

# Deploy with debug info
firebase deploy --debug
```

### Functions
```bash
# View function logs (all)
firebase functions:log

# View logs for specific function
firebase functions:log --only fetchDailyPredictions

# View logs with limit
firebase functions:log --limit 50

# Follow logs in real-time (like tail -f)
firebase functions:log --follow

# View logs from specific time
firebase functions:log --since 2h
firebase functions:log --since "2026-05-06"
```

### Emulators (Local Testing)
```bash
# Start all emulators
firebase emulators:start

# Start specific emulators
firebase emulators:start --only firestore,functions

# Export emulator data
firebase emulators:export ./emulator-data

# Import emulator data
firebase emulators:start --import ./emulator-data
```

### Firestore
```bash
# Deploy Firestore rules
firebase deploy --only firestore:rules

# Deploy Firestore indexes
firebase deploy --only firestore:indexes

# Delete all Firestore data (DANGER!)
# (Use Firebase Console for this)
```

---

## ML Model Commands

### Environment Setup
```bash
# Navigate to ML directory
cd ml_model

# Create virtual environment
python3 -m venv venv

# Activate virtual environment
# Mac/Linux:
source venv/bin/activate
# Windows:
venv\Scripts\activate

# Deactivate virtual environment
deactivate

# Install dependencies
pip install -r requirements.txt

# Update pip
pip install --upgrade pip

# List installed packages
pip list

# Check for outdated packages
pip list --outdated
```

### Data Operations
```bash
# Generate synthetic test data
python3 generate_synthetic_dataset.py

# Upload data to Firestore
python3 upload_to_firestore.py

# Export sales logs from Firestore
python3 export_sales_logs.py

# Update business IDs in dataset
python3 update_business_id.py

# Adapt Kaggle dataset (if using external data)
python3 adapt_kaggle_dataset.py
```

### Model Training & Prediction
```bash
# Verify setup and configuration
python3 verify_setup.py

# Train ML model
python3 train_model.py

# Generate predictions manually
python3 run_predictions_manual.py

# Feature engineering
python3 feature_engineering.py

# Make predictions (lower level)
python3 predict.py

# Deploy model to Vertex AI
python3 deploy_to_vertex.py
```

### Interactive Menu (Recommended)
```bash
# Mac/Linux
./ml_predictions_quickstart.sh

# Windows
ml_predictions_quickstart.bat

# Menu options:
# 1) Test predictions locally
# 2) Deploy to Cloud Functions
# 3) View function logs
# 4) Retrain ML model
# 5) Open documentation
```

---

## Development Workflow

### Daily Development
```bash
# 1. Start development
cd /path/to/wasteless

# 2. Update code
git pull origin main

# 3. Install any new dependencies
flutter pub get
cd ml_model && pip install -r requirements.txt

# 4. Run the app
flutter run

# 5. Watch logs (optional, in another terminal)
firebase functions:log --follow
```

### Making Changes

#### Flutter Changes
```bash
# 1. Make code changes
# 2. Hot reload (press 'r' in terminal)
# 3. Test changes
# 4. Run analyzer
flutter analyze

# 5. Commit changes
git add .
git commit -m "Your message"
git push
```

#### ML Model Changes
```bash
cd ml_model

# 1. Activate virtual environment
source venv/bin/activate

# 2. Make changes to model
# 3. Retrain model
python3 train_model.py

# 4. Test predictions locally
python3 run_predictions_manual.py

# 5. If satisfied, deploy functions
cd ..
firebase deploy --only functions

# 6. Monitor logs
firebase functions:log --only fetchDailyPredictions --follow
```

#### Cloud Functions Changes
```bash
cd functions

# 1. Make changes to function code
# 2. Test locally (optional)
firebase emulators:start --only functions

# 3. Deploy
firebase deploy --only functions

# 4. Monitor logs
firebase functions:log --follow
```

---

## Deployment

### First Deployment
```bash
# 1. Ensure all setup is complete
python3 ml_model/verify_setup.py

# 2. Deploy Firestore rules and indexes
firebase deploy --only firestore:rules,firestore:indexes

# 3. Deploy Cloud Functions
firebase deploy --only functions

# 4. Verify deployment
firebase functions:log --limit 10

# 5. Test the app
flutter run
```

### Update Deployment
```bash
# Quick update (functions only)
firebase deploy --only functions

# Full deployment
firebase deploy

# Specific function update
firebase deploy --only functions:fetchDailyPredictions
```

### Production Deployment
```bash
# 1. Test thoroughly in development
flutter run --release

# 2. Build production apps
flutter build apk --release    # Android
flutter build ios --release    # iOS

# 3. Deploy backend
firebase deploy

# 4. Monitor for issues
firebase functions:log --follow

# 5. Check Firebase Console for errors
# Visit: https://console.firebase.google.com/
```

---

## Monitoring & Debugging

### Check System Status
```bash
# Flutter
flutter doctor -v

# Firebase
firebase use

# Python environment
python3 --version
pip list

# Node.js
node --version
npm --version

# Firebase CLI
firebase --version
```

### View Logs

#### Flutter App Logs
```bash
# While running
flutter run -v

# Device logs (Android)
adb logcat

# Device logs (iOS)
# Use Xcode Console
```

#### Cloud Function Logs
```bash
# Real-time logs
firebase functions:log --follow

# Last 50 entries
firebase functions:log --limit 50

# Logs from last 2 hours
firebase functions:log --since 2h

# Specific function
firebase functions:log --only fetchDailyPredictions
```

#### Firebase Console
```
Visit: https://console.firebase.google.com/
- Functions → Logs
- Firestore → Usage
- Authentication → Users
- Storage → Files
```

### Debugging Common Issues

#### Flutter Not Building
```bash
flutter clean
rm -rf pubspec.lock
flutter pub get
flutter doctor
flutter run
```

#### Maps Not Working
```bash
# Check API key in files:
cat android/app/src/main/AndroidManifest.xml | grep API_KEY
cat ios/Runner/AppDelegate.swift | grep provideAPIKey

# Verify APIs enabled in Google Cloud Console
```

#### ML Predictions Not Working
```bash
cd ml_model
source venv/bin/activate

# Run verification
python3 verify_setup.py

# Check if model exists
ls -la models/

# Test predictions manually
python3 run_predictions_manual.py

# Check Firestore
# Visit Firebase Console → Firestore → ml_predictions
```

#### Cloud Functions Failing
```bash
# View detailed logs
firebase functions:log --only fetchDailyPredictions --limit 100

# Check function config
firebase functions:config:get

# Re-deploy
firebase deploy --only functions

# Check for errors in console
# Visit Firebase Console → Functions → Logs
```

### Performance Monitoring
```bash
# Check Firebase usage
# Visit: Firebase Console → Usage and billing

# Monitor function performance
# Visit: Firebase Console → Functions → Dashboard

# Check Firestore usage
# Visit: Firebase Console → Firestore Database → Usage

# Google Maps API usage
# Visit: Google Cloud Console → APIs & Services → Dashboard
```

---

## Quick Fixes

### Reset Everything (Nuclear Option)
```bash
# Flutter
flutter clean
rm -rf pubspec.lock
flutter pub get

# ML Model
cd ml_model
rm -rf venv
python3 -m venv venv
source venv/bin/activate
pip install -r requirements.txt

# Cloud Functions
cd functions
rm -rf node_modules package-lock.json
npm install
```

### Fix Permission Issues
```bash
# Make scripts executable
chmod +x ml_predictions_quickstart.sh
chmod +x ml_model/run_predictions_manual.py
chmod +x ml_model/verify_setup.py
```

### Clear Firestore Test Data
```
# Use Firebase Console (safer)
1. Go to Firestore Database
2. Select test documents
3. Delete manually

# For bulk delete, write a script or use Firebase CLI with caution
```

---

## Useful Aliases (Optional)

Add to your `~/.bashrc` or `~/.zshrc`:

```bash
# WasteWise shortcuts
alias ww='cd /path/to/wasteless'
alias wwrun='flutter run'
alias wwclean='flutter clean && flutter pub get'
alias wwlogs='firebase functions:log --follow'

# ML Model shortcuts
alias wwml='cd /path/to/wasteless/ml_model && source venv/bin/activate'
alias wwtrain='cd /path/to/wasteless/ml_model && python3 train_model.py'
alias wwpredict='cd /path/to/wasteless/ml_model && python3 run_predictions_manual.py'

# Firebase shortcuts
alias wwdeploy='firebase deploy'
alias wwdeployf='firebase deploy --only functions'
```

---

## Emergency Contacts & Resources

### Documentation
- Main README: `README.md`
- Setup Checklist: `SETUP_CHECKLIST.md`
- ML Guides: `ML_*.md` files
- Location Guides: `LOCATION_*.md` files
- Charity Cart: `CHARITY_CART_*.md` files

### External Resources
- Flutter: https://docs.flutter.dev/
- Firebase: https://firebase.google.com/docs
- Google Maps: https://developers.google.com/maps
- XGBoost: https://xgboost.readthedocs.io/

### Important URLs
- Firebase Console: https://console.firebase.google.com/
- Google Cloud Console: https://console.cloud.google.com/
- Firebase CLI Reference: https://firebase.google.com/docs/cli

---

**Last Updated:** May 2026

Keep this file handy for quick reference during development!
