# Wasteless — Firestore database schema

Single reference for all Firestore collections used by the Wasteless app. Derived from `firestore.rules`, Dart models, and Cloud Functions.

**Word export:** [`firestore-schema.docx`](firestore-schema.docx) — regenerate with `docs/.docx-venv/bin/python docs/generate_firestore_schema_docx.py` after editing this file.

**Related diagrams:** Full use case model in [`use-case-diagram.md`](use-case-diagram.md); PlantUML Figures 0–3 and 24 in [`plantuml/wasteless_diagrams.puml`](plantuml/wasteless_diagrams.puml).

---

## Important notes

### Firestore is not SQL

- Collections are **document stores**, not SQL tables.
- **No foreign keys** are enforced by the database. Fields marked **«FK»** are **logical references** only (string UIDs or optional `DocumentReference`).
- Integrity is handled by **app code** and **security rules**, not by Firestore.

### Document ID conventions

| Collection | Document ID |
|------------|-------------|
| `customers`, `businesses`, `charities`, `users` | Firebase Auth **UID** |
| `business_catalog_items`, `surplus_items`, `orders`, `donations`, `app_notifications` | Auto-generated (usually) |
| `donation_requests` | **Same ID** as linked `donations/{id}` |
| `sales_logs` | `{businessId}_{itemId}_{date}` (e.g. `abc_croissant_001_2026-06-02`) |
| `special_days` | Stable slug (e.g. `ramadan_2026_jo`) |
| `ml_predictions` | Parent doc = `businessId`; subcollection `items/{itemId}` |
| `ml_retraining_jobs` | `businessId` |

### Who can write

| Collection | Client app | Cloud Functions / scripts |
|------------|------------|---------------------------|
| `customers`, `businesses`, `charities`, `users` | Own profile only | — |
| `business_catalog_items`, `surplus_items`, `orders`, `donations`, `donation_requests` | Role-based (rules) | Some cleanup jobs |
| `sales_logs`, `special_days`, `ml_predictions` (create/update) | Read only (or no write) | Yes |
| `ml_retraining_jobs` | No access | Yes |
| `app_notifications` | Create + mark read | Scheduled cleanup |

---

## Entity relationship overview

```mermaid
erDiagram
    customers ||--o{ orders : places
    businesses ||--o{ orders : fulfills
    businesses ||--o{ business_catalog_items : owns
    businesses ||--o{ surplus_items : publishes
    business_catalog_items ||--o{ surplus_items : catalogItemId
    surplus_items ||--o{ donations : surplusItemId
    businesses ||--o{ donations : offers
    charities ||--o{ donations : requests
    donations ||--|| donation_requests : same_doc_id
    businesses ||--o{ sales_logs : aggregates
    business_catalog_items ||--o{ sales_logs : catalogItemId
    businesses ||--o{ ML_PREDICTIONS_ITEMS : subcollection
    special_days ||--o{ sales_logs : contextual
    customers ||--o{ app_notifications : userId
    charities ||--o{ app_notifications : userId
```

---

## Relationship matrix

| From collection | To collection | Cardinality | Link field(s) |
|-----------------|---------------|-------------|---------------|
| `business_catalog_items` | `businesses` | N:1 | `businessId` |
| `surplus_items` | `businesses` | N:1 | `businessId` |
| `surplus_items` | `business_catalog_items` | N:1 | `catalogItemId` (optional) |
| `orders` | `customers` | N:1 | `customerId` |
| `orders` | `surplus_items` | N:M (embedded) | `items[].itemId` |
| `orders` | `businesses` | N:M (embedded) | `items[].businessId` |
| `donations` | `businesses` | N:1 | `businessId` (string or ref) |
| `donations` | `charities` | N:1 | `charityId` (when assigned) |
| `donations` | `surplus_items` | N:1 | `surplusItemId` (optional) |
| `donations` | `business_catalog_items` | N:1 | `catalogItemId` (optional) |
| `donation_requests` | `donations` | 1:1 | `donationId` = doc ID |
| `donation_requests` | `businesses`, `charities`, `surplus_items` | N:1 | `businessId`, `charityId`, `surplusItemId` |
| `sales_logs` | `businesses` | N:1 | `businessId` |
| `sales_logs` | `business_catalog_items` | N:1 | `catalogItemId` (optional) |
| `sales_logs` | `special_days` | contextual | `specialDayId`, `isSpecialDay` |
| `ml_predictions/.../items` | `businesses` | N:1 | parent path `{businessId}` |
| `ml_predictions/.../items` | `business_catalog_items` | N:1 | `itemId` (doc ID) |
| `app_notifications` | `customers` / `charities` | N:1 | `userId` |

