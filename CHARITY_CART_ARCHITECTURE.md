# Charity Donation Cart - System Architecture

## High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                         Flutter App                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌────────────────────────────────────────────────────────┐    │
│  │                    UI Layer                             │    │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │    │
│  │  │ CharityHome  │  │ DonationCart │  │ Other Screens│ │    │
│  │  │   Screen     │  │   Screen     │  │              │ │    │
│  │  └──────┬───────┘  └──────┬───────┘  └──────────────┘ │    │
│  └─────────┼──────────────────┼────────────────────────────┘    │
│            │                  │                                 │
│  ┌─────────▼──────────────────▼────────────────────────────┐    │
│  │              Provider Layer (State Management)          │    │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │    │
│  │  │  Donation    │  │ DonationCart │  │    Auth      │ │    │
│  │  │  Provider    │  │  Provider    │  │  Provider    │ │    │
│  │  └──────┬───────┘  └──────┬───────┘  └──────┬───────┘ │    │
│  └─────────┼──────────────────┼──────────────────┼─────────┘    │
│            │                  │                  │              │
│  ┌─────────▼──────────────────▼──────────────────▼─────────┐    │
│  │                    Model Layer                           │    │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │    │
│  │  │  Donation    │  │ DonationCart │  │    User      │ │    │
│  │  │    Model     │  │    Item      │  │   Model      │ │    │
│  │  └──────────────┘  └──────────────┘  └──────────────┘ │    │
│  └──────────────────────────────────────────────────────────┘    │
│                              │                                   │
└──────────────────────────────┼───────────────────────────────────┘
                               │
                               ▼
                     ┌─────────────────────┐
                     │   Firebase/Cloud    │
                     │     Firestore       │
                     └─────────────────────┘
```

## Component Interaction Diagram

```
┌──────────────┐         ┌──────────────────┐         ┌──────────────┐
│              │         │                  │         │              │
│  Charity     │────────▶│   Donation       │────────▶│  Firestore   │
│  Home        │ Listen  │   Provider       │ Stream  │  donations/  │
│  Screen      │◀────────│                  │◀────────│  collection  │
│              │ Notify  │                  │         │              │
└──────┬───────┘         └──────────────────┘         └──────────────┘
       │                                                              
       │ Add to Cart                                                  
       │                                                              
       ▼                                                              
┌──────────────┐         ┌──────────────────┐                        
│              │         │                  │                        
│  Donation    │────────▶│  DonationCart    │                        
│  Card        │ Update  │   Provider       │                        
│              │◀────────│  (Local State)   │                        
│              │ Notify  │                  │                        
└──────────────┘         └────────┬─────────┘                        
                                  │                                  
                                  │ View Cart                        
                                  │                                  
                                  ▼                                  
                         ┌──────────────────┐                        
                         │                  │                        
                         │  Donation Cart   │                        
                         │    Screen        │                        
                         │                  │                        
                         └────────┬─────────┘                        
                                  │                                  
                                  │ Submit All                       
                                  │                                  
                                  ▼                                  
                         ┌──────────────────┐         ┌──────────────┐
                         │  DonationCart    │ Batch   │  Firestore   │
                         │   Provider       │────────▶│  donations/  │
                         │  .submitAll()    │ Write   │  + requests/ │
                         └──────────────────┘         └──────────────┘
```

## Data Flow Diagram

### Adding Item to Cart (Local Operation)

```
User Taps "Add to Cart"
          │
          ▼
    [UI] Donation Card
          │
          ├─ Read donation details
          │
          ▼
    [Provider] DonationCartProvider.addToCart()
          │
          ├─ Check if item already in cart
          │   ├─ Yes: Increment quantity
          │   └─ No: Create new DonationCartItem
          │
          ├─ Add to _items list
          │
          ├─ Call notifyListeners()
          │
          ▼
    [UI] All listening widgets rebuild
          │
          ├─ Cart badge updates
          ├─ FAB updates
          ├─ Header notification updates
          └─ Button changes to "Remove"
