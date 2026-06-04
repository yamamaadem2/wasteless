# WasteWise - System Architecture

This document provides a visual overview of the WasteWise platform architecture.

---

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│                         WasteWise Platform                          │
└─────────────────────────────────────────────────────────────────────┘
                                  │
            ┌─────────────────────┼─────────────────────┐
            │                     │                     │
            ▼                     ▼                     ▼
    ┌──────────────┐      ┌──────────────┐     ┌──────────────┐
    │   Business   │      │   Customer   │     │   Charity    │
    │   Flutter    │      │   Flutter    │     │   Flutter    │
    │     App      │      │     App      │     │     App      │
    └──────────────┘      └──────────────┘     └──────────────┘
            │                     │                     │
            └─────────────────────┼─────────────────────┘
                                  │
                                  ▼
                    ┌──────────────────────────┐
                    │   Firebase Backend       │
                    ├──────────────────────────┤
                    │ • Authentication         │
                    │ • Firestore Database     │
                    │ • Cloud Storage          │
                    │ • Cloud Functions        │
                    └──────────────────────────┘
                                  │
                    ┌─────────────┴─────────────┐
                    ▼                           ▼
            ┌──────────────┐          ┌──────────────┐
            │  Google Maps │          │  ML Pipeline │
            │     API      │          │  (Python)    │
            └──────────────┘          └──────────────┘
```

---

## Component Architecture

### 1. Flutter Mobile Apps

```
┌─────────────────────────────────────────────────────────────┐
│                    Flutter Application                      │
├─────────────────────────────────────────────────────────────┤
│  UI Layer (Screens)                                         │
│  ├─ Business Screens                                        │
│  │  ├─ Dashboard                                            │
│  │  ├─ Inventory Management                                │
│  │  ├─ AI Predictions                                       │
│  │  └─ Analytics                                            │
│  ├─ Customer Screens                                        │
│  │  ├─ Home (Browse Businesses)                            │
│  │  ├─ Business Details                                     │
│  │  └─ Purchase History                                     │
│  └─ Charity Screens                                         │
│     ├─ Donation Browser                                     │
│     ├─ Shopping Cart                                        │
│     └─ Request History                                      │
├─────────────────────────────────────────────────────────────┤
│  State Management (Provider)                                │
│  ├─ Auth Provider                                           │
│  ├─ Business Provider                                       │
│  ├─ Customer Location Provider                              │
│  └─ Donation Cart Provider                                  │
├─────────────────────────────────────────────────────────────┤
│  Services Layer                                             │
│  ├─ Firebase Auth Service                                   │
│  ├─ Firestore Service                                       │
│  ├─ Storage Service                                         │
│  └─ Location Service                                        │
├─────────────────────────────────────────────────────────────┤
│  Models                                                      │
│  ├─ Business, Customer, Charity                            │
│  ├─ Menu Item, Donation                                     │
│  └─ Prediction, Cart Item                                   │
└─────────────────────────────────────────────────────────────┘
```

---

## Firebase Backend Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Firebase Services                        │
├─────────────────────────────────────────────────────────────┤
│  Authentication                                             │
│  ├─ Email/Password Auth                                     │
│  └─ User Management                                         │
├─────────────────────────────────────────────────────────────┤
│  Firestore Database Collections                            │
│  ├─ businesses/                                             │
│  │  ├─ {businessId}                                         │
│  │  │  ├─ menu_items/ (subcollection)                      │
│  │  │  └─ business data                                     │
│  ├─ customers/                                              │
│  ├─ charities/                                              │
│  ├─ donations/                                              │
│  ├─ donation_requests/                                      │
│  ├─ sales_logs/                                             │
│  │  └─ {businessId}/items/{itemId}/sales/{date}           │
│  ├─ ml_predictions/                                         │
│  │  └─ {businessId}/items/{itemId}                         │
│  └─ special_days/                                           │
├─────────────────────────────────────────────────────────────┤
│  Cloud Storage                                              │
│  ├─ business_logos/                                         │
│  ├─ menu_item_images/                                       │
│  └─ donation_images/                                        │
├─────────────────────────────────────────────────────────────┤
│  Cloud Functions (Node.js)                                  │
│  ├─ fetchDailyPredictions (Scheduled: 3 AM daily)          │
│  ├─ aggregateDailySales (Scheduled: 2 AM daily)            │
│  └─ seedSpecialDays (Manual trigger)                       │
└─────────────────────────────────────────────────────────────┘
```

