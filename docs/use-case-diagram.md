# Wasteless — Full use case model

Unified view of the **Business Owner**, **Customer**, and **Donation Organization (Charity)** use case diagrams, plus automated backend behavior. Use this document for thesis/report narrative; render **Figure 0** from PlantUML for a publication-quality diagram.

**Related files**

| Asset | Purpose |
|-------|---------|
| [`plantuml/wasteless_diagrams.puml`](plantuml/wasteless_diagrams.puml) | Figures 0–3 (overview + per-actor); export PNG/SVG |
| [`firestore-schema.md`](firestore-schema.md) | Data entities behind each use case |
| [`ARCHITECTURE.md`](../ARCHITECTURE.md) | Technical stack and component layout |

---

## 1. System overview

**Wasteless** is a mobile platform that connects food businesses with **customers** (discounted surplus purchase) and **charities** (donation pickup). A single Flutter app serves all roles; after Firebase Authentication, routing depends on account type (`businesses`, `customers`, or `charities`).

```mermaid
flowchart LR
  subgraph actors [Primary actors]
    BO[Business Owner]
    CU[Customer]
    CH[Donation Organization]
  end

  subgraph system [Wasteless system boundary]
    APP[Flutter app\nFirestore / Auth / Storage]
    CF[Cloud Functions\nscheduled jobs]
    ML[ML pipeline\npredictions & retraining]
  end

  BO --> APP
  CU --> APP
  CH --> APP
  CF --> APP
  ML --> CF
```

**Core value loop**

1. Business maintains a **catalog** and publishes **surplus listings** (sale or donation).
2. Customer **browses**, **carts**, and **checks out**; business **fulfills orders**.
3. Charity **browses donations**, **requests pickup**, business **approves** and charity **completes pickup**.
4. Nightly jobs **aggregate sales** and **generate production recommendations** for the next day.

---

## 2. Actors

| Actor | Description | Firestore profile |
|-------|-------------|-------------------|
| **Business Owner** | Restaurant/bakery operator: catalog, surplus, orders, donations, analytics, ML predictions | `businesses/{uid}` |
| **Customer** | End user buying discounted surplus (pickup or delivery) | `customers/{uid}` |
| **Donation Organization** | Registered charity requesting and picking up donated food | `charities/{uid}` |
| **Cloud Functions** *(secondary)* | Scheduled aggregation, predictions, expiry cleanup, notifications | No UI |
| **ML Engineer** *(secondary)* | Seeds special days, triggers model train/deploy (ops) | Scripts / `ml_retraining_jobs` |

---

## 3. Combined use case diagram

The diagram below merges your three actor-specific diagrams into one system boundary. Dashed arrows are UML **`<<include>>`** (required sub-behavior). Dotted **`<<extend>>`** means optional extension under conditions noted in §5.

