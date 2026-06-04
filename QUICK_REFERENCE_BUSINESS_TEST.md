# 🎯 Quick Reference: Testing Crumb & Donut Factory

## ⚡ Super Quick Start (Copy & Paste)

```bash
# Option 1: Run everything automatically
./test_business_predictions.sh

# Option 2: Run step-by-step manually
cd ml_model
source venv/bin/activate
python3 generate_synthetic_dataset.py
python3 upload_to_firestore.py
python3 train_model.py
python3 run_predictions_manual.py
```

---

## 🏪 Business Details

| Business | Firestore `businessId` (Auth UID) | Products | Items |
|---|---|---|---|
| **Crumb** | `6U1ObXRBzkVN7QdotPFtzFr6t3s2` | Cookies | 8 flavors |
| **Donut Factory** | `0b0tEOKHiLflyEXk1eLFgpPwj2q1` | Cookies | 3 flavors |

Item keys in `sales_logs` / synthetic CSV: `{businessId}_{slug}`, e.g. `6U1ObXRBzkVN7QdotPFtzFr6t3s2_chocolate_chip_cookie`. Older seeded rows may still show legacy IDs such as `crumb_bakery_001` or `donut_factory_001`.

---

## 📊 What Gets Created

```
Data Generated:
├── 8 cookie items × 90 days = 720 records (Crumb)
├── 9 donut items × 90 days = 810 records (Donut Factory)
└── Total: 1,530 records

Firestore Structure:
ml_predictions/
├── 6U1ObXRBzkVN7QdotPFtzFr6t3s2/items/ → 8 cookie predictions (Crumb)
└── 0b0tEOKHiLflyEXk1eLFgpPwj2q1/items/ → 3 cookie predictions (Donut Factory)
```

---

## ✅ Verify It Works

### In Firebase Console:
1. Open Firestore Database
2. Navigate to `ml_predictions` collection
3. See both business IDs with their items

### In Flutter App:
1. Sign in as the **Crumb** business account (Auth UID `6U1ObXRBzkVN7QdotPFtzFr6t3s2`)
2. Go to: AI Predictions tab
3. See: 8 cookie predictions only

4. Sign in as the **Donut Factory** business account (Auth UID `0b0tEOKHiLflyEXk1eLFgpPwj2q1`)
5. Go to: AI Predictions tab
6. See: 9 donut predictions only

**✨ If each business sees only their items → SUCCESS!**

---

## 📚 Documentation

- **Full Guide**: [ml_model/BUSINESS_SPECIFIC_TESTING.md](ml_model/BUSINESS_SPECIFIC_TESTING.md)
- **Summary**: [CUSTOM_BUSINESS_DATASET_SUMMARY.md](CUSTOM_BUSINESS_DATASET_SUMMARY.md)
- **Main Docs**: [README.md](README.md)

---

## 🔧 Common Commands

```bash
# Generate new data
python3 ml_model/generate_synthetic_dataset.py

# Upload to Firestore
python3 ml_model/upload_to_firestore.py

# Train model
python3 ml_model/train_model.py

# Generate predictions
python3 ml_model/run_predictions_manual.py

# Run Flutter app
flutter run
```

---

## 🎯 Success Checklist

- [ ] Run `./test_business_predictions.sh`
- [ ] See "✅ ALL STEPS COMPLETE!"
- [ ] Check Firestore: Both businesses have predictions
- [ ] Test in app: Each business sees only their items
- [ ] Deploy functions: `firebase deploy --only functions`

---

**Time to complete: ~10 minutes total** ⏱️

**Questions? See [BUSINESS_SPECIFIC_TESTING.md](ml_model/BUSINESS_SPECIFIC_TESTING.md)** 📖