---

## ML Pipeline Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                       ML Prediction Pipeline                    │
└─────────────────────────────────────────────────────────────────┘
                                │
                ┌───────────────┴───────────────┐
                ▼                               ▼
    ┌────────────────────┐          ┌────────────────────┐
    │  Training Pipeline │          │ Prediction Pipeline│
    └────────────────────┘          └────────────────────┘
                │                               │
                ▼                               ▼
        
TRAINING (Manual):                PREDICTION (Daily at 3 AM):

1. Export Sales Logs              1. Fetch Businesses & Items
   ↓                                  ↓
2. Feature Engineering            2. Get 60 Days Sales History
   • Time features                   ↓
   • Calendar features            3. Feature Engineering
   • Rolling averages                ↓
   • Lag features                 4. Load Trained Model
   ↓                                  ↓
3. Train XGBoost Model            5. Generate Predictions
   • Hyperparameter tuning           ↓
   • Cross-validation             6. Calculate Confidence
   ↓                                  ↓
4. Save Model                     7. Write to Firestore
   • models/xgboost_model.json       (ml_predictions collection)
   • encoders/                        ↓
   ↓                              8. Flutter App Auto-Updates
5. Deploy to Cloud Functions
```

### ML Features Used

```
Input Features (23 total):
├─ Temporal Features
│  ├─ day_of_week (0-6)
│  ├─ month (1-12)
│  └─ week_of_year (1-52)
├─ Calendar Features
│  ├─ is_weekend (0/1)
│  ├─ is_ramadan (0/1)
│  └─ is_special_day (0/1)
├─ Historical Features
│  ├─ rolling_avg_7d
│  ├─ rolling_avg_30d
│  ├─ lag_1d (yesterday)
│  ├─ lag_7d (last week)
│  └─ lag_30d (last month)
├─ Business Features
│  ├─ discount_percentage
│  ├─ business_type
│  └─ item_category
└─ Encoded Features
   ├─ business_id_encoded
   └─ item_type_encoded

Output:
└─ predicted_quantity (integer)
   ├─ confidence_level (high/medium/low)
   └─ days_of_history (used for confidence)
```

---

## Location Services Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   Location Services Flow                    │
└─────────────────────────────────────────────────────────────┘

Business Registration:
┌──────────────┐
│   Business   │
│   App UI     │
└──────┬───────┘
       │ Tap "Select Location"
       ▼
┌──────────────┐
│ Google Maps  │◄──── User drags/taps map
│   Widget     │
└──────┬───────┘
       │ Tap "Confirm"
       ▼
┌──────────────┐
│  Geocoding   │◄──── Converts coordinates to address
│     API      │
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  Firestore   │◄──── Save lat/long in business document
│   Database   │
└──────────────┘


Customer Home Screen:
┌──────────────┐
│   Customer   │
│     Home     │
└──────┬───────┘
       │ On load
       ▼
┌──────────────┐
│  Geolocator  │◄──── Get device location
│    Service   │
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  Calculate   │◄──── Haversine formula for distance
│  Distances   │
└──────┬───────┘
       │
       ▼
┌──────────────┐
│   Sort by    │◄──── Nearest businesses first
│   Distance   │
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  Display UI  │◄──── Show "2.5 km" badges
│   (List)     │
└──────────────┘
```

---

## Charity Donation Cart Flow