```mermaid
flowchart TB
  subgraph Wasteless["Wasteless System"]
    direction TB

  subgraph shared [Shared]
    AUTH[Register / Login]
    PROF[Update Profile]
  end

  subgraph business [Business Owner]
    CAT[Manage Item Catalog]
    CREATE_CAT[Create Item Catalog]
    SUR[Publish Surplus Listings]
    PRED[View Production Recommendations]
    ORD[Manage Customer Orders]
    DON_MGT[Handle Donation Requests]
    DASH[View Dashboard Analytics]
  end

  subgraph customer [Customer]
    LOC[Allow Location Access]
    BR_C[Browse Nearby Businesses]
    VIEW_C[View Discounted Items]
    UCART[Update Cart]
    VCART[View Cart]
    ACART[Add to Cart]
    FUL[Select Fulfillment Method]
    PAY[Select Payment Method]
    PLACE[Place Order]
    CHK[Checkout]
    TRK_C[Track Order]
  end

  subgraph charity [Donation Organization]
    BR_D[Browse Donation Listings]
    VIEW_D[View Discounted Items]
    ACART_D[Add to Cart]
    CONF[Confirm Request]
    TRK_D[Track Request]
  end

  subgraph platform [Automated / backend]
    AGG[Aggregate Daily Sales]
    MLGEN[Generate ML Predictions]
    EXP[Cancel Expired Listings]
    NTF[Send Notifications]
  end
  end

  BO((Business Owner)) --> AUTH
  BO --> PROF
  BO --> CAT
  BO --> SUR
  BO --> PRED
  BO --> ORD
  BO --> DON_MGT
  BO --> DASH

  CU((Customer)) --> AUTH
  CU --> PROF
  CU --> BR_C
  CU --> VIEW_C
  CU --> ACART
  CU --> CHK
  CU --> TRK_C

  CH((Donation Organization)) --> AUTH
  CH --> BR_D
  CH --> VIEW_D
  CH --> ACART_D
  CH --> CONF
  CH --> TRK_D

  SYS((Cloud Functions)) --> AGG
  SYS --> MLGEN
  SYS --> EXP
  SYS --> NTF

  AUTH -.->|include| CREATE_CAT
  CREATE_CAT -.->|include| CAT
  SUR -.->|include| CAT
  PRED -.->|include| CAT

  BR_C -.->|include| LOC
  VIEW_C -.->|extend| BR_C
  ACART -.->|include| UCART
  ACART -.->|include| VCART
  CHK -.->|include| ACART
  CHK -.->|include| FUL
  CHK -.->|include| PAY
  CHK -.->|include| PLACE

  BR_D -.->|include| LOC
  VIEW_D -.->|extend| BR_D
  ACART_D -.->|include| UCART
  ACART_D -.->|include| VCART
  CONF -.->|include| ACART_D

  MLGEN -.->|include| AGG
  EXP -.->|include| NTF
```

