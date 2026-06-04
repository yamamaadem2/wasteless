#!/bin/bash
# Quick Test Script for Crumb and Donut Factory ML Predictions
# 
# This script runs all steps to generate, upload, train, and predict
# for the two test businesses: Crumb (cookies) and Donut Factory (donuts)

set -e  # Exit on any error

echo "============================================================"
echo "🍪 CRUMB & DONUT FACTORY - ML PREDICTIONS TEST"
echo "============================================================"
echo ""
echo "This script will:"
echo "  1. Generate 90 days of sales data for both businesses"
echo "  2. Upload data to Firestore"
echo "  3. Train the ML model"
echo "  4. Generate predictions"
echo ""
echo "Press Ctrl+C to cancel, or Enter to continue..."
read

# Navigate to ml_model directory
cd ml_model

# Check if virtual environment exists
if [ ! -d "venv" ]; then
    echo "❌ Virtual environment not found!"
    echo "Creating virtual environment..."
    python3 -m venv venv
fi

# Activate virtual environment
echo "🔧 Activating virtual environment..."
source venv/bin/activate

# Check if dependencies are installed
if ! python3 -c "import pandas" 2>/dev/null; then
    echo "📦 Installing dependencies..."
    pip install -r requirements.txt
fi

echo ""
echo "============================================================"
echo "STEP 1: Generate Synthetic Dataset"
echo "============================================================"
python3 generate_synthetic_dataset.py

echo ""
echo "============================================================"
echo "STEP 2: Upload to Firestore"
echo "============================================================"
python3 upload_to_firestore.py

echo ""
echo "============================================================"
echo "STEP 3: Train ML Model"
echo "============================================================"
python3 train_model.py

echo ""
echo "============================================================"
echo "STEP 4: Generate Predictions"
echo "============================================================"
python3 run_predictions_manual.py

echo ""
echo "============================================================"
echo "✅ ALL STEPS COMPLETE!"
echo "============================================================"
echo ""
echo "📊 What was created:"
echo "   • 1,530 records of sales data"
echo "   • Predictions for 8 Crumb cookie flavors"
echo "   • Predictions for 9 Donut Factory donut flavors"
echo ""
echo "🔍 Next steps:"
echo "   1. Check Firebase Console → Firestore → ml_predictions"
echo "   2. You should see:"
echo "      - 6U1ObXRBzkVN7QdotPFtzFr6t3s2/items/ (Crumb — cookie predictions)"
echo "      - 0b0tEOKHiLflyEXk1eLFgpPwj2q1/items/ (Donut Factory — cookie predictions)"
echo ""
echo "   3. Test in Flutter app:"
echo "      - Sign in as Crumb or Donut Factory (Auth UIDs in QUICK_REFERENCE_BUSINESS_TEST.md)"
echo "      - Go to 'AI Predictions' tab"
echo "      - See predictions for your items!"
echo ""
echo "📚 Documentation:"
echo "   - Full guide: ml_model/BUSINESS_SPECIFIC_TESTING.md"
echo "   - Summary: CUSTOM_BUSINESS_DATASET_SUMMARY.md"
echo ""
echo "🎉 Happy testing!"
