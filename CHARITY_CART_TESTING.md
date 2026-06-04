# Charity Donation Cart - Testing Checklist

## Pre-Testing Setup

- [ ] Ensure Flutter environment is set up
- [ ] Run `flutter pub get` to install dependencies
- [ ] Have test accounts for:
  - [ ] At least 2 business accounts with donations
  - [ ] At least 1 charity account
- [ ] Firebase emulator or live Firebase instance ready
- [ ] Test data: At least 5 available donations from different businesses

## Core Functionality Tests

### 1. Cart Addition
- [ ] **TC-001**: Add a single donation to cart
  - Expected: Item added, "In cart" badge appears, cart count updates
- [ ] **TC-002**: Add multiple donations from same business
  - Expected: Both items in cart, grouped by business
- [ ] **TC-003**: Add donations from different businesses
  - Expected: Items grouped separately by business
- [ ] **TC-004**: Add same donation twice
  - Expected: Quantity increases instead of duplicate entry
- [ ] **TC-005**: Add donation, then remove it
  - Expected: Cart updates, button reverts to "Add to Cart"

### 2. Quantity Management
- [ ] **TC-006**: Increase quantity using [+] button
  - Expected: Quantity increases, respects maximum available
- [ ] **TC-007**: Decrease quantity using [-] button
  - Expected: Quantity decreases, minimum is 1
- [ ] **TC-008**: Try to exceed available quantity
  - Expected: [+] button disabled when at max
- [ ] **TC-009**: Decrease quantity to 0
  - Expected: Item removed from cart
- [ ] **TC-010**: Multiple quantity changes in sequence
  - Expected: Smooth updates, no UI glitches

### 3. Cart Navigation
- [ ] **TC-011**: Access cart via header notification
  - Expected: Cart screen opens with all items
- [ ] **TC-012**: Access cart via floating action button
  - Expected: Cart screen opens with all items
- [ ] **TC-013**: Navigate back from cart to home
  - Expected: Cart persists, items still there
- [ ] **TC-014**: Cart badge shows correct count
  - Expected: Number matches actual cart items
- [ ] **TC-015**: Header notification shows correct business count
  - Expected: Number matches unique businesses in cart

### 4. Cart Display
- [ ] **TC-016**: Empty cart shows empty state
  - Expected: Friendly empty message, no items
- [ ] **TC-017**: Cart groups items by business correctly
  - Expected: Each business section with its items
- [ ] **TC-018**: Business name and location displayed
  - Expected: Correct info for each business
- [ ] **TC-019**: Item details accurate (name, quantity, deadline)
  - Expected: All fields match donation data
- [ ] **TC-020**: Urgent items highlighted
  - Expected: Red text/icons for items <2 hours to deadline

### 5. Bulk Submission
- [ ] **TC-021**: Submit single item from cart
  - Expected: Request created, item removed from cart, success message
- [ ] **TC-022**: Submit multiple items from one business
  - Expected: All requests created, cart cleared, success message
- [ ] **TC-023**: Submit items from multiple businesses
  - Expected: All requests created for all businesses, cart cleared
- [ ] **TC-024**: Submit during network error
  - Expected: Error message, items remain in cart, retry option
- [ ] **TC-025**: Submit when items become unavailable
  - Expected: Error for unavailable, success for available, partial cart clear

### 6. State Persistence
- [ ] **TC-026**: Add items, navigate away, return
  - Expected: Cart still has items
- [ ] **TC-027**: Add items, minimize app, reopen
  - Expected: Cart still has items (within session)
- [ ] **TC-028**: Logout and login
  - Expected: Cart cleared on logout
- [ ] **TC-029**: Switch charity accounts
  - Expected: Cart cleared when switching users
- [ ] **TC-030**: App restart
  - Expected: Cart cleared (no persistence between sessions)

## Real-time Updates

### 7. Live Data Sync
- [ ] **TC-031**: Donation becomes unavailable while in cart
  - Expected: Submission fails with clear error
- [ ] **TC-032**: Donation quantity decreases while in cart
  - Expected: Can't submit more than available
- [ ] **TC-033**: New donations appear in feed
  - Expected: Can add to existing cart
