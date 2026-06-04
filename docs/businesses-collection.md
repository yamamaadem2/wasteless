# Business profile collection (`businesses`)

Wasteless stores each registered business in the Firestore collection **businesses**. This is the business profile store: identity and contact details, not menu items or live surplus listings (those use `business_catalog_items` and `surplus_items`).

## Location in Firestore

**Path:** `businesses/{businessId}`

## Primary key

The document ID (`businessId`) is the same as the user's **Firebase Authentication UID**. When a business signs up, the app creates one document at `businesses/{uid}`. Security rules allow a business to update only its own document (`request.auth.uid == businessId`).

## Relationships

Other collections reference this profile with a `businessId` field (string UID):

- `business_catalog_items`
- `surplus_items`
- `donations`
- `donation_requests`
- `sales_logs`
- `ml_predictions/{businessId}/items`

These are logical references only; Firestore does not enforce foreign keys.

---

## Table structure: `businesses`

| Field name | Data type | Required | Description |
|------------|-----------|----------|-------------|
| (document ID) | string | Yes | Primary key; equals Firebase Auth UID |
| email | string | Yes | Login email |
| role | string | Yes | Always `business` |
| businessName | string | Yes | Display name of the business |
| registrationNumber | string | No | Optional commercial registration |
| businessType | string | Yes | Category (e.g. bakery) |
| phoneNumber | string | Yes | Contact number (stored with +962 country code) |
| operatingHours | map | Yes | `openingTime`, `closingTime` |
| address | map | Yes | `area`, `streetName`, `buildingNumber`; optional `latitude`, `longitude` |
| logoUrl | string | No | URL to logo in Cloud Storage (set after upload) |
| createdAt | timestamp | Yes | Registration time |
| updatedAt | timestamp | Yes | Last profile update |

**Note:** The app may store a `uid` field equal to the document ID at registration. This duplicates the primary key; identity is resolved from the document path and Firebase Auth, not from that field.

---

## Nested structures

### `operatingHours` (map)

| Field | Type | Description |
|-------|------|-------------|
| openingTime | string | Opening time |
| closingTime | string | Closing time |

### `address` (map)

| Field | Type | Description |
|-------|------|-------------|
| area | string | Area / neighborhood |
| streetName | string | Street name |
| buildingNumber | string | Building number |
| latitude | number | Optional — map pin at registration |
| longitude | number | Optional — map pin at registration |

---

## Implementation

Business documents are created in `lib/providers/auth_provider.dart` during `registerBusiness()`:

`FirebaseFirestore.instance.collection('businesses').doc(uid).set({...})`

After registration, the business dashboard, surplus listings, catalog, orders, donations, and ML predictions use `FirebaseAuth.instance.currentUser?.uid` as `businessId` when reading or writing related data.

---

## Summary

The business entity is persisted in Firestore collection `businesses`, with one document per business at `businesses/{businessId}`. The document ID is the Firebase Authentication UID and serves as the primary key. Operational data (menu templates, listings, orders, donations, ML) lives in separate collections linked by `businessId`.