```
┌─────────────────────────────────────────────────────────────┐
│                  Charity Cart Architecture                  │
└─────────────────────────────────────────────────────────────┘

1. Browse Donations
   ├─ charity_home.dart
   └─ Displays available donations from all businesses

2. Add to Cart
   ├─ User taps "Add to Cart"
   ├─ DonationCartProvider.addItem()
   └─ Local state updated (not saved to Firestore yet)

3. View Cart
   ├─ donation_cart_screen.dart
   ├─ Items grouped by business
   └─ Quantity controls (+/- buttons)

4. Submit Requests
   ├─ User taps "Submit All Requests"
   ├─ DonationCartProvider.submitAllRequests()
   │
   ├─ For each cart item:
   │  ├─ Create donation_request document
   │  ├─ Update donation status to "Pending"
   │  └─ Add charity info to donation
   │
   └─ Use Firestore batch for atomicity

5. Clear Cart
   └─ Cart cleared after successful submission

State Management:
┌──────────────────────┐
│ DonationCartProvider │
├──────────────────────┤
│ + _cartItems: List   │
│ + addItem()          │
│ + removeItem()       │
│ + updateQuantity()   │
│ + submitAll()        │
│ + clear()            │
└──────────────────────┘
```

---

## Data Flow Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                     Data Flow Diagram                       │
└─────────────────────────────────────────────────────────────┘

DAILY CYCLE:
┌─────────────┐
│  2:00 AM    │
└─────┬───────┘
      │
      ▼
┌──────────────────────────┐
│ aggregateDailySales()    │
│ • Reads yesterday's sales│
│ • Creates daily summary  │
│ • Writes to sales_logs   │
└──────┬───────────────────┘
       │
       ▼
┌─────────────┐
│  3:00 AM    │
└─────┬───────┘
      │
      ▼
┌──────────────────────────┐
│ fetchDailyPredictions()  │
│ • Reads businesses       │
│ • Fetches sales history  │
│ • Calls ML model         │
│ • Writes predictions     │
└──────┬───────────────────┘
       │
       ▼
┌──────────────────────────┐
│ ml_predictions/          │
│ • Updated in Firestore   │
│ • Real-time listeners    │
│ • Flutter UI updates     │
└──────────────────────────┘


REAL-TIME UPDATES:
┌────────────┐
│ Business   │
│ Updates    │◄── Business edits menu item
│ Menu Item  │
└─────┬──────┘
      │
      ▼
┌────────────┐
│ Firestore  │◄── Write to businesses/{id}/menu_items
└─────┬──────┘
      │
      ▼
┌────────────┐
│ Customer   │
│ App Auto-  │◄── Real-time listener updates UI
│ Refreshes  │
└────────────┘
```

---

## Security Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Security Layers                          │
└─────────────────────────────────────────────────────────────┘

Layer 1: Firebase Authentication
├─ Email/Password authentication
├─ Secure token management
└─ Session handling

Layer 2: Firestore Security Rules
├─ Read/Write permissions by user type
├─ Business can only edit own data
├─ Customers can only read available items
├─ Charities can request available donations
└─ No unauthorized access

Layer 3: Cloud Functions Security
├─ Service account authentication
├─ Internal functions (not exposed via HTTP)
├─ Scheduled functions (not callable by users)
└─ Input validation

Layer 4: API Key Management
├─ Google Maps API keys restricted by app
├─ Firebase API keys with domain restrictions
├─ Service account keys stored securely
└─ Never committed to Git (.gitignore)

Layer 5: Data Validation
├─ Input sanitization
├─ Type checking
├─ Range validation
└─ Business logic constraints
```

---

## Scaling Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   Scaling Strategy                          │
└─────────────────────────────────────────────────────────────┘

Current (< 1000 users):
├─ Firebase Free Tier
├─ Google Maps free credits
└─ Basic Cloud Functions

Medium Scale (1K - 10K users):
├─ Firebase Blaze Plan (pay-as-you-go)
├─ Firestore composite indexes
├─ Cloud Functions with more memory
├─ Caching layer (Firestore cache)
└─ CDN for static assets

Large Scale (10K+ users):
├─ Firestore sharding strategies
├─ ML model on Vertex AI (dedicated endpoint)
├─ Multiple Cloud Functions instances
├─ Redis cache layer
├─ Load balancing
└─ Regional deployment