```

### Submitting Cart (Network Operation)

```
User Taps "Submit All Requests"
          │
          ▼
    [Provider] DonationCartProvider.submitAllRequests()
          │
          ├─ Set _isSubmitting = true
          ├─ Call notifyListeners()
          │
          ▼
    [UI] Show loading state
          │
          ▼
    [Provider] Validate all items
          │
          ├─ Check quantities
          ├─ Verify charity ID
          │
          ▼
    [Provider] Create Firestore batch
          │
          ├─ For each cart item:
          │   │
          │   ├─ Check availability in Firestore
          │   │   ├─ Available: Continue
          │   │   └─ Not available: Add to failed list
          │   │
          │   ├─ Update donations document
          │   │   ├─ status: "available" → "pending"
          │   │   ├─ charityId: [current charity]
          │   │   ├─ charityName: [name]
          │   │   ├─ quantity: [requested amount]
          │   │   └─ pickupRequestedAt: [timestamp]
          │   │
          │   └─ Create donation_requests document
          │       ├─ donationId: [id]
          │       ├─ businessId: [business]
          │       ├─ charityId: [charity]
          │       ├─ status: "pending"
          │       └─ [all donation details]
          │
          ▼
    [Firestore] Commit batch
          │
          ├─ Success: All writes committed atomically
          └─ Failure: Nothing committed, error returned
          │
          ▼
    [Provider] Process results
          │
          ├─ Remove successful items from cart
          ├─ Set _isSubmitting = false
          ├─ Update _error if needed
          ├─ Call notifyListeners()
          │
          ▼
    [UI] Show result
          │
          ├─ Success: Show snackbar, navigate back
          └─ Error: Show error message, keep failed items
```

## State Management Flow

```
┌─────────────────────────────────────────────────────────────────┐
│                    Application State                             │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  Global State (Providers)                                        │
│  ┌────────────────────────────────────────────────────────┐     │
│  │ AuthProvider: User session, charity info               │     │
│  │ DonationProvider: All donations (streamed from FB)     │     │
│  │ DonationCartProvider: Cart items (local, ephemeral)    │     │
│  └────────────────────────────────────────────────────────┘     │
│                                                                  │
│  Local State (StatefulWidgets)                                   │
│  ┌────────────────────────────────────────────────────────┐     │
│  │ _isProcessing: Button loading state                    │     │
│  │ _filter: Current donation filter                       │     │
│  │ _visibleDonationCount: Pagination state                │     │
│  └────────────────────────────────────────────────────────┘     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

## Firestore Data Structure

```
Firestore Root
│
├── donations/
│   └── {donationId}
│       ├── id: string
│       ├── businessId: string (or DocumentReference)
│       ├── businessName: string
│       ├── businessArea: string
│       ├── itemName: string
│       ├── quantity: number ◄─── Updated by cart submission
│       ├── pickupDeadline: timestamp
│       ├── status: string ◄────── "available" → "pending"
│       ├── charityId: string ◄─── Added by cart submission
│       ├── charityName: string ◄─ Added by cart submission
│       ├── charityPhone: string? ◄ Added by cart submission
│       ├── charityEmail: string? ◄ Added by cart submission
│       ├── pickupRequestedAt: timestamp ◄─ Added by cart submission
│       ├── createdAt: timestamp
│       └── updatedAt: timestamp
│
└── donation_requests/ ◄─────────── Created by cart submission
    └── {donationId} (same as donation doc ID)
        ├── donationId: string
        ├── businessId: string
        ├── charityId: string
        ├── charityName: string
        ├── charityPhone: string?
        ├── charityEmail: string?
        ├── status: string ("pending", "accepted", etc.)
        ├── itemName: string
        ├── quantity: number
        ├── businessName: string
        ├── businessArea: string
        ├── pickupDeadline: timestamp
        ├── donationType: string
        ├── surplusItemId: string?
        ├── pickupRequestedAt: timestamp
        ├── createdAt: timestamp
        └── updatedAt: timestamp
```

## Security Rules (Simplified)

```javascript
// Firestore Security Rules
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Donations - charities can request pickup
    match /donations/{donationId} {
      // Charity can update to request pickup
      allow update: if request.auth != null 
                    && request.resource.data.status == "pending"
                    && request.resource.data.charityId == request.auth.uid
                    && resource.data.status == "available";
    }
    
    // Donation Requests - charities create, businesses respond
    match /donation_requests/{requestId} {
      // Charity can create request
      allow create: if request.auth != null
                    && request.resource.data.charityId == request.auth.uid;
      
      // Business can update status
      allow update: if request.auth != null
                    && resource.data.businessId == request.auth.uid;
    }
  }
}
```