---

## Collections (tables)

Summary of all collections:

| # | Collection | Description |
|---|------------|-------------|
| 1 | `customers` | End-user profiles for people who browse and buy discounted surplus food. |
| 2 | `businesses` | Business owner profiles (name, location, hours, logo). |
| 3 | `charities` | Charity organization profiles that request food donations. |
| 4 | `users` | Legacy customer/charity profiles from older app versions. |
| 5 | `business_catalog_items` | Reusable menu templates (name, category, default price)—not live stock. |
| 6 | `surplus_items` | Daily live listings offered for sale or donation with quantities and pricing. |
| 7 | `orders` | Customer checkout records linking to surplus listings and businesses. |
| 8 | `donations` | Donation offers and pickup workflow between businesses and charities. |
| 9 | `donation_requests` | Audit row mirroring charity pickup requests (1:1 with a donation). |
| 10 | `sales_logs` | End-of-day aggregated sales/waste metrics for machine learning. |
| 11 | `special_days` | Jordan holidays and events that affect demand forecasting. |
| 12 | `ml_predictions` / `items` | Per-item recommended production quantities for the next day. |
| 13 | `app_notifications` | In-app messages (e.g. order/donation cancelled because item expired). |
| 14 | `ml_retraining_jobs` | Backend flag when a business has enough data to retrain the ML model. |

---

### 1. `customers`

**Table description:** Stores registered **customer** accounts—people who use the app to find nearby surplus food, place orders, and manage delivery or pickup. Each document is created at signup in `auth_provider.dart`. The document ID is the Firebase Auth UID (primary key). Customers can read and update only their own profile. Orders reference this collection via `orders.customerId`.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Primary key; Firebase Auth UID |
| `uid` | string | yes | Duplicate of doc ID (optional to remove in future) |
| `email` | string | yes | Login email address |
| `role` | string | yes | Always `"customer"` for routing and rules |
| `firstName` | string | yes | Given name |
| `lastName` | string | yes | Family name |
| `gender` | string | yes | Profile field from registration |
| `phoneNumber` | string | yes | Contact number in E.164 format (+962…) |
| `address` | map | yes | Delivery area: `area`, `streetName`, `buildingNumber`; optional `zipCode`, `latitude`, `longitude` |
| `createdAt` | timestamp | yes | Account creation time |
| `updatedAt` | timestamp | yes | Last profile update |

**Referenced by:** `orders.customerId`, `app_notifications.userId`.

---

### 2. `businesses`

**Table description:** Stores **business owner** profiles—food retailers (e.g. bakeries) that register on Wasteless, set operating hours and location, upload a logo, and publish surplus listings. Document ID equals Firebase Auth UID. This collection is the anchor for `businessId` on catalog items, surplus listings, donations, orders (via line items), sales logs, and ML predictions. Businesses can read any authenticated profile but may update only their own document.

**Report export:** [`businesses-collection.docx`](businesses-collection.docx) (standalone Word section for this collection).

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auth UID |
| `uid` | string | yes | |
| `email` | string | yes | |
| `role` | string | yes | `"business"` |
| `businessName` | string | yes | |
| `registrationNumber` | string | no | |
| `businessType` | string | yes | e.g. bakery |
| `phoneNumber` | string | yes | |
| `operatingHours` | map | yes | `openingTime`, `closingTime` |
| `address` | map | yes | `area`, `streetName`, `buildingNumber`, optional `latitude`, `longitude` |
| `logoUrl` | string | no | Cloud Storage URL |
| `createdAt` | timestamp | yes | |
| `updatedAt` | timestamp | yes | |

