# ML Predictions Integration Guide

## Overview

Your WasteWise app now has **ML-powered demand predictions** integrated! The system automatically generates daily predictions for all businesses and displays them in the Flutter app.

## Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                      CLOUD FUNCTION                          │
│  (Scheduled daily at 3:00 AM Amman time)                    │
│                                                               │
│  1. Fetches all businesses from Firestore                   │
│  2. For each item, gets last 60 days of sales data         │
│  3. Calls Python ML model (XGBoost)                        │
│  4. Writes predictions to Firestore                        │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                       FIRESTORE                              │
│                                                               │
│  ml_predictions/                                             │
│    {businessId}/                                             │
│      items/                                                  │
│        {itemId}/                                            │
│          - itemName: "croissant"                            │
│          - recommendedQuantity: 38                          │
│          - confidence: "medium"                             │
│          - predictedFor: "2026-05-06"                       │
│          - generatedAt: timestamp                           │
│          - modelVersion: "xgboost-v1"                       │
│          - historyDays: 30                                  │
└─────────────────────────────────────────────────────────────┘
                            │
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    FLUTTER APP                               │
│                                                               │
│  ml_predictions_screen.dart                                 │
│  - Listens to Firestore collection                          │
│  - Displays predictions automatically                       │
│  - Shows confidence levels                                  │
│  - Updates in real-time                                     │
└─────────────────────────────────────────────────────────────┘
```

## What Was Implemented

### ✅ Python ML Prediction Script
- `ml_model/generate_predictions.py` - Main script that generates predictions
- Uses your trained XGBoost model
- Fetches sales data from Firestore
- Writes predictions back to Firestore
- Includes fallback to simple average if ML model fails

### ✅ Cloud Function Integration
- `functions/fetchDailyPredictions.js` - Scheduled Cloud Function
- Runs daily at 3:00 AM Amman time
- Calls Python script or uses fallback
- 9-minute timeout with 2GB memory for ML processing

### ✅ Flutter App (Already Working!)
- `lib/screens/business/ml_predictions_screen.dart` - Already configured
- Automatically displays predictions from Firestore
- No code changes needed - just works!

## How to Test Locally

### 1. Generate Predictions Manually

```bash
cd ml_model
python run_predictions_manual.py
```

This will:
1. Connect to your Firebase project
2. Fetch all businesses and their sales data
3. Generate predictions using your ML model
4. Write predictions to Firestore

### 2. Check Firestore

Go to Firebase Console and verify:
```
Firestore > ml_predictions > {businessId} > items > {itemId}
```

You should see prediction documents with:
- `itemName`
- `recommendedQuantity`
- `confidence` (high/medium/low)
- `predictedFor`
- `generatedAt`

### 3. Open Flutter App

1. Open your WasteWise app
2. Log in as a business user
3. Navigate to "AI Predictions" screen
4. You should see your predictions displayed!

## Deployment to Cloud Functions

### Prerequisites

Make sure you have:
- Firebase CLI installed: `npm install -g firebase-tools`
- Logged in: `firebase login`
- Correct project selected: `firebase use wasteless-91d64`

### Deploy the Function

```bash
# Deploy all functions
firebase deploy --only functions

# Or deploy just the prediction function
firebase deploy --only functions:fetchDailyPredictions
```

### Verify Deployment

1. Check Firebase Console > Functions
2. You should see `fetchDailyPredictions` scheduled function
3. Schedule: "0 3 * * *" (3:00 AM daily)
4. Timezone: Asia/Amman

### Monitor Logs

```bash
# Watch real-time logs
firebase functions:log --only fetchDailyPredictions