## Error Handling Flow

```
[User Action]
     │
     ▼
[Try Operation]
     │
     ├─ Success ──────────────────────────────────┐
     │                                             │
     └─ Failure ─┬─ Network Error                 │
                 │    └─ Retry option              │
                 │                                 │
                 ├─ Item Unavailable               │
                 │    └─ Remove from cart          │
                 │                                 │
                 ├─ Permission Denied              │
                 │    └─ Show error, stay in cart  │
                 │                                 │
                 ├─ Validation Error               │
                 │    └─ Highlight issue           │
                 │                                 │
                 └─ Unknown Error                  │
                      └─ Generic error message     │
                                                   │
                                                   ▼
                                          [Update UI]
                                                   │
                                                   └─ Notify user
```

## Performance Optimization

```
Optimization Strategies:
├─ Cart Operations (Local State)
│  ├─ No network calls for add/remove/update
│  ├─ Immediate UI feedback
│  └─ O(1) lookups using Map internally
│
├─ Donation Streaming (Real-time Updates)
│  ├─ Use Firestore snapshots (not polling)
│  ├─ Filter at database level (where clauses)
│  └─ Lazy load donation list (pagination)
│
├─ Batch Submissions (Reduce Network Calls)
│  ├─ Single batch for all cart items
│  ├─ Reduces from N calls to 1 call
│  └─ Atomic operation ensures consistency
│
└─ UI Rendering (Smooth 60fps)
   ├─ Use ValueKey for list items (efficient updates)
   ├─ Minimize rebuilds (Consumer at appropriate level)
   └─ Avoid expensive operations in build()
```

## Scalability Considerations

```
Current Design:
├─ Cart Size: Handles 1-50 items efficiently
├─ Business Count: No limit on unique businesses
├─ Concurrent Users: Firestore handles thousands
└─ Real-time Updates: Scales with Firestore

Potential Bottlenecks:
├─ Batch write limit: 500 operations (unlikely to hit)
├─ Document size: 1MB limit (not an issue for our data)
└─ Client-side rendering: Large carts (50+) may slow UI

Future Optimizations:
├─ Virtual scrolling for very large carts
├─ Pagination of cart items (if needed)
├─ Background submission for large carts
└─ Caching strategies for frequent operations
```

## Testing Architecture

```
Testing Pyramid:
┌────────────────┐
│   Manual E2E   │ ◄─── User acceptance testing
├────────────────┤
│  Integration   │ ◄─── Provider + Firestore + UI
├────────────────┤
│   Widget       │ ◄─── Individual screens and widgets
├────────────────┤
│     Unit       │ ◄─── Models, utilities, helpers
└────────────────┘

Mock Strategy:
├─ Unit Tests: Mock everything (Firestore, providers)
├─ Widget Tests: Mock providers, real widgets
├─ Integration Tests: Mock Firestore (emulator), real app
└─ E2E Tests: Real everything (staging environment)
```

---

## Key Architectural Decisions

### 1. Local Cart State
**Decision**: Cart state lives in memory, not persisted  
**Rationale**: Simpler implementation, clearer session boundaries  
**Trade-off**: Cart lost on app restart (acceptable for MVP)

### 2. Batch Operations
**Decision**: Use Firestore batches for submission  
**Rationale**: Atomicity, reduced network calls, consistency  
**Trade-off**: All-or-nothing (handled with error recovery)

### 3. Provider Pattern
**Decision**: Use ChangeNotifierProvider for state  
**Rationale**: Familiar pattern, works well with Flutter  
**Trade-off**: Less type-safe than newer solutions (Riverpod)

### 4. No Cart Persistence
**Decision**: Cart clears on logout/restart  
**Rationale**: Security (don't leak between users), simplicity  
**Trade-off**: User must recreate cart after restart

### 5. Optimistic UI Updates
**Decision**: Update UI immediately, sync to backend async  
**Rationale**: Better perceived performance, standard mobile pattern  
**Trade-off**: Must handle sync failures gracefully

---

This architecture is designed for:
✅ Simplicity and maintainability  
✅ Good user experience (fast, responsive)  
✅ Scalability (handles growth)  
✅ Testability (clear separation of concerns)  
✅ Security (Firestore rules enforced)