**Referenced by:** `business_catalog_items`, `surplus_items`, `donations`, `donation_requests`, `sales_logs`, `ml_predictions/{businessId}`.

---

### 3. `charities`

**Table description:** Stores **charity organization** profiles—nonprofits that browse available donations, request pickup, and complete the donation workflow with businesses. Document ID equals Firebase Auth UID. Charities are linked from `donations` and `donation_requests` via `charityId`, and may receive `app_notifications`. Charities can read other charity/business profiles where rules allow but update only their own document.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auth UID |
| `uid` | string | yes | |
| `email` | string | yes | |
| `role` | string | yes | `"charity"` |
| `organizationName` | string | yes | |
| `registrationNumber` | string | no | |
| `phoneNumber` | string | yes | |
| `address` | map | yes | `area`, `streetName`, `buildingNumber` |
| `logoUrl` | string | no | |
| `createdAt` | timestamp | yes | |
| `updatedAt` | timestamp | yes | |

**Referenced by:** `donations.charityId`, `donation_requests.charityId`, `app_notifications.userId`.

---

### 4. `users` (legacy)

**Table description:** **Legacy** profile collection kept for accounts created before role-specific collections (`customers`, `charities`) were introduced. Document ID equals Firebase Auth UID. At login, the app checks `customers`, `businesses`, and `charities` first, then falls back to `users`. New signups should not use this collection; it exists only to avoid breaking older data.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auth UID |
| `role` | string | yes | May include `"charity"` when no `charities` doc exists |
| (other profile fields) | varies | no | Legacy shape |

**Note:** Auth checks `customers`, `businesses`, `charities`, then `users`.

---

### 5. `business_catalog_items`

**Table description:** Stores reusable **menu/catalog templates** for each business—product name, category, default price, and image—not day-specific stock. Businesses maintain this catalog once, then create daily `surplus_items` linked via `catalogItemId`. The same catalog item ID is used for ML predictions (`ml_predictions/.../items/{itemId}`) and stable keys in `sales_logs`. Document IDs are auto-generated.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auto-generated |
| `businessId` | string | yes | «FK» → `businesses` |
| `name` | string | yes | |
| `category` | string | yes | Default `"Other"` |
| `description` | string | no | |
| `defaultPrice` | number | no | |
| `imageUrl` | string | no | |
| `createdAt` | timestamp | yes | |
| `updatedAt` | timestamp | yes | |

**Referenced by:** `surplus_items.catalogItemId`, `donations.catalogItemId`, `sales_logs.catalogItemId`, `ml_predictions/.../items/{itemId}`.

---

### 6. `surplus_items`

**Table description:** Stores **live surplus listings** for a given day—what the business actually produced, how much sold in-store, how much is available on the app, discount, expiry, and whether the listing is for **sale** or **donation**. This is the operational heart of the app: customers order from sale listings; charities see donation listings. Quantities drive end-of-day `sales_logs` aggregation. Document IDs are auto-generated; `businessId` links to `businesses`.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auto-generated |
| `businessId` | string | yes | «FK» → `businesses` |
| `catalogItemId` | string | no | «FK» → `business_catalog_items` |
| `businessName` | string | yes | Denormalized |
| `businessType` | string | yes | Denormalized |
| `businessArea` | string | yes | Denormalized |
| `name` | string | yes | |
| `producedQuantity` | int | yes | |
| `soldQuantity` | int | yes | In-store + completed app sales |
| `quantityAvailable` | int | yes | Units left for app |
| `originalPrice` | number | yes | |
| `discountPercentage` | int | yes | |
| `listingType` | string | yes | `sale` \| `donation` |
| `status` | string | yes | e.g. `available`, `sold`, `donated` |
| `expiryDate` | timestamp | yes | |
| `dateString` | string | yes | `YYYY-MM-DD` |
| `autoDonatePending` | bool | no | |
| `closingTime` | string | no | e.g. `"10:00 PM"` |
| `reservedForApp` | bool | no | Default true |
| `imageUrl` | string | no | |
| `createdAt` | timestamp | no | |
| `updatedAt` | timestamp | no | |

**Referenced by:** `orders.items[].itemId`, `donations.surplusItemId`; source for nightly `sales_logs`.

