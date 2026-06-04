# WasteWise - Food Waste Reduction Platform

WasteWise is a comprehensive Flutter application that connects businesses, customers, and charities to reduce food waste through AI-powered demand prediction, location-based services, and donation management.

## Table of Contents

- [Overview](#overview)
- [Key Features](#key-features)
- [Tech Stack](#tech-stack)
- [First-Time Setup](#first-time-setup)
- [Running the Application](#running-the-application)
- [New Business Onboarding](#new-business-onboarding)
- [ML Model & Predictions](#ml-model--predictions)
- [Project Structure](#project-structure)
- [Documentation](#documentation)
- [Troubleshooting](#troubleshooting)

---

## Overview

WasteWise helps businesses predict demand, reduce overstock, and donate surplus food to charities. The platform uses machine learning to forecast inventory needs and connects stakeholders through a location-aware mobile app.

### User Types

1. **Businesses** - Restaurants, bakeries, cafes that want to reduce waste
2. **Customers** - People who buy discounted surplus food
3. **Charities** - Organizations that collect donated food

---

## Key Features

### For Businesses
- AI-powered demand prediction (XGBoost model)
- Inventory management with discount automation
- Location-based business registration
- Sales analytics and reporting
- Donation management

### For Customers
- Browse nearby businesses (sorted by distance)
- Real-time inventory with discounts
- Location-based search
- Purchase tracking

### For Charities
- Shopping cart for bulk donation requests
- Browse available donations from all businesses
- Donation request management
- Pickup coordination

### Platform Features
- Google Maps integration
- Real-time location tracking
- Firebase backend (Firestore, Auth, Storage, Functions)
- Automated daily ML predictions
- Daily sales aggregation

---

## Tech Stack

**Frontend:**
- Flutter 3.11+ (Dart)
- Provider for state management
- Google Maps Flutter
- Firebase SDK

**Backend:**
- Firebase Firestore (database)
- Firebase Authentication (auth)
- Firebase Storage (images)
- Firebase Cloud Functions (Node.js 20)

**ML/AI:**
- Python 3.12
- XGBoost (demand forecasting)
- Pandas, NumPy, Scikit-learn
- Google Vertex AI (optional deployment)

**APIs:**
- Google Maps API (Android, iOS, Geocoding)
- Firebase Admin SDK

---

## First-Time Setup

Follow these steps **in order** to set up the project for the first time.

### Prerequisites

Before starting, ensure you have:
- Flutter SDK 3.11 or higher (`flutter --version`)
- Dart SDK 3.11 or higher
- Python 3.12 or higher (`python3 --version`)
- Node.js 20+ and npm (`node --version`)
- Firebase CLI (`npm install -g firebase-tools`)
- Git
- Android Studio / Xcode (for mobile development)
- A Firebase project created at https://console.firebase.google.com/
- A Google Cloud Platform account with billing enabled

### Step 1: Clone the Repository

```bash
git clone <your-repo-url>
cd wasteless
```

### Step 2: Firebase Setup

#### 2.1 Create Firebase Project
1. Go to https://console.firebase.google.com/
2. Create a new project (e.g., "wasteless-prod")
3. Enable Google Analytics (optional)

#### 2.2 Enable Firebase Services
In your Firebase Console:
- **Authentication**: Enable Email/Password provider
- **Firestore Database**: Create database in production mode
- **Storage**: Enable Firebase Storage
- **Functions**: Enable Cloud Functions

#### 2.3 Register Apps
1. Add Android app:
   - Package name: `com.example.wasteless`
   - Download `google-services.json` → place in `android/app/`
   
2. Add iOS app:
   - Bundle ID: `com.example.wasteless`
   - Download `GoogleService-Info.plist` → place in `ios/Runner/`

#### 2.4 Generate Service Account Key
1. Firebase Console → Project Settings → Service Accounts
2. Click "Generate new private key"
3. Save as `service-account-key.json` in project root
4. **NEVER commit this file to Git!**

#### 2.5 Configure Firebase CLI
```bash
firebase login
firebase use --add  # Select your project
```

### Step 3: Google Maps API Setup

#### 3.1 Enable APIs
1. Go to https://console.cloud.google.com/
2. Select your Firebase project
3. Enable these APIs:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Geocoding API
4. **Enable billing** (required for Google Maps)

#### 3.2 Create API Key
1. APIs & Services → Credentials
2. Create Credentials → API Key
3. Copy the API key

#### 3.3 Add API Key to Project

**Android:**
Edit `android/app/src/main/AndroidManifest.xml`:
```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="YOUR_GOOGLE_MAPS_API_KEY_HERE"/>
```

**iOS:**
Edit `ios/Runner/AppDelegate.swift`:
```swift
GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY_HERE")
```

### Step 4: Install Flutter Dependencies

```bash
flutter pub get
flutter pub upgrade
```

### Step 5: Deploy Firestore Rules & Indexes

```bash
# Deploy security rules
firebase deploy --only firestore:rules

# Deploy indexes
firebase deploy --only firestore:indexes
```

### Step 6: Python ML Environment Setup

```bash
# Navigate to ML model directory
cd ml_model

# Create virtual environment
python3 -m venv venv

# Activate virtual environment
# On Mac/Linux:
source venv/bin/activate
# On Windows:
# venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Create .env file
cp .env.template .env
```

Edit `ml_model/.env`:
```
FIREBASE_CREDENTIALS_PATH=../service-account-key.json
GOOGLE_CLOUD_PROJECT=your-project-id
GOOGLE_CLOUD_REGION=us-central1
VERTEX_AI_ENDPOINT_ID=
```

### Step 7: Generate Synthetic Dataset (First Time Only)

For initial testing, generate synthetic sales data:

```bash
cd ml_model
python3 generate_synthetic_dataset.py
python3 upload_to_firestore.py
```

This creates:
- 3 businesses with menu items
- 60 days of historical sales data
- Special days and events data

### Step 8: Train ML Model

```bash
cd ml_model
python3 train_model.py
```

This trains the XGBoost model and saves it to `ml_model/models/`.

### Step 9: Deploy Cloud Functions

```bash
# Install function dependencies
cd functions
npm install

# Deploy all functions
cd ..
firebase deploy --only functions

# Or deploy specific functions:
# firebase deploy --only functions:fetchDailyPredictions
# firebase deploy --only functions:aggregateDailySales
```

### Step 10: Verify Setup

```bash
cd ml_model
python3 verify_setup.py
```

This checks:
- Firebase connectivity
- Service account permissions
- ML model existence
- Python dependencies

### Step 11: Generate Initial Predictions

```bash
cd ml_model
python3 run_predictions_manual.py
```

Verify in Firebase Console:
- Collection: `ml_predictions`
- Should contain prediction documents for each business

### Step 12: Run the Flutter App

```bash
# Check device is connected
flutter devices

# Run on connected device/emulator
flutter run

# Or for release mode:
# flutter run --release
```

### Step 13: Create Test Users

**Option A: Through the App**
1. Launch the app
2. Register as Business/Customer/Charity
3. Complete the registration flow

**Option B: Firebase Console**
1. Authentication → Users → Add User
2. Set email/password
3. Create corresponding document in Firestore:
   - Collection: `businesses`, `customers`, or `charities`
   - Document ID: Same as Auth UID

---

## Running the Application

### Daily Development Workflow

```bash
# 1. Start Flutter app
flutter run

# 2. Watch function logs (optional)
firebase functions:log --only fetchDailyPredictions

# 3. Re-generate predictions (if needed)
cd ml_model && python3 run_predictions_manual.py
```

### Testing Location Features

1. Use a physical device (emulator location can be simulated)
2. Grant location permissions when prompted
3. For businesses: Select location on map during registration
4. For customers: Location detected automatically on home screen

### Testing ML Predictions

1. Login as a business user
2. Navigate to "AI Predictions" tab
3. View recommended quantities for tomorrow
4. Predictions update automatically at 3 AM daily

### Testing Charity Cart

1. Login as a charity user
2. Browse available donations
3. Add multiple items to cart
4. Open cart → adjust quantities → submit all requests

---

## New Business Onboarding

When a **new real business** joins the platform:

### Step 1: Business Registration
```
1. Business owner downloads WasteWise app
2. Selects "Register as Business"
3. Completes registration form:
   - Step 1: Business info (name, email, phone, password)
   - Step 2: Address & location (select on map)
   - Step 3: Business details (type, hours, description)
4. Uploads business logo/photo
5. Submits registration
```

### Step 2: Business Setup (First Login)
```
1. Business logs in
2. Adds menu items:
   - Name, description, category
   - Base price, available quantity
   - Upload item photos
3. Configures discount rules (optional):
   - Percentage-based (20%, 30%, 50%)
   - Time-based (discount at specific hours)
```

### Step 3: Initial Data Collection Period

**Days 1-30: Building History**
- Business operates normally
- Updates inventory daily
- System tracks sales automatically
- ML predictions use simple averaging (low confidence)

**Days 31-60: Improving Predictions**
- More historical data available
- ML model starts providing better predictions
- Confidence increases to "medium"

**Day 60+: Full ML Predictions**
- Sufficient data for accurate forecasts
- High confidence predictions
- Model considers seasonality, trends, special events

### Step 4: Monitor & Optimize

**Business Dashboard shows:**
- Daily sales analytics
- Waste reduction metrics
- AI prediction accuracy
- Customer feedback

**For Admin/Support:**
1. Monitor new business in Firestore Console:
   - Collection: `businesses`
   - Check document structure is correct
2. Verify location data:
   - Check `address.latitude` and `address.longitude` fields exist
3. Monitor sales logs:
   - Collection: `sales_logs`
   - Ensure data is being recorded
4. Check predictions:
   - Collection: `ml_predictions`
   - Verify predictions appear after 30+ days

### Step 5: Ongoing Support

**Weekly Check-in (First Month):**
- Review sales data quality
- Verify inventory updates
- Check prediction accuracy
- Gather feedback

**Monthly Review:**
- Analyze waste reduction metrics
- Optimize discount strategies
- Review ML prediction performance
- Plan improvements

---

## ML Model & Predictions

### How Predictions Work

**Input Features:**
- Time: day of week, month, week number
- Calendar: weekends, special days, Ramadan
- Historical: 7-day & 30-day rolling averages
- Patterns: lag features (yesterday, last week)
- Business: discount percentages, item categories
- Categorical: business ID, item type

**Output:**
- Recommended quantity for tomorrow
- Confidence level (high/medium/low)
- Model version and timestamp

### Confidence Levels

- **HIGH**: 60+ days of sales history
- **MEDIUM**: 30-59 days of history
- **LOW**: <30 days (use with caution)

### Automated Schedule

**Daily at 3:00 AM (Amman time):**
1. Cloud Function `fetchDailyPredictions` triggers
2. Fetches all businesses and menu items
3. Retrieves 60 days of sales history
4. Runs ML model for each item
5. Writes predictions to Firestore
6. Flutter app updates automatically

**Daily at 2:00 AM (Amman time):**
1. Cloud Function `aggregateDailySales` triggers
2. Summarizes previous day's sales
3. Creates daily sales logs
4. Feeds data to ML model

### Manual Operations

```bash
# Retrain model with latest data
cd ml_model
python3 train_model.py

# Generate predictions manually
python3 run_predictions_manual.py

# Export sales logs for analysis
python3 export_sales_logs.py

# Deploy updated model to Vertex AI
python3 deploy_to_vertex.py
```

### Model Maintenance

**Monthly Tasks:**
- Retrain model with latest data
- Evaluate prediction accuracy
- Tune hyperparameters if needed
- Update feature engineering

**Quarterly Tasks:**
- Review model performance metrics
- A/B test new model versions
- Update training dataset
- Optimize Cloud Function costs

---

## Project Structure

```
wasteless/
├── android/                    # Android app configuration
├── ios/                        # iOS app configuration
├── lib/                        # Flutter application code
│   ├── main.dart              # App entry point
│   ├── models/                # Data models
│   ├── providers/             # State management
│   ├── screens/               # UI screens
│   │   ├── business/          # Business user screens
│   │   ├── customer/          # Customer user screens
│   │   └── charity/           # Charity user screens
│   ├── services/              # Business logic services
│   └── widgets/               # Reusable UI components
├── functions/                  # Firebase Cloud Functions
│   ├── index.js               # Function exports
│   ├── fetchDailyPredictions.js    # ML prediction scheduler
│   ├── aggregateDailySales.js      # Sales aggregation
│   └── ml_predictions/        # Python ML scripts (deployed)
├── ml_model/                   # ML model development
│   ├── train_model.py         # Model training script
│   ├── predict.py             # Prediction generation
│   ├── generate_predictions.py # Full prediction pipeline
│   ├── generate_synthetic_dataset.py # Test data generator
│   ├── requirements.txt       # Python dependencies
│   ├── models/                # Trained models
│   ├── data/                  # Training datasets
│   └── venv/                  # Python virtual environment
├── firestore.rules            # Firestore security rules
├── firestore.indexes.json     # Firestore indexes
├── firebase.json              # Firebase configuration
├── pubspec.yaml               # Flutter dependencies
├── service-account-key.json   # Firebase service account (gitignored)
└── README.md                  # This file
```

---

## Documentation

### Quick Start Guides
- `QUICK_START_LOCATION.md` - Location features setup
- `QUICK_START_ML_TRAINING.md` - ML model training guide
- `CHARITY_CART_QUICKSTART.md` - Charity cart feature

### Implementation Details
- `ML_INTEGRATION_COMPLETE.md` - ML system architecture
- `ML_PREDICTIONS_READY.md` - Prediction system guide
- `ML_PREDICTIONS_SETUP.md` - Detailed ML setup
- `LOCATION_IMPLEMENTATION_SUMMARY.md` - Location features
- `LOCATION_SETUP.md` - Location setup guide
- `CHARITY_CART_IMPLEMENTATION.md` - Cart technical details
- `CHARITY_CART_ARCHITECTURE.md` - Cart system design
- `CHARITY_CART_UI_GUIDE.md` - Cart UI/UX guide
- `CHARITY_CART_TESTING.md` - Cart test cases

### Data & Models
- `SYNTHETIC_DATASET_README.md` - Synthetic data generation
- `DATASET_COMPLETE_SUMMARY.md` - Dataset information
- `ML_DATA_COLLECTION_SETUP.md` - Data collection guide
- `FIRESTORE_RULES_FIX.md` - Security rules reference

### Scripts & Tools
- `ml_predictions_quickstart.sh` - Interactive ML menu (Mac/Linux)
- `ml_predictions_quickstart.bat` - Interactive ML menu (Windows)

---

## ML predictions vs business catalog

Prediction generation **prunes** `ml_predictions/{businessId}/items`: any document whose `itemId` no longer appears in `sales_logs` for that business is **deleted** each run. Items with no usable history also have their prediction doc removed.

The business AI Predictions and Production Insights screens **only list predictions whose document id appears in `sales_logs` for the signed-in business**, so orphan `ml_prediction` rows never show in the app even if they still exist in the database.

Regenerate after fixing data:

```bash
cd ml_model && source venv/bin/activate && python generate_predictions.py
```

Optional validation/cleanup: `python validate_predictions.py` (see `ml_model/`).

---

## Troubleshooting

### Flutter Build Issues

**Problem**: Dependencies not resolving
```bash
flutter clean
flutter pub get
flutter pub upgrade
```

**Problem**: Maps not loading
- Verify API key is added to both Android and iOS
- Check billing is enabled in Google Cloud Console
- Ensure Maps SDK APIs are enabled

### Firebase Issues

**Problem**: Authentication not working
- Check `google-services.json` (Android) exists
- Check `GoogleService-Info.plist` (iOS) exists
- Verify Email/Password provider is enabled

**Problem**: Firestore permission denied
```bash
# Re-deploy security rules
firebase deploy --only firestore:rules
```

**Problem**: Cloud Functions not triggering
```bash
# Check function logs
firebase functions:log --only fetchDailyPredictions

# Re-deploy functions
firebase deploy --only functions
```

### ML Model Issues

**Problem**: Predictions not appearing
```bash
# Verify setup
cd ml_model
python3 verify_setup.py

# Generate predictions manually
python3 run_predictions_manual.py

# Check Firestore Console
# Navigate to: ml_predictions collection
```

**Problem**: Model not found
```bash
# Train the model
cd ml_model
python3 train_model.py
```

**Problem**: Import errors
```bash
# Reinstall dependencies
cd ml_model
pip install -r requirements.txt --force-reinstall
```

### Location Issues

**Problem**: Location permission not requested
- Check `AndroidManifest.xml` has location permissions
- Check `Info.plist` (iOS) has location usage descriptions
- Try uninstall/reinstall app

**Problem**: Distance not showing
- Ensure business has coordinates in Firestore
- Check customer granted location permission
- Verify location services enabled on device

### Common Error Messages

**"No such document" in Firestore**
- Document doesn't exist or user doesn't have permission
- Check Firestore rules
- Verify document ID is correct

**"API key not valid" for Maps**
- API key not added correctly
- Check for typos in manifest/delegate
- Verify APIs are enabled in Cloud Console

**"Insufficient permissions" for service account**
- Service account key is invalid or expired
- Regenerate service account key
- Check file path in `.env`

---

## Environment Variables

### Flutter App
No environment variables needed (Firebase configured via SDK files).

### ML Model (`ml_model/.env`)
```
FIREBASE_CREDENTIALS_PATH=../service-account-key.json
GOOGLE_CLOUD_PROJECT=your-project-id
GOOGLE_CLOUD_REGION=us-central1
VERTEX_AI_ENDPOINT_ID=  # Optional
```

### Cloud Functions
Automatically configured via Firebase project settings.

---

## Security Notes

### Never Commit These Files:
- `service-account-key.json`
- `ml_model/.env`
- `android/app/google-services.json` (contains sensitive data)
- `ios/Runner/GoogleService-Info.plist`
- Any `.env` or `.key` files

### Best Practices:
- Use Firestore security rules (already configured)
- Validate all user inputs on backend
- Use Firebase Authentication for all sensitive operations
- Never expose API keys in client code
- Regularly rotate service account keys
- Monitor Cloud Function logs for suspicious activity

---

## Cost Estimates

### Firebase (Free Tier - 2024)
- **Firestore**: 50K reads/day, 20K writes/day, 1GB storage
- **Authentication**: Unlimited
- **Storage**: 5GB storage, 1GB/day downloads
- **Functions**: 2M invocations/month, 400K GB-seconds

### Google Maps API
- **Maps SDK**: $7 per 1,000 loads (free $200/month credit)
- **Geocoding**: $5 per 1,000 requests

### Expected Monthly Costs (Small Scale)
- **Firebase**: $0 (free tier sufficient)
- **Google Maps**: $0-$10 (within free credit)
- **Total**: ~$0-$10/month for <1000 users

### Scaling Considerations
- Monitor Firebase usage in console
- Optimize Firestore queries (use indexes)
- Cache prediction results
- Consider Firestore Spark plan → Blaze plan when scaling

---

## Support & Contributing

### Getting Help
1. Check this README
2. Review relevant documentation files
3. Search existing issues
4. Check Firebase/Flutter documentation

### Reporting Issues
Include:
- Device/OS version
- Flutter version (`flutter --version`)
- Error messages and logs
- Steps to reproduce

### Development Guidelines
- Follow Flutter style guide
- Write meaningful commit messages
- Test on both Android and iOS
- Update documentation for new features
- Run `flutter analyze` before committing

---

## License

[Add your license information here]

---

## Acknowledgments

- Flutter team for the amazing framework
- Firebase for backend infrastructure
- Google Maps for location services
- XGBoost for ML predictions

---

**Built with ❤️ to reduce food waste and help communities**

*For detailed feature documentation, see the specific guide files listed in the Documentation section.*
