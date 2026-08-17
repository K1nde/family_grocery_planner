# Project Context

## Product
Family grocery planning app.

## Core idea
Families plan specific grocery items together across multiple stores, estimate the total budget, and save time in the store.

## Target market
United States.

## Primary stores for early versions
Walmart and Kroger.

## MVP scope
- Email/password auth
- Family creation
- Invite code
- One shared shopping list per family
- Add/edit/delete items
- Store assignment: Walmart/Kroger/Other
- Estimated price per item
- Budget summary by store and total
- Real-time sync via Firebase

## Non-goals for MVP
- Retailer scraping
- Live inventory
- Exact store availability
- Coupons
- Delivery integration
- Price history
- Advanced analytics

## Tech stack
- Flutter
- Firebase Auth
- Cloud Firestore
- Riverpod
- go_router

## Main data entities
- UserProfile
- Family
- ShoppingList
- ShoppingItem

## Main screens
- Auth
- Family setup
- Shopping list
- Add/edit item
- Settings

## Constraints
- Solo developer
- Must be simple and maintainable
- Avoid overengineering