#### Algorithm 6: Discounted sale listings

Businesses set a discount percentage on sale listings. Customers see reduced prices in the marketplace until items sell out or expire.

**Steps:**

1. The business opens the Surplus Hub, selects a catalog product, and enters produced quantity, in-store sold quantity, discount percentage, and expiry date.
2. The system computes surplus quantity for the app and discounted unit price from the catalog price, then saves a sale listing (`listingType` = `sale`, `status` = `available`) in `surplus_items`.
3. Customers browse nearby businesses and view sale listings with reduced prices while `quantityAvailable` > 0 and the expiry date has not passed.
4. When customers place orders, stock is reserved and `soldQuantity` is updated on completion; listings with no remaining quantity or past expiry are removed from the marketplace. Donation is a separate workflow (charity listings in the same collection with `listingType` = `donation`), not an automatic step after discounting.

---

### 7. `orders`

**Table description:** Stores **customer orders** for discounted surplus bought through the app. Each document records the customer, line items (embedded array pointing at `surplus_items`), fulfillment (pickup or delivery), payment, totals, and status through business acceptance to completion or cancellation. Completing an order can increment `soldQuantity` on the linked surplus listing. `customerId` references `customers`; each line item’s `businessId` references `businesses`.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auto-generated |
| `customerId` | string | yes | «FK» → `customers` (or ref) |
| `items` | array | yes | See **Order line item** below |
| `fulfillmentMethod` | string | yes | `pickup` \| `delivery` |
| `deliveryAddress` | map | no | `area`, `street`, `building` |
| `paymentMethod` | string | yes | `cash` \| `card` |
| `subtotal` | number | yes | |
| `deliveryFee` | number | yes | |
| `total` | number | yes | |
| `status` | string | yes | `pending`, `accepted`, `rejected`, `ready_for_pickup`, `completed`, `cancelled` |
| `cancellationReason` | string | no | e.g. `item_expired` |
| `appSaleRecorded` | bool | no | Surplus `soldQuantity` already updated |
| `dateString` | string | yes | `YYYY-MM-DD` |
| `createdAt` | timestamp | yes | |
| `updatedAt` | timestamp | yes | |

#### Embedded: `items[]` (order line)

| Field | Type | Description |
|-------|------|-------------|
| `itemId` | string | «FK» → `surplus_items` |
| `name` | string | |
| `quantity` | int | |
| `unitPrice` | number | Discounted |
| `originalUnitPrice` | number | |
| `businessId` | string | «FK» → `businesses` |
| `businessName` | string | Denormalized |

**Status flow:** `pending` → `accepted` → `ready_for_pickup` → `completed` (or `cancelled` / `rejected`).

---

### 8. `donations`

**Table description:** Stores **donation offers** from businesses to charities—food listed for pickup rather than sale, including quantity, deadline, and workflow status (available → pending → accepted/rejected → ready for pickup → completed). Supports manual donations and automatic donation when surplus is not sold. May link to a `surplus_items` document and optional `catalogItemId`. `businessId` and `charityId` tie the offer to the two parties; denormalized names avoid extra reads in the UI.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auto-generated |
| `businessId` | string / ref | yes | «FK» → `businesses` |
| `charityId` | string / ref | no | «FK» → `charities` (after request) |
| `surplusItemId` | string | no | «FK» → `surplus_items` |
| `catalogItemId` | string | no | «FK» → `business_catalog_items` |
| `businessName` | string | yes | Denormalized |
| `businessArea` | string | yes | Denormalized |
| `itemName` | string | yes | |
| `quantity` | int | yes | |
| `donationType` | string | yes | `manual` \| `automatic` |
| `status` | string | yes | See **Donation status** below |
| `pickupDeadline` | timestamp | yes | |
| `charityName` | string | no | |
| `charityPhone` | string | no | |
| `charityEmail` | string | no | |
| `pickupRequestedAt` | timestamp | no | Charity requested pickup |
| `acceptedAt` | timestamp | no | Business accepted |
| `completedAt` | timestamp | no | Charity confirmed pickup |
| `imageUrl` | string | no | |
| `dateString` | string | yes | `YYYY-MM-DD` |
| `createdAt` | timestamp | yes | |
| `updatedAt` | timestamp | no | |