- [ ] **TC-034**: Business accepts request
  - Expected: Status updates in main feed
- [ ] **TC-035**: Another charity requests same item
  - Expected: Submission detects unavailability

## UI/UX Tests

### 8. Visual Feedback
- [ ] **TC-036**: "Add to Cart" shows feedback
  - Expected: Snackbar appears with success message
- [ ] **TC-037**: Snackbar "View Cart" action works
  - Expected: Navigates to cart screen
- [ ] **TC-038**: Remove button shows confirmation
  - Expected: Immediate removal, no confirmation needed
- [ ] **TC-039**: Loading state during submission
  - Expected: Button shows loading spinner, disabled during submit
- [ ] **TC-040**: Error messages are clear
  - Expected: User understands what went wrong

### 9. Button States
- [ ] **TC-041**: "Add to Cart" → "Remove" toggle
  - Expected: Button text and icon change appropriately
- [ ] **TC-042**: "Request Now" works independently
  - Expected: Immediate request without cart
- [ ] **TC-043**: Disabled states are clear
  - Expected: Grayed out, non-clickable
- [ ] **TC-044**: FAB appears/disappears correctly
  - Expected: Only visible when cart has items
- [ ] **TC-045**: Header notification appears/disappears
  - Expected: Only visible when cart has items

### 10. Responsive Design
- [ ] **TC-046**: Works on small screens (iPhone SE)
  - Expected: All elements visible and usable
- [ ] **TC-047**: Works on large screens (iPad)
  - Expected: Good use of space, no stretching
- [ ] **TC-048**: Landscape orientation
  - Expected: Layout adapts appropriately
- [ ] **TC-049**: Scroll behavior in cart
  - Expected: Smooth scrolling with many items
- [ ] **TC-050**: Scroll behavior in home feed
  - Expected: FAB doesn't interfere with content

## Edge Cases

### 11. Boundary Conditions
- [ ] **TC-051**: Cart with 1 item
  - Expected: All features work normally
- [ ] **TC-052**: Cart with 10+ items
  - Expected: Performance remains good, all items submit
- [ ] **TC-053**: Cart with items from 5+ businesses
  - Expected: Proper grouping, successful submission
- [ ] **TC-054**: Quantity at maximum available
  - Expected: [+] button disabled
- [ ] **TC-055**: All donations expired/picked up
  - Expected: Can't add to cart, or submission fails gracefully

### 12. Concurrent Operations
- [ ] **TC-056**: Add to cart while donation provider is updating
  - Expected: No crashes, state consistent
- [ ] **TC-057**: Submit cart while receiving new donations
  - Expected: Only cart items affected
- [ ] **TC-058**: Multiple taps on "Add to Cart"
  - Expected: Only one addition, no duplicates
- [ ] **TC-059**: Rapid quantity changes
  - Expected: All changes processed correctly
- [ ] **TC-060**: Submit with network disconnect
  - Expected: Timeout error, clear message

## Integration Tests

### 13. Full User Flows
- [ ] **TC-061**: Complete flow: Browse → Add → Cart → Submit → View History
  - Expected: All steps work seamlessly
- [ ] **TC-062**: Mix of cart and direct requests
  - Expected: Both methods work independently
- [ ] **TC-063**: Business accepts cart request
  - Expected: Status updates visible in charity history
- [ ] **TC-064**: Business rejects cart request
  - Expected: Status updates, charity notified
- [ ] **TC-065**: Complete pickup from cart request
  - Expected: End-to-end flow completes successfully

### 14. Error Recovery
- [ ] **TC-066**: Failed submission → retry
  - Expected: Retry works without re-adding items
- [ ] **TC-067**: Partial failure → fix → resubmit remaining
  - Expected: Failed items stay in cart, can resubmit
- [ ] **TC-068**: Network error → reconnect → auto-retry
  - Expected: Graceful handling of network issues
- [ ] **TC-069**: App crash during submission
  - Expected: Items not duplicated on restart
- [ ] **TC-070**: Firestore permission error
  - Expected: Clear error message, graceful degradation

## Performance Tests

### 15. Load & Responsiveness
- [ ] **TC-071**: Cart with 20 items
  - Expected: Fast rendering, smooth scrolling