Performance Optimizations:
├─ Pagination for large lists
├─ Image optimization and compression
├─ Lazy loading
├─ Batch operations for bulk updates
├─ Background processing for heavy tasks
└─ Query optimization with indexes
```

---

## Technology Stack Summary

```
┌─────────────────────────────────────────────────────────────┐
│                    Technology Stack                         │
├─────────────────────────────────────────────────────────────┤
│ Frontend                                                    │
│ ├─ Flutter 3.11+ (Dart)                                     │
│ ├─ Provider (State Management)                              │
│ ├─ Google Maps Flutter                                      │
│ └─ Firebase SDK                                             │
├─────────────────────────────────────────────────────────────┤
│ Backend                                                     │
│ ├─ Firebase Firestore (NoSQL Database)                     │
│ ├─ Firebase Auth (Authentication)                          │
│ ├─ Firebase Storage (File Storage)                         │
│ └─ Cloud Functions (Node.js 20)                            │
├─────────────────────────────────────────────────────────────┤
│ ML/AI                                                       │
│ ├─ Python 3.12                                              │
│ ├─ XGBoost (Gradient Boosting)                             │
│ ├─ Pandas, NumPy, Scikit-learn                             │
│ └─ Google Vertex AI (optional)                             │
├─────────────────────────────────────────────────────────────┤
│ APIs & Services                                             │
│ ├─ Google Maps API                                          │
│ ├─ Geocoding API                                            │
│ └─ Firebase Admin SDK                                       │
├─────────────────────────────────────────────────────────────┤
│ Development Tools                                           │
│ ├─ Git (Version Control)                                    │
│ ├─ Firebase CLI                                             │
│ ├─ Android Studio / Xcode                                   │
│ └─ VS Code / Cursor                                         │
└─────────────────────────────────────────────────────────────┘
```

---

## System Requirements

### Development Machine
- **OS**: macOS, Linux, or Windows 10+
- **RAM**: 8GB minimum, 16GB recommended
- **Storage**: 10GB free space
- **Internet**: Stable connection for Firebase/API calls

### Mobile Devices (End Users)
- **Android**: Version 6.0 (API 23) or higher
- **iOS**: Version 12.0 or higher
- **Storage**: 100MB free space
- **Features**: GPS, Camera (optional), Internet

### Server Requirements
- **Firebase**: Managed (no server needed)
- **Cloud Functions**: Auto-scaling (no server needed)
- **ML Training**: Local machine or cloud VM
  - 4+ CPU cores
  - 8GB+ RAM
  - Python 3.12+

---

## Deployment Environments

```
┌──────────────────────────────────────────────────────────────┐
│                     Environments                             │
├──────────────────────────────────────────────────────────────┤
│ Development                                                  │
│ ├─ Local Flutter development                                │
│ ├─ Firebase Emulators (optional)                            │
│ ├─ Test Firebase project                                    │
│ └─ Local ML model training                                  │
├──────────────────────────────────────────────────────────────┤
│ Staging (Optional)                                           │
│ ├─ Separate Firebase project                                │
│ ├─ Beta testing users                                        │
│ ├─ Pre-production ML models                                 │
│ └─ Integration testing                                       │
├──────────────────────────────────────────────────────────────┤
│ Production                                                   │
│ ├─ Production Firebase project                              │
│ ├─ Live Cloud Functions                                     │
│ ├─ Trained ML models                                        │
│ └─ Real users and data                                      │
└──────────────────────────────────────────────────────────────┘
```

---

## Backup & Recovery Strategy

```
┌──────────────────────────────────────────────────────────────┐
│                  Backup Strategy                             │
├──────────────────────────────────────────────────────────────┤
│ Firestore Data                                               │
│ ├─ Automatic backups (Firebase)                             │
│ ├─ Export/Import scripts                                    │
│ └─ Point-in-time recovery                                   │
├──────────────────────────────────────────────────────────────┤
│ ML Models                                                    │
│ ├─ Version control in Git                                   │
│ ├─ Model files backed up locally                            │
│ └─ Training data exports                                    │
├──────────────────────────────────────────────────────────────┤
│ Configuration                                                │
│ ├─ firestore.rules in Git                                   │
│ ├─ Cloud Functions code in Git                              │
│ └─ .env.template files documented                           │
├──────────────────────────────────────────────────────────────┤
│ Images & Assets                                              │
│ ├─ Firebase Storage (persistent)                            │
│ ├─ Automatic CDN distribution                               │
│ └─ Manual backup of critical assets                         │
└──────────────────────────────────────────────────────────────┘
```

---

**Last Updated:** May 2026

For implementation details, see [README.md](README.md)
