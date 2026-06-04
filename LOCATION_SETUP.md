# Location-Based Features Setup Guide

This guide will help you complete the setup for the new location-based features in WasteWise.

## Features Implemented

### 1. **Business Registration with Map Location**
- Businesses can now select their exact location on a map during registration (Step 2)
- The location coordinates (latitude/longitude) are stored in Firestore
- Businesses can also use their current location with one tap

### 2. **Customer Location Services**
- Customers' locations are automatically requested when they open the app
- Location is used to calculate distance to nearby businesses
- Pull-to-refresh updates both businesses and customer location

### 3. **Distance-Based Filtering**
- Businesses are sorted by distance (nearest first) when location is available
- Distance is displayed on each business card (e.g., "2.5 km", "350 m")
- If location is not available, businesses are sorted by number of active items

## Configuration Required

### Google Maps API Key

You need to obtain a Google Maps API Key and add it to your project:

#### Step 1: Get Google Maps API Key

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select an existing one
3. Enable the following APIs:
   - Maps SDK for Android
   - Maps SDK for iOS
   - Geocoding API
   - Places API (optional, for future features)
4. Go to "Credentials" and create an API key
5. Restrict the API key:
   - For Android: Add your app's package name and SHA-1 certificate fingerprint
   - For iOS: Add your app's bundle identifier

#### Step 2: Add API Key to Android

Open `android/app/src/main/AndroidManifest.xml` and replace `YOUR_GOOGLE_MAPS_API_KEY_HERE` with your actual API key:

```xml
<meta-data
    android:name="com.google.android.geo.API_KEY"
    android:value="AIzaSyXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX"/>
```

#### Step 3: Add API Key to iOS

1. Open `ios/Runner/AppDelegate.swift`
2. Add the following import at the top:
   ```swift
   import GoogleMaps
   ```
3. Add the API key in the `application` method:
   ```swift
   GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY_HERE")
   ```

The complete `AppDelegate.swift` should look like:

```swift
import UIKit
import Flutter
import GoogleMaps

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GMSServices.provideAPIKey("YOUR_GOOGLE_MAPS_API_KEY_HERE")
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
```

## Testing the Features

### Test Business Registration

1. Start the business registration flow
2. On Step 2 (Address), you'll see a new "Business Location" section
3. Tap "Select Location on Map" to open the map picker
4. Tap anywhere on the map to select the business location
5. Or tap "Use Current Location" to use your device's current location
6. Confirm the location and continue with registration
7. The coordinates will be saved with the business profile

### Test Customer Home

1. Login as a customer
2. Grant location permissions when prompted
3. The app will fetch your current location automatically
4. Businesses will be sorted by distance (nearest first)
5. Each business card will show the distance from your location
6. Pull down to refresh both businesses and your location

### Test Customer Registration

1. Start customer registration
2. On Step 2 (Address), select your location on the map
3. This helps provide better location-based services

## Firestore Data Structure

### Business Document
```javascript
{
  businessName: "Example Bakery",
  businessType: "Bakery",
  address: {
    area: "Downtown",
    streetName: "Main Street",
    buildingNumber: "123",
    latitude: 31.9539,    // NEW
    longitude: 35.9106    // NEW
  },
  operatingHours: {
    openingTime: "8:00 AM",
    closingTime: "9:00 PM"
  },
  // ... other fields
}
```

### Customer Document
```javascript
{
  firstName: "John",
  lastName: "Doe",
  address: {
    area: "Downtown",
    streetName: "First Street",
    buildingNumber: "456",
    zipCode: "11183",
    latitude: 31.9545,    // NEW (optional)
    longitude: 35.9102    // NEW (optional)
  },
  // ... other fields
}
```

## Firestore Security Rules

Make sure your Firestore security rules allow reading the `latitude` and `longitude` fields:

```javascript
match /businesses/{businessId} {
  allow read: if true; // Public read access
  allow create: if request.auth != null 
    && request.auth.uid == businessId
    && request.resource.data.keys().hasAll(['businessName', 'businessType', 'address']);
  allow update: if request.auth != null 
    && request.auth.uid == businessId;
}
```

## Troubleshooting

### Location Not Working

1. **Check Permissions**: Make sure location permissions are granted in device settings
2. **Enable Location Services**: Ensure location services are enabled on the device
3. **API Key**: Verify the Google Maps API key is correctly added
4. **Internet Connection**: Location services require internet access

### Map Not Loading

1. **Check API Key**: Ensure the Maps SDK API is enabled in Google Cloud Console
2. **Check Billing**: Google Maps requires a billing account (free tier available)
3. **Check Bundle ID**: For iOS, verify the bundle identifier is added to API key restrictions

### Distance Not Showing

1. **Check Location Permission**: Customer must have granted location permission
2. **Check Business Coordinates**: Business must have latitude/longitude stored
3. **Refresh**: Pull down to refresh on the customer home screen

## Performance Notes

- Location is fetched once when the customer home screen loads
- Pull-to-refresh updates the location
- Distance calculations are done client-side (no additional API calls)
- Businesses without coordinates appear at the end of the list

## Future Enhancements

Potential improvements for future versions:

1. **Radius Filtering**: Add a filter to show only businesses within X km
2. **Map View**: Show all businesses on a map view
3. **Auto-Update Location**: Periodically update customer location in the background
4. **Navigation**: Add "Get Directions" button to open Google Maps
5. **Search by Distance**: Allow searching "businesses within 5km"

## Support

If you encounter any issues:
1. Check the console logs for error messages
2. Verify all configuration steps above
3. Test on a physical device (emulators may have limited location support)
4. Check that all required permissions are granted