**Publication export:** copy the block `Figure00b_UseCase_FullAppCombined` from [`plantuml/wasteless_diagrams.puml`](plantuml/wasteless_diagrams.puml) to [PlantUML online](https://www.plantuml.com/plantuml/uml/) or the VS Code PlantUML extension (see [`plantuml/README.md`](plantuml/README.md)).

---

## 4. Use case catalog

### 4.1 Shared (all primary actors)

| ID | Use case | Actors | Implementation notes |
|----|----------|--------|---------------------|
| UC-AUTH | Register / Login | BO, CU, CH | Firebase Auth; role-specific registration flows |
| UC-PROF | Update Profile | BO, CU, CH | `businesses`, `customers`, or `charities` document |

### 4.2 Business Owner

| ID | Use case | Includes / extends | Collections / screens |
|----|----------|-------------------|------------------------|
| UC-BO-01 | Manage Item Catalog | — | `business_catalog_items` |
| UC-BO-02 | Create Item Catalog | Included by **Register** (first-time setup) | Onboarding / `business_reg_*` |
| UC-BO-03 | Publish Surplus Listings | `<<include>>` Manage Item Catalog | `surplus_items` (`listingType`: sale or donation) |
| UC-BO-04 | View Production Recommendations | `<<include>>` Manage Item Catalog | `ml_predictions/{businessId}/items` |
| UC-BO-05 | Manage Customer Orders | — | `orders` (status updates) |
| UC-BO-06 | Handle Donation Requests | — | `donations`, `donation_requests` |
| UC-BO-07 | View Dashboard Analytics | — | Aggregates from `sales_logs`, orders, surplus |

### 4.3 Customer

| ID | Use case | Includes / extends | Collections / screens |
|----|----------|-------------------|------------------------|
| UC-CU-01 | Allow Location Access | Included by **Browse Nearby Businesses** | `CustomerLocationProvider`, Maps API |
| UC-CU-02 | Browse Nearby Businesses | `<<include>>` Allow Location Access | Geo query on `businesses` |
| UC-CU-03 | View Discounted Items | `<<extend>>` Browse (filter surplus sale) | `surplus_items` where `listingType == sale` |
| UC-CU-04 | Add to Cart | `<<include>>` Update Cart, View Cart | In-memory / persisted cart state |
| UC-CU-05 | Update Cart | Sub of Add to Cart | Quantity changes |
| UC-CU-06 | View Cart | Sub of Add to Cart | Cart screen |
| UC-CU-07 | Checkout | `<<include>>` Add to Cart, Select Fulfillment, Select Payment, Place Order | `orders` |
| UC-CU-08 | Select Fulfillment Method | Sub of Checkout | `fulfillmentMethod`: pickup / delivery |
| UC-CU-09 | Select Payment Method | Sub of Checkout | `paymentMethod` on order |
| UC-CU-10 | Place Order | Sub of Checkout | Atomic write to `orders` |
| UC-CU-11 | Track Order | — | Order status on `orders` |

### 4.4 Donation Organization

| ID | Use case | Includes / extends | Collections / screens |
|----|----------|-------------------|------------------------|
| UC-CH-01 | Browse Donation Listings | `<<include>>` Allow Location Access | Nearby `surplus_items` / `donations` |
| UC-CH-02 | View Discounted Items | `<<extend>>` Browse (donation offers) | Donation-priced or free surplus |
| UC-CH-03 | Add to Cart | `<<include>>` Update Cart, View Cart | Charity donation cart provider |
| UC-CH-04 | Confirm Request | `<<include>>` Add to Cart | Creates `donation_requests` + `donations` |
| UC-CH-05 | Track Request | — | Donation status workflow |

*In code and Figure 3, **Confirm Request** is named **Submit Bulk Donation Requests**; **Track Request** maps to history + status on `donations`.*

### 4.5 Automated (secondary actors)

| ID | Use case | Trigger | Actor |
|----|----------|---------|-------|
| UC-SYS-01 | Aggregate Daily Sales | End of day (scheduler) | Cloud Functions |
| UC-SYS-02 | Generate ML Predictions | Daily (~06:00 Asia/Amman) | Cloud Functions |
| UC-SYS-03 | Cancel Expired Listings | Scheduled | Cloud Functions |
| UC-SYS-04 | Send Notifications | On cancel / events | Cloud Functions → `app_notifications` |
| UC-SYS-05 | Train and Deploy ML Model | Manual / queue | ML Engineer |

---

## 5. Relationships (`<<include>>` / `<<extend>>`)

| Base use case | Relationship | Target | Meaning |
|---------------|--------------|--------|---------|
| Register | `<<include>>` | Create Item Catalog | New business must define catalog templates during onboarding |
| Create Item Catalog | `<<include>>` | Manage Item Catalog | Initial catalog creation is a specialization of catalog management |
| Publish Surplus Listings | `<<include>>` | Manage Item Catalog | Listing usually references a `catalogItemId` |
| View Production Recommendations | `<<include>>` | Manage Item Catalog | Predictions are per catalog item |
| Browse Nearby Businesses | `<<include>>` | Allow Location Access | Distance sort/filter requires coordinates |
| Browse Donation Listings | `<<include>>` | Allow Location Access | Same location service as customer browse |
| View Discounted Items | `<<extend>>` | Browse * | Optional: user drills into sale/donation offers |
| Add to Cart | `<<include>>` | Update Cart, View Cart | Every add implies mutable cart state |
| Checkout | `<<include>>` | Add to Cart, Select Fulfillment, Select Payment, Place Order | Checkout cannot complete without all four |
| Confirm Request | `<<include>>` | Add to Cart | Charity submits non-empty cart |
| Generate ML Predictions | `<<include>>` | Aggregate Daily Sales | Predictions consume `sales_logs` |
| Cancel Expired Listings | `<<include>>` | Send Notifications | Users notified when orders/donations voided |

---

## 6. Cross-actor interactions

| Business action | Enables | Consumer actor |
|-----------------|---------|----------------|
| Publish surplus (`listingType: sale`) | Discounted purchase | Customer |
| Publish surplus (`listingType: donation`) | Donation browse / request | Donation Organization |
| Approve donation request | Pickup ready | Donation Organization → Complete Pickup |
| Fulfill customer order | Order complete | Customer → Track Order |
| End-of-day surplus resolution | `sales_logs` row | System → ML predictions → Business dashboard |

```mermaid
sequenceDiagram
  participant BO as Business Owner
  participant S as Wasteless
  participant CU as Customer
  participant CH as Charity

  BO->>S: Publish surplus (sale)
  CU->>S: Browse / cart / checkout
  S->>BO: New order notification
  BO->>S: Update order status
  CU->>S: Track order

  BO->>S: Publish surplus (donation)
  CH->>S: Browse / cart / confirm request
  S->>BO: Donation request
  BO->>S: Approve / ready for pickup
  CH->>S: Complete pickup
```

---

## 7. Constraints and assumptions

### 7.1 Functional constraints

| # | Constraint |
|---|------------|
| C1 | **One account, one role** — A Firebase UID maps to exactly one of `businesses`, `customers`, or `charities`. |
| C2 | **Catalog before surplus** — Surplus listings should reference `business_catalog_items` when using catalog-driven flow (`<<include>>` on publish and predictions). |
| C3 | **Listing type is exclusive per offer** — Each `surplus_items` document is either **sale** or **donation**, not both. |
| C4 | **Charity cart is separate from customer cart** — Different providers and checkout semantics (request vs paid order). |
| C5 | **Donation request 1:1 audit** — `donation_requests/{id}` mirrors `donations/{id}` for traceability. |
| C6 | **Order line items reference live surplus** — Checkout validates quantity and expiry on `surplus_items`. |
| C7 | **ML predictions are read-only in app** — Written by Cloud Functions / ML jobs, not by business clients. |

### 7.2 Non-functional constraints

| # | Constraint |
|---|------------|
| N1 | **Firestore security rules** enforce role-based read/write (no cross-tenant profile access). |
| N2 | **Location** requires OS permission; browse degrades without GPS (manual area / last known). |
| N3 | **Timezone** — Scheduled jobs use **Asia/Amman** for “business day” boundaries. |
| N4 | **No POS integration** — Production and sales quantities come from app-entered surplus and orders, not external tills. |
| N5 | **Single mobile codebase** — All primary-actor use cases run in one Flutter app with role-based navigation. |

### 7.3 Assumptions

- Businesses honestly record prepared quantity and end-of-day remaining stock.
- Charities are vetted at registration (admin/process outside this diagram).
- Payment method selection is recorded on the order; actual payment gateway integration may be simulated or manual per deployment.
- “Discounted items” means surplus offers with `discountPercent` / reduced price, not the static catalog list price.

---

## 8. Mapping: your three diagrams → this model

| Your diagram label | Unified ID | Report / code name |
|--------------------|------------|---------------------|
| Register → Create Item Catalog | UC-BO-02 → UC-BO-01 | Figure 1 `<<include>>` on surplus/predictions |
| Login | Part of UC-AUTH | Combined as **Register / Login** in PlantUML |
| Manage Item Catalog | UC-BO-01 | Manage Product Catalog |
| View Production Recommendations | UC-BO-04 | View AI Predictions |
| View Discounted Items (customer) | UC-CU-03 | View Surplus Sale Items |
| Checkout sub-steps | UC-CU-07–10 | Single **Checkout** use case with includes |
| Donation Organization “Add to Cart” | UC-CH-03 | Add to Donation Cart |
| Confirm Request | UC-CH-04 | Submit Bulk Donation Requests |
| Track Request | UC-CH-05 | View Donation History + status |

---

## 9. Per-actor diagrams (Figures 1–3)

For readable, single-actor figures in a report, use the existing PlantUML blocks:

| Figure | Block name in `wasteless_diagrams.puml` |
|--------|----------------------------------------|
| 0 — System overview (compact) | `Figure00_UseCase_SystemOverview` |
| 0b — Full app (detailed, matches §3) | `Figure00b_UseCase_FullAppCombined` |
| 1 — Business Owner | `Figure01_UseCase_BusinessOwner` |
| 2 — Customer | `Figure02_UseCase_Customer` |
| 3 — Charity | `Figure03_UseCase_Charity` |

Render instructions: [`plantuml/README.md`](plantuml/README.md).

---

## 10. Traceability to data model

| Use case group | Primary Firestore collections |
|----------------|------------------------------|
| Catalog & surplus | `business_catalog_items`, `surplus_items` |
| Customer commerce | `customers`, `orders` |
| Charity donations | `charities`, `donations`, `donation_requests` |
| Analytics & ML | `sales_logs`, `special_days`, `ml_predictions`, `ml_retraining_jobs` |
| Notifications | `app_notifications` |

Full field-level schema: [`firestore-schema.md`](firestore-schema.md).
