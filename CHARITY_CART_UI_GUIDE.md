# Charity Donation Cart - UI Flow Guide

## Visual Overview of New Features

### 1. Charity Home Screen - Updated

```
┌─────────────────────────────────────────────────┐
│  [←]  Charity Home                              │
├─────────────────────────────────────────────────┤
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │ Hello, [Organization Name]!               │ │
│  │ Wednesday, Apr 29                         │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  ┌───────────────────────────────────────────┐ │ ← NEW CART NOTIFICATION
│  │ [🛒] You have 3 items in cart             │ │
│  │     From 2 businesses                   → │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  ┌──────────┐  ┌──────────┐                   │
│  │ Active   │  │ Completed│                   │
│  │ 5        │  │ 12       │                   │
│  └──────────┘  └──────────┘                   │
│                                                 │
│  Donations (25)                                │
│  [All] [Pending] [Accepted] [Ready for Pickup] │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │ Fresh Vegetables                          │ │
│  │ Available                                 │ │
│  │ ────────────────────────────────────────  │ │
│  │ 🏪 Green Grocer · 10 items               │ │
│  │ 📍 Downtown                               │ │
│  │ ────────────────────────────────────────  │ │
│  │ ┌─────────────┐  ┌─────────────┐         │ │ ← NEW BUTTON LAYOUT
│  │ │ In cart     │  │             │         │ │
│  │ └─────────────┘  │             │         │ │
│  │ [🛒 Remove]      [Request Now]          │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │ Bread & Pastries                          │ │
│  │ Available                                 │ │
│  │ ────────────────────────────────────────  │ │
│  │ 🏪 Corner Bakery · 5 items               │ │
│  │ 📍 Westside                               │ │
│  │ ────────────────────────────────────────  │ │
│  │ [➕ Add to Cart]   [Request Now]         │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│                            [🛒 Cart (3)]        │ ← NEW FAB
└─────────────────────────────────────────────────┘
```

### 2. Donation Cart Screen - NEW

```
┌─────────────────────────────────────────────────┐
│  [←]  Donation Cart                             │
├─────────────────────────────────────────────────┤
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │ ℹ️ Cart Summary                            │ │
│  │ ────────────────────────────────────────  │ │
│  │ Businesses:           2                   │ │
│  │ Total Items:          8                   │ │
│  │ Donation Requests:    3                   │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  Items by Business                             │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │ 🏪 Green Grocer                            │ │
│  │    Downtown                                │ │
│  │ ────────────────────────────────────────  │ │
│  │ Fresh Vegetables                     [🗑]  │ │
│  │ Available: 10                              │ │
│  │                      [-] 3 [+]            │ │
│  │ ────────────────────────────────────────  │ │
│  │ Canned Goods                         [🗑]  │ │
│  │ Available: 15                              │ │
│  │                      [-] 5 [+]            │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │ 🏪 Corner Bakery                           │ │
│  │    Westside                                │ │
│  │ ────────────────────────────────────────  │ │
│  │ Bread & Pastries                     [🗑]  │ │
│  │ ⏰ Pickup within 1 hour (URGENT)           │ │
│  │ Available: 5                               │ │
│  │                      [-] 2 [+]            │ │
│  └───────────────────────────────────────────┘ │
│                                                 │
│  ┌───────────────────────────────────────────┐ │
│  │    [Submit All Requests (3)]              │ │
│  └───────────────────────────────────────────┘ │
└─────────────────────────────────────────────────┘
```

### 3. Success Flow

```
┌─────────────────────────────────────────────────┐
│                                                 │
│              ✅ All pickup requests             │
│                 submitted!                      │
│                                                 │
│     Your requests have been sent to:            │
│     • Green Grocer (2 items)                    │
│     • Corner Bakery (1 item)                    │
│                                                 │
│     Businesses will review your requests        │
│     and respond soon.                           │
│                                                 │
│              [View My Requests]                 │
│                                                 │
└─────────────────────────────────────────────────┘
```

## User Interactions

### Adding to Cart
1. **Tap "Add to Cart"** on any available donation
2. Item is added with quantity 1
3. Visual feedback: 
   - Green checkmark animation
   - "Added to cart" snackbar with "View Cart" action
   - Cart badge updates in header and FAB
   - Button changes to "Remove"
   - "In cart" badge appears