#### Donation status values

`available` → `pending` → `accepted` \| `rejected` → `ready_for_pickup` → `completed`

Legacy: `reserved_for_charity` (treated as accepted). Expiry: `cancelled` with `cancellationReason: item_expired`.

**Pair:** `donation_requests/{sameId}` created/updated in parallel.

---

### 9. `donation_requests`

**Table description:** Stores an **audit and workflow mirror** when a charity requests pickup on a donation. Document ID is intentionally the **same** as the parent `donations` document (1:1). It duplicates key fields (business, charity, item, status) so businesses can query pending requests and rules can validate transitions independently. Updated in parallel with `donations` when charities submit carts or businesses accept/reject/mark ready.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | = `donationId` |
| `donationId` | string | yes | «FK» → `donations` |
| `businessId` | string / ref | yes | «FK» → `businesses` |
| `charityId` | string / ref | yes | «FK» → `charities` |
| `surplusItemId` | string | no | «FK» → `surplus_items` |
| `itemName` | string | yes | |
| `quantity` | int | yes | |
| `businessName` | string | yes | |
| `businessArea` | string | yes | |
| `donationType` | string | yes | `manual` \| `automatic` |
| `status` | string | yes | Mirrors donation workflow |
| `pickupDeadline` | timestamp | yes | |
| `charityName` | string | yes | |
| `charityPhone` | string | no | |
| `charityEmail` | string | no | |
| `pickupRequestedAt` | timestamp | no | |
| `acceptedAt` | timestamp | no | |
| `dateString` | string | yes | |
| `createdAt` | timestamp | yes | |
| `updatedAt` | timestamp | yes | |

---

### 10. `sales_logs`

**Table description:** Stores **one row per business, per catalog/product, per calendar day** summarizing production, in-store demand, surplus cleared via the app or donations, and **truly wasted** quantity. Populated nightly by the `aggregateDailySales` Cloud Function (not by the mobile app). This is the main **training dataset** for demand forecasting and waste analytics. Document ID format: `{businessId}_{itemId}_{date}`. Links optionally to `special_days` for holiday context.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | `{businessId}_{itemId}_{date}` |
| `businessId` | string | yes | «FK» → `businesses` |
| `businessName` | string | yes | |
| `businessType` | string | yes | |
| `businessArea` | string | yes | |
| `itemId` | string | yes | Stable product key |
| `catalogItemId` | string | no | «FK» → `business_catalog_items` |
| `itemName` | string | yes | |
| `date` | string | yes | `YYYY-MM-DD` |
| `dayOfWeek` | int | yes | 0–6 |
| `weekNumber` | int | yes | |
| `month` | int | yes | |
| `year` | int | yes | |
| `producedQuantity` | int | yes | |
| `naturalDemand` | int | yes | In-store sales (= `soldQuantity`) |
| `overProduced` | int | yes | |
| `clearedViaApp` | int | yes | From completed orders |
| `clearedViaDonation` | int | yes | From completed donations |
| `trulyWasted` | int | yes | `max(0, overProduced - clearedViaApp - clearedViaDonation)` |
| `soldOut` | bool | yes | |
| `discountPercentage` | int | yes | |
| `listingType` | string | yes | |
| `isSpecialDay` | bool | yes | |
| `specialDayId` | string | no | «FK» → `special_days` |
| `specialDayName` | string | no | |
| `surplusListingIds` | array | no | Multiple surplus docs merged |
| `createdAt` | timestamp | yes | |
| `updatedAt` | timestamp | yes | |

---

### 11. `special_days`

**Table description:** Stores **calendar events and public holidays** (Jordan-focused) that affect food demand—Ramadan, Eid, national days, etc. Each document has a date range, type, and expected impact level. Used when building `sales_logs` (`isSpecialDay`) and when generating ML predictions. Seeded by admin/scripts (`seedSpecialDays.js`); mobile clients read only. `businessId` null means the event applies to all businesses in the country.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | e.g. `ramadan_2026_jo` |
| `name` | string | yes | |
| `startDate` | string | yes | `YYYY-MM-DD` |
| `endDate` | string | yes | `YYYY-MM-DD` |
| `type` | string | yes | `holiday` \| `event` |
| `expectedImpact` | string | yes | `high`, `med`, etc. |
| `businessId` | string | no | `null` = all businesses in country |
| `country` | string | yes | `JO` |
| `isRecurring` | bool | yes | |
| `createdAt` | timestamp | yes | |