- [ ] **TC-072**: 50+ donations in main feed
  - Expected: Efficient lazy loading
- [ ] **TC-073**: Rapid add/remove operations
  - Expected: No lag, immediate feedback
- [ ] **TC-074**: Batch submission of 15 items
  - Expected: Completes within 5 seconds
- [ ] **TC-075**: Memory usage with full cart
  - Expected: No memory leaks or excessive usage

## Accessibility Tests

### 16. Accessibility Features
- [ ] **TC-076**: Screen reader announces cart changes
  - Expected: Updates announced clearly
- [ ] **TC-077**: All buttons have semantic labels
  - Expected: Screen reader can identify all actions
- [ ] **TC-078**: Touch targets meet minimum size
  - Expected: 48x48dp minimum for all tappable areas
- [ ] **TC-079**: Color contrast meets standards
  - Expected: WCAG AA compliance
- [ ] **TC-080**: Keyboard navigation (web/desktop)
  - Expected: Can navigate and use all features

## Security & Validation

### 17. Data Integrity
- [ ] **TC-081**: Can't request more than available
  - Expected: Validation prevents over-requesting
- [ ] **TC-082**: Can't submit someone else's donations
  - Expected: Firestore rules prevent unauthorized access
- [ ] **TC-083**: Charity ID matches current user
  - Expected: Server-side validation ensures correct charity
- [ ] **TC-084**: Timestamps are accurate
  - Expected: Server timestamps used, not client
- [ ] **TC-085**: Concurrent requests don't duplicate
  - Expected: Firestore transactions prevent race conditions

## Regression Tests

### 18. Existing Functionality Intact
- [ ] **TC-086**: "Request Now" still works without cart
  - Expected: Direct request flow unchanged
- [ ] **TC-087**: Donation history displays correctly
  - Expected: All requests (cart and direct) appear
- [ ] **TC-088**: Business donation management unchanged
  - Expected: Business sees and responds to all requests
- [ ] **TC-089**: Filters still work in main feed
  - Expected: Pending, Accepted, etc. filters functional
- [ ] **TC-090**: Completed donations tracked correctly
  - Expected: Analytics and history accurate

## Documentation Tests

### 19. Code Quality
- [ ] **TC-091**: No linter errors
  - Expected: `flutter analyze` passes
- [ ] **TC-092**: No runtime warnings in console
  - Expected: Clean logs during operation
- [ ] **TC-093**: Code comments are clear
  - Expected: Complex logic is documented
- [ ] **TC-094**: Type safety maintained
  - Expected: No implicit dynamic types
- [ ] **TC-095**: Null safety handled correctly
  - Expected: No null pointer exceptions

### 20. User Documentation
- [ ] **TC-096**: README updated with cart feature
  - Expected: Users know how to use cart
- [ ] **TC-097**: UI guide matches actual UI
  - Expected: Documentation reflects implementation
- [ ] **TC-098**: Error messages are user-friendly
  - Expected: Non-technical users understand errors
- [ ] **TC-099**: Help text available if needed
  - Expected: Users can find guidance
- [ ] **TC-100**: Release notes prepared
  - Expected: Clear description of new feature

---

## Test Execution Notes

### Priority Levels
- **P0 (Critical)**: TC-001 to TC-025, TC-061 to TC-065, TC-081 to TC-085
- **P1 (High)**: TC-026 to TC-050, TC-066 to TC-070
- **P2 (Medium)**: TC-051 to TC-060, TC-071 to TC-080
- **P3 (Low)**: TC-086 to TC-100

### Test Environment
- **Local**: Use Firebase emulator
- **Staging**: Use staging Firebase project
- **Production**: Limited smoke tests only

### Pass Criteria
- **P0**: 100% must pass
- **P1**: 95% must pass
- **P2**: 90% must pass
- **P3**: 85% must pass

### Bug Reporting
- Record test case ID
- Include screenshots/videos
- Note device and OS version
- Describe expected vs actual behavior
- Include steps to reproduce

---

**Testing Complete Date**: ___________
**Tester Name**: ___________
**Overall Pass Rate**: ___________
