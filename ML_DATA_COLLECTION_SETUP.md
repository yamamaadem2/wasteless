# ML Data Collection Infrastructure - Deployment Guide

## Overview
This guide covers the deployment of ML data collection infrastructure for the Wasteless food waste reduction app. The infrastructure collects daily sales data, special events, and donation metrics to enable future ML-based demand forecasting.

## What Was Changed

### Task 1: Added `dateString` Field to Existing Writes
Added `dateString` field (format: "YYYY-MM-DD") to all document writes in the following collections:
- `surplus_items` - Added in `addSurplusItem()`, `donateSurplusItem()`, and `processAutoDonations()`
- `orders` - Added in `placeOrder()`
- `donations` - Added in manual and automatic donation creation
- `donation_requests` - Added in `submitAllRequests()`

**Modified Files:**
- `lib/providers/surplus_item_provider.dart`
- `lib/providers/order_provider.dart`
- `lib/providers/donation_cart_provider.dart`

### Task 2: Created `special_days` Collection
Created a seeding script to populate Jordanian holidays for 2026-2027 including:
- Ramadan & Eid al-Fitr
- Eid al-Adha
- Prophet's Birthday
- Jordan Independence Day (May 25)
- Arab Revolt Day (June 10)
- King's Birthday (January 30)
- Christmas & New Year's

**New Files:**
- `functions/seedSpecialDays.js`

### Task 3: Created Nightly Cloud Function `aggregateDailySales`
Cloud Function that runs daily at 23:55 Asia/Amman timezone to aggregate sales data into `sales_logs` collection.

**Features:**
- Calculates `naturalDemand` (soldQuantity = in-store sales)
- Tracks `clearedViaApp` (app orders, informational only)
- Tracks `clearedViaDonation` (completed donations, informational only)
- Computes `trulyWasted = max(0, overProduced - clearedViaApp - clearedViaDonation)`
- Links special days for contextual ML features
- Handles errors gracefully per document

**New Files:**
- `functions/aggregateDailySales.js`
- `functions/index.js`
- `functions/package.json`
- `functions/.gitignore`

### Task 4: Added Firestore Indexes
Created composite indexes for efficient queries:
- `sales_logs`: `businessId` + `date`
- `sales_logs`: `businessId` + `itemId` + `date`
- `surplus_items`: `dateString`
- `orders`: `dateString` + `status`
- `donation_requests`: `surplusItemId` + `status` + `dateString`

**New Files:**
- `firestore.indexes.json`

### Task 5: Added Security Rules
Added security rules for new collections:
- `sales_logs`: Readable by business owner, writable only by Cloud Functions
- `special_days`: Readable by any authenticated user, writable only by admin (Cloud Functions)

**Modified Files:**
- `firestore.rules`

## Deployment Instructions

### Step 1: Install Node Dependencies for Cloud Functions

```bash
cd functions
npm install
cd ..
```

### Step 2: Deploy Firestore Security Rules

```bash
firebase deploy --only firestore:rules
```

### Step 3: Deploy Firestore Indexes

```bash
firebase deploy --only firestore:indexes
```

This may take several minutes as Firebase creates the indexes.

### Step 4: Deploy Cloud Functions

```bash
firebase deploy --only functions
```

This will deploy the `aggregateDailySales` function that runs nightly at 23:55 Asia/Amman timezone.

### Step 5: Seed Special Days Collection

Run the seeding script to populate holidays:

```bash
cd functions
node seedSpecialDays.js
cd ..
```

**Note:** Make sure your Firebase Admin credentials are set up. If running locally, you may need to set the `GOOGLE_APPLICATION_CREDENTIALS` environment variable:

```bash
export GOOGLE_APPLICATION_CREDENTIALS="/path/to/serviceAccountKey.json"
```

### Step 6: Test the Flutter App

The Flutter app already has the `dateString` field integrated. Test by:

1. Creating a new surplus item
2. Placing an order
3. Creating a donation

Verify that `dateString` appears in Firestore documents.

### Step 7: Verify Cloud Function

Wait until 23:55 Asia/Amman time, or manually trigger the function for testing:

```bash
firebase functions:shell
# Then in the shell:
aggregateDailySales()
```

Check the `sales_logs` collection in Firestore to verify data aggregation.

## Data Schema

### `sales_logs` Collection
Each document has ID format: `{businessId}_{itemId}_{dateString}`

Fields:
- `businessId`, `businessName`, `businessType`, `businessArea`
- `itemId`, `itemName`
- `date` (YYYY-MM-DD), `dayOfWeek` (0-6), `weekNumber`, `month`, `year`
- `producedQuantity`, `naturalDemand` (soldQuantity)
- `overProduced`, `clearedViaApp`, `clearedViaDonation`, `trulyWasted`
- `soldOut` (boolean), `discountPercentage`, `listingType`
- `isSpecialDay`, `specialDayId`, `specialDayName`
- `createdAt`, `updatedAt`

### `special_days` Collection
Fields:
- `name`, `startDate`, `endDate`, `type`, `expectedImpact`
- `businessId` (null = applies to all), `country`, `isRecurring`
- `createdAt`

## Future ML Use Cases

The collected data enables:
1. **Demand Forecasting** - Predict `naturalDemand` based on day of week, special events, historical patterns
2. **Waste Reduction** - Optimize production to minimize `trulyWasted`
3. **Dynamic Pricing** - Adjust `discountPercentage` based on predicted demand
4. **Special Event Planning** - Account for holidays and events in forecasts

## Monitoring

### View Cloud Function Logs
```bash
firebase functions:log
```

### View Aggregation Stats
Check the logs around 23:55 daily for:
- Number of documents processed
- Any errors encountered

### Query Sales Logs
```javascript
// Get sales logs for a specific business
db.collection('sales_logs')
  .where('businessId', '==', 'YOUR_BUSINESS_ID')
  .orderBy('date', 'desc')
  .limit(30)
  .get()
```

## Troubleshooting

### Cloud Function Not Running
- Check timezone is set to `Asia/Amman`
- Verify the schedule expression: `55 23 * * *`
- Check Cloud Scheduler in GCP Console

### Missing Indexes Error
- Run: `firebase deploy --only firestore:indexes`
- Wait for indexes to build (may take 10-30 minutes)

### Permission Errors
- Ensure `GOOGLE_APPLICATION_CREDENTIALS` is set for local scripts
- Verify Cloud Functions have Firestore write permissions

## Cost Estimate

- **Cloud Functions**: ~$0.40/month (1 invocation/day)
- **Firestore Reads**: ~$0.36/month (assuming 100 items/day)
- **Firestore Writes**: ~$0.18/month (100 documents/day)
- **Total**: ~$1/month

## Next Steps

1. Let the system collect data for 2-3 months
2. Export `sales_logs` to BigQuery or CSV for ML training
3. Build demand forecasting models using features like:
   - `dayOfWeek`, `month`, `weekNumber`
   - `isSpecialDay`, `specialDayName`
   - Historical `naturalDemand` averages
   - `businessType`, `businessArea`
4. Deploy prediction API and integrate with Flutter app

---

**Created:** 2026-05-05
**Last Updated:** 2026-05-05