---

### 12. `ml_predictions` → subcollection `items`

**Table description:** Stores **machine-learning production recommendations**—how many units of each catalog item a business should prepare for a target date. Structured as a subcollection under each business: `ml_predictions/{businessId}/items/{catalogItemId}`. Written by `fetchDailyPredictions` (Cloud Function) or offline Python scripts; read by the business predictions screen. Includes recommended quantity, confidence (based on history length), and model metadata. Deleted from the app when a catalog item is removed.

**Physical path:** `ml_predictions/{businessId}/items/{itemId}` — parent document may be empty; data lives in subcollection.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `businessId` | string | yes | «FK» → `businesses` (parent doc ID) |
| `itemId` | string | yes | «FK» → `business_catalog_items` (subdoc ID) |
| `itemName` | string | yes | |
| `recommendedQuantity` | int | yes | Suggested production for `predictedFor` |
| `confidence` | string | yes | `high` \| `medium` \| `low` |
| `predictedFor` | string | yes | Target date `YYYY-MM-DD` |
| `generatedAt` | timestamp | yes | |
| `daysOfHistory` | int | yes | Distinct days in `sales_logs` |
| `rawPrediction` | number | no | Model output before rounding |
| `modelVersion` | string | yes | e.g. `xgboost-v1` |
| `seriesId` | string | no | `{businessId}_{itemName}` |

**Written by:** `fetchDailyPredictions` Cloud Function (and manual Python scripts). **Deleted by:** app when catalog item removed.

---

### 13. `app_notifications`

**Table description:** Stores **in-app notification messages** for customers and charities—e.g. when an order or donation is cancelled because a listing expired. Each document targets one user via `userId` (customer or charity UID). The app shows unread messages as snackbars and marks them read. Intended as a bridge until Firebase Cloud Messaging push is fully integrated. Document IDs are auto-generated.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | Auto-generated |
| `userId` | string | yes | «FK» → `customers` or `charities` |
| `type` | string | yes | e.g. `order_cancelled_expired`, `donation_cancelled_expired` |
| `orderId` | string | no | |
| `donationId` | string | no | |
| `title` | string | yes | |
| `body` | string | yes | |
| `read` | bool | yes | |
| `createdAt` | timestamp | yes | |

---

### 14. `ml_retraining_jobs`

**Table description:** Stores **backend-only flags** that a business has accumulated enough `sales_logs` (e.g. 30+ days) to warrant retraining the ML model. Document ID equals `businessId`. Written by `checkRetrainingQueue` Cloud Function; not visible to the mobile app (security rules deny all client access). Operators use the `status` and `note` fields as a reminder to run the offline training pipeline.

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` (doc ID) | string | yes | = `businessId` |
| `businessId` | string | yes | |
| `businessName` | string | no | |
| `salesLogCount` | int | yes | |
| `status` | string | yes | e.g. `ready_to_retrain`, `completed` |
| `triggeredAt` | timestamp | yes | |
| `note` | string | no | Manual pipeline instructions |

**Written by:** `checkRetrainingQueue` Cloud Function.

---

## Cloud Storage (not Firestore)

Files referenced by URL fields in Firestore:

| Path prefix | Used by |
|-------------|---------|
| `business_logos/` | `businesses.logoUrl` |
| `charity logos` | `charities.logoUrl` |
| Menu/surplus images | `business_catalog_items.imageUrl`, `surplus_items.imageUrl`, `donations.imageUrl` |

---

## Indexes

Composite indexes are defined in [`firestore.indexes.json`](../firestore.indexes.json) (e.g. `sales_logs` by `businessId` + `date`, `donations` by status and business/charity).

---

## Changelog

| Date | Note |
|------|------|
| 2026-06-02 | Initial consolidated schema doc |
| 2026-06-03 | Table descriptions for all 14 collections |
