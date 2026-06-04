# Quick Start Guide - Location Features

## What Was Implemented

Your WasteWise app now has complete location-based features:

✅ **Business Registration** - Businesses select their exact location on a map
✅ **Customer Location** - Automatic location detection for customers  
✅ **Distance Filtering** - Businesses sorted by proximity (nearest first)
✅ **Distance Display** - Shows "2.5 km" or "350 m" on each business card

## Before You Can Test

### Required: Get Google Maps API Key

1. Go to https://console.cloud.google.com/
2. Create a new project (or select existing)
3. Enable these APIs:
   - Maps SDK for Android
   - Maps SDK for iOS  
   - Geocoding API
4. Create credentials → API Key
5. Copy the API key

### Add API Key to Your Project

**Android:**
Open `android/app/src/main/AndroidManifest.xml` and replace:
```xml
android:value="YOUR_GOOGLE_MAPS_API_KEY_HERE"
```
with your actual key:
```xml
android:value="AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX"
```

**iOS:**
Open `ios/Runner/AppDelegate.swift` and replace:
```swift
GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY_HERE")
```
with your actual key:
```swift
GMSServices.provideAPIKey("AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX")
```

## Test the Features

### Test 1: Business Registration
```
1. Run the app
2. Select "Business" registration
3. Fill Step 1 (business info)
4. On Step 2, you'll see "Business Location" section
5. Tap "Select Location on Map"
6. Map opens - tap anywhere or use "Use Current Location"
7. Tap "Confirm Location"
8. Complete registration
9. Check Firestore - business document should have latitude/longitude
```

### Test 2: Customer Home with Distance
```
1. Login as a customer (or register new customer)
2. Grant location permission when prompted
3. Wait for businesses to load
4. You should see:
   - Businesses sorted by distance (nearest first)
   - Distance shown on each card (e.g., "1.2 km")
   - Near-me icon next to distance
5. Pull down to refresh - updates both businesses and location
```

### Test 3: Customer Registration
```
1. Register as customer
2. On Step 2 (Address), select location on map
3. Complete registration
4. Customer document in Firestore will have coordinates
```

## Troubleshooting

### Map Doesn't Load
- ❌ API key not added correctly
- ❌ Maps SDK not enabled in Google Cloud Console
- ❌ Billing not enabled (Google Maps requires billing account)

### Location Permission Not Requested
- ❌ Check `Info.plist` (iOS) has location descriptions
- ❌ Check `AndroidManifest.xml` has location permissions
- ❌ Try uninstall/reinstall app

### Distance Not Showing
- ❌ Business doesn't have coordinates (only new registrations have them)
- ❌ Customer location permission denied
- ❌ Location services disabled on device

## File Structure

```
lib/
├── services/
│   └── location_service.dart          # Core location logic
├── providers/
│   └── customer_location_provider.dart # Location state management
├── widgets/
│   └── location_picker_screen.dart    # Map picker UI
└── screens/
    ├── business_reg_step2.dart        # Business location picker
    └── customer/
        ├── customer_reg_step2.dart    # Customer location picker
        └── customer_home.dart         # Distance display & sorting
```

## What Changed

### For Business Registration
- Step 2 now has a location picker
- Businesses MUST select location before continuing
- Coordinates stored in Firestore `address.latitude` and `address.longitude`

### For Customer Home
- Automatically requests location on load
- Sorts businesses by distance when location available
- Shows distance on each business card
- Pull-to-refresh updates location

### Database Changes
No migration needed! New fields are optional:
```javascript
// business.address
{
  area: "Downtown",
  streetName: "Main St",
  buildingNumber: "123",
  latitude: 31.9539,    // NEW - optional
  longitude: 35.9106    // NEW - optional
}
```

## Next Steps

1. ✅ Add Google Maps API key (see above)
2. ✅ Test business registration with map
3. ✅ Test customer home with distance
4. ✅ Deploy to Firebase (optional)
5. ✅ Test on real device (recommended)

## Support

If something doesn't work:
1. Check console logs for errors
2. Verify API key is correctly added (no typos)
3. Confirm all APIs are enabled in Google Cloud Console
4. Test on physical device (not emulator)
5. Check location permissions in device settings

## Documentation

- 📄 `LOCATION_SETUP.md` - Detailed setup instructions
- 📄 `LOCATION_IMPLEMENTATION_SUMMARY.md` - Technical implementation details

---

**Note:** The app will still work without API key, but map features won't load. Businesses and customers can still use the app, just without the map picker.