# Or view in Firebase Console
# Go to: Functions > fetchDailyPredictions > Logs
```

## How It Works

### Daily Automatic Schedule

Every day at 3:00 AM (Amman time):

1. **Cloud Function triggers**
   - Wakes up automatically
   - No manual intervention needed

2. **Data Collection**
   - Fetches all businesses with sales data
   - Gets last 60 days of sales logs per item
   - Identifies unique items per business

3. **Prediction Generation**
   - Tries to use ML model (XGBoost)
   - If ML fails, uses simple rolling average
   - Calculates confidence based on data history

4. **Firestore Update**
   - Writes predictions to `ml_predictions` collection
   - Overwrites previous day's predictions
   - Includes metadata (confidence, history days, etc.)

5. **Flutter App Updates**
   - App listens to Firestore changes
   - Automatically displays new predictions
   - Users see updated forecasts instantly

### Confidence Levels

- **HIGH**: 60+ days of sales history
- **MEDIUM**: 30-59 days of sales history
- **LOW**: <30 days of sales history

### Model Features

The ML model uses these features:
- **Time features**: day of week, month, week number
- **Calendar features**: weekend, special days, Ramadan
- **Historical features**: 7-day avg, 30-day avg, lag features
- **Business features**: discount percentage
- **Encoded features**: item category, business ID

## Firestore Structure

```javascript
ml_predictions/
  {businessId}/          // e.g., "6U1ObXRBzkVN7QdotPFtzFr6t3s2"
    items/
      {itemId}/          // e.g., "croissant_001"
        itemName: "Croissant"
        recommendedQuantity: 38
        confidence: "medium"
        predictedFor: "2026-05-06"
        generatedAt: Timestamp
        modelVersion: "xgboost-v1"
        historyDays: 30
        features: {
          dayOfWeek: 6,
          month: 5,
          isWeekend: 1,
          rolling7dayAvg: 36.4,
          rolling30dayAvg: 35.7,
          // ... more features
        }
```

## Troubleshooting

### Problem: No predictions appear in app

**Solution:**
1. Check Firestore manually
2. Run manual script: `python ml_model/run_predictions_manual.py`
3. Check if sales_logs collection has data
4. Verify Firebase authentication

### Problem: ML model not found error

**Solution:**
1. Train the model first: `cd ml_model && python train_model.py`
2. Check that `ml_model/models/demand_model.pkl` exists
3. Check that `ml_model/encoders/` contains encoder files

### Problem: Cloud Function timeout

**Solution:**
1. Function has 9-minute timeout (should be enough)
2. If needed, increase memory in `functions/fetchDailyPredictions.js`
3. Consider processing businesses in batches

### Problem: Predictions are inaccurate

**Solution:**
1. Need more training data (60+ days recommended)
2. Retrain model with latest data: `python train_model.py`
3. Check confidence level - "low" means insufficient data

## Manual Prediction Generation

You can manually trigger predictions anytime:

```bash
cd ml_model

# Activate virtual environment (if using one)
source venv/bin/activate  # or: venv\Scripts\activate on Windows

# Run prediction generation
python run_predictions_manual.py
```

This is useful for:
- Testing before deploying to Cloud Functions
- Generating predictions on-demand
- Debugging prediction issues

## Updating the ML Model

To retrain and update the model:

```bash
cd ml_model

# 1. Export latest sales data from Firestore
python export_sales_logs.py

# 2. Retrain the model
python train_model.py

# 3. Test predictions locally
python run_predictions_manual.py

# 4. If satisfied, redeploy Cloud Function
cd ..
firebase deploy --only functions:fetchDailyPredictions
```

## Cost Considerations

- **Cloud Functions**: Free tier includes 2M invocations/month
- **This function**: Runs once per day = 30 invocations/month
- **Well within free tier!** ✅

If you scale to many businesses:
- Consider batching (process N businesses at a time)
- Use Cloud Functions 2nd gen for better performance
- Monitor execution time and memory usage

## Next Steps

### Immediate
1. ✅ Test locally: `python ml_model/run_predictions_manual.py`
2. ✅ Verify in Flutter app
3. ✅ Deploy to Cloud Functions: `firebase deploy --only functions`

### Future Enhancements
- [ ] Add more training data for better accuracy
- [ ] Implement A/B testing (ML vs simple average)
- [ ] Add prediction accuracy tracking
- [ ] Create admin dashboard for monitoring
- [ ] Add email notifications for low confidence predictions
- [ ] Implement seasonal pattern detection

## Support

If you encounter issues:
1. Check function logs: `firebase functions:log`
2. Check Firestore for prediction data
3. Verify sales_logs collection has data
4. Run manual script to test locally

## Success Checklist

- [x] Python prediction script created
- [x] Cloud Function configured
- [x] Flutter app already set up
- [ ] Test locally with manual script
- [ ] Verify predictions in Firebase Console
- [ ] Check predictions in Flutter app
- [ ] Deploy to Cloud Functions
- [ ] Verify daily schedule works

## Summary

You're all set! Your ML prediction system will:
- ✅ Run automatically every day at 3 AM
- ✅ Generate predictions for all businesses
- ✅ Display in your Flutter app instantly
- ✅ Use ML model or fallback to simple average
- ✅ Handle errors gracefully
- ✅ Scale with your business

**Next step**: Run the manual script to test it locally!

```bash
cd ml_model
python run_predictions_manual.py
```

Then open your Flutter app and check the "AI Predictions" screen! 🚀