### Viewing Cart
**Access via:**
- Tap cart notification in header
- Tap floating action button (FAB) at bottom right

### Managing Cart Items
1. **Adjust Quantity**: Use [-] and [+] buttons
   - Minimum: 1 item
   - Maximum: Available quantity
   - Real-time validation

2. **Remove Item**: Tap trash icon (🗑)
   - Immediate removal
   - Cart updates automatically

3. **View by Business**: Items grouped by source
   - Business name and location shown
   - All items from same business together

### Submitting Requests
1. **Review cart** - Check all items and quantities
2. **Tap "Submit All Requests"**
3. **Wait for validation** - System checks availability
4. **Receive confirmation** - Success or error messages
5. **Return to home** - Cart cleared on success

## Color Coding

- **Green (#519A66)**: Primary actions, success states
- **Red (#EF4444)**: Urgent items, remove actions, errors
- **Orange (#D97706)**: Pending status
- **Blue (#2563EB)**: Ready for pickup, completed
- **Gray (#6B7280)**: Secondary text, disabled states

## Icons Used

- 🛒 `shopping_cart` - Cart functionality
- ➕ `add_shopping_cart` - Add to cart
- 🗑 `delete_outline` - Remove item
- ✅ `check_circle` - Success confirmation
- ⏰ `schedule_outlined` - Pickup timing
- 🏪 `storefront` - Business identifier
- 📍 `location_on_outlined` - Location
- ℹ️ `info_outline` - Information

## Responsive Behavior

### Cart Badge on FAB
- Hidden when cart is empty
- Shows count (1-99)
- Red background for visibility
- Animates on count change

### Header Cart Notification
- Only appears when cart has items
- Shows item count and business count
- Tappable to navigate to cart
- Collapses gracefully on scroll

### Quantity Selectors
- Buttons disable at limits
- Gray out when at min/max
- Haptic feedback on tap (mobile)
- Immediate state update

## Accessibility Features

1. **Screen Reader Support**
   - All buttons have descriptive labels
   - Cart count announced on change
   - Status updates announced

2. **Touch Targets**
   - Minimum 48x48 dp tap areas
   - Adequate spacing between elements
   - Large, easy-to-tap buttons

3. **Visual Clarity**
   - High contrast text
   - Clear status indicators
   - Consistent color meanings
   - Readable font sizes

## Empty States

### Empty Cart
```
┌─────────────────────────────────────────────────┐
│  [←]  Donation Cart                             │
├─────────────────────────────────────────────────┤
│                                                 │
│                                                 │
│                   🛒                            │
│                                                 │
│             Your cart is empty                  │
│                                                 │
│      Add donations from available listings      │
│                                                 │
│                                                 │
└─────────────────────────────────────────────────┘
```

### No Available Donations
```
┌─────────────────────────────────────────────────┐
│               ❤️ No donations yet                │
│                                                 │
│   Donations from businesses will appear         │
│   here in real time.                            │
│                                                 │
└─────────────────────────────────────────────────┘
```

## Error Handling

### Partial Success
```
┌─────────────────────────────────────────────────┐
│  ⚠️ Some items could not be requested:          │
│                                                 │
│  • Fresh Vegetables (no longer available)       │
│  • Bread (error)                                │
│                                                 │
│  Successfully requested:                        │
│  • Canned Goods from Green Grocer               │
│                                                 │
│               [OK]                              │
└─────────────────────────────────────────────────┘
```

### Network Error
```
┌─────────────────────────────────────────────────┐
│  ❌ Failed to submit requests                    │
│                                                 │
│  Please check your internet connection          │
│  and try again.                                 │
│                                                 │
│          [Retry]    [Cancel]                    │
└─────────────────────────────────────────────────┘
```

## Animation Timings

- Button press: 150ms
- Snackbar slide: 200ms
- Badge update: 300ms
- Cart count change: 400ms
- Page transition: 300ms
- Loading indicator: Continuous

---

This UI flow provides an intuitive, modern shopping experience adapted for charity donation collection, making it easy for charities to efficiently gather donations from multiple businesses.
