# Bilmarra (بالمرّة) — Specification

Source: Bilmarra_Claude_Code_Full_Prompt_v2.docx, Part 5 (owner upload, 14 Dec 2026).
Read only the sections for the current phase (section 29, phase map).
Changing a business rule here needs the owner's approval (see CLAUDE.md).

## Business model

No money moves through the app. The customer and the traveler agree the item price, the service fee, and how and when to pay, between themselves (in the app chat or by phone). The platform takes no fee at launch. The main goal at launch is growth: gather users and get known. Any future fee needs a new owner decision.

## Project header

**PROJECT NAME:**

بالمرّة \| Bilmarra

**PROJECT TYPE:**

Professional cross-platform mobile application

**TECHNOLOGY:**

Flutter, Dart, Firebase

**TARGET PLATFORMS:**

Android and iOS

**INITIAL MARKET:**

Qatar

**LANGUAGES:**

Arabic and English

**DEFAULT CURRENCY:**

QAR

## 1. APPLICATION CONCEPT

The application connects people who are already planning to visit certain locations with other people who want something brought from those locations.

Examples:

- Someone going to a shopping mall.

- Someone visiting a supermarket.

- Someone traveling internationally.

- Someone going to a coffee shop.

- Someone visiting a restaurant.

- Someone going to a cinema.

- Someone visiting a pharmacy.

- Someone going to an electronics store.

- Someone visiting a specific neighborhood.

- Someone traveling between cities.

The traveler publishes their planned destination. Other users can discover the trip and request items from that location. The traveler can accept requests and earn money by purchasing and bringing those items. The customer pays the traveler directly, outside the app. The platform takes no fee at launch.

**IMPORTANT: This is not a conventional delivery company. The application should focus on people who are already going somewhere.**

The main value proposition is: "Going somewhere? Earn money by bringing something for someone else."

Arabic: "رايح مكان؟ جيبها بالمرّة واكسب فلوس"

## 2. APPLICATION BRANDING

Application name: Arabic: بالمرّة; English: Bilmarra (Gulf Arabic for "while you're at it").

Create a premium, modern, friendly application.

Design inspiration: Uber, Airbnb, Careem, Talabat. Do not copy their copyrighted assets or interfaces. Create an original visual identity.

Suggested colors: Primary \#16A085; Secondary \#173B45; Accent \#FFB84D; Background \#F7F9FA; White \#FFFFFF.

Design principles:

- Modern Material 3

- Clean interface

- Rounded cards

- Beautiful typography

- Smooth animations

- Professional icons

- Clear navigation

- Accessible buttons

- Responsive layouts

- Dark mode support

- Arabic RTL support

- English LTR support

Create an original application logo concept. The logo should communicate travel, carrying items, connection between people, and convenience. Use Arabic-friendly fonts. Support dynamic text scaling.

## 3. APPLICATION ARCHITECTURE

Use Flutter with clean, modular architecture.

Recommended technologies:

Frontend: Flutter, Dart, Riverpod, GoRouter.

Backend: Firebase Authentication, Cloud Firestore, Firebase Cloud Functions, Firebase Cloud Storage, Firebase Cloud Messaging, Firebase App Check.

Other integrations: Google Maps, geolocation, push notifications, analytics, crash reporting.

Concrete choices: Cloud Functions in TypeScript (2nd gen). Analytics with Firebase Analytics. Crash reporting with Firebase Crashlytics. Localization with flutter_localizations and gen-l10n (ARB files for ar and en).

Use maintained packages compatible with the selected Flutter version. Follow clean architecture principles.

Check current package versions on pub.dev and npm at setup time. Record them in docs/adr/. Do not change a major version without a new ADR.

Environments: dev, staging, and prod as separate Firebase projects, with matching Flutter flavors. All development and automated tests run against the Firebase Local Emulator Suite. The emulator needs no paid plan.

Region: Proposed me-central1 (Doha) for Firestore and Cloud Functions. A Firestore location cannot be changed after the database is created, so the owner confirms it first.

Organize code into:

> lib/
>
> core/
>
> config/
>
> routing/
>
> theme/
>
> localization/
>
> shared/
>
> features/
>
> authentication/
>
> onboarding/
>
> home/
>
> trips/
>
> requests/
>
> chat/
>
> notifications/
>
> reviews/
>
> profile/
>
> verification/
>
> admin/
>
> functions/ (Cloud Functions, TypeScript)
>
> docs/ (SPEC, PROGRESS, ADRs, data model)

Removed from the tree: payments/ and wallet/ (no payments in the app).

Separate presentation, application logic, domain models, data repositories, and external services. Use dependency injection where appropriate. Avoid unnecessary complexity.

## 4. USER ROLES

**ROLE 1: CUSTOMER**

A customer can register, browse trips, search destinations, request items, agree service fees, chat with travelers, track order progress, confirm delivery, rate travelers, and report problems.

**ROLE 2: TRAVELER**

A traveler can register, complete identity verification, publish trips, set destinations, set availability, receive requests, accept or reject requests, propose service fees, chat with customers, update order status, upload purchase receipts, confirm handovers, view completed orders, and review customers.

**IMPORTANT: One account can act as both customer and traveler. Users should switch roles without creating another account.**

**ROLE 3: ADMINISTRATOR**

Administrators can manage users, review verification requests, monitor trips and orders, review disputes, manage prohibited items, suspend fraudulent accounts, and view analytics.

Create a separate protected admin interface. Administrative permissions must be enforced on the backend.

Store roles as Firebase Auth custom claims. Only a backend function or an owner-run admin script can set the admin claim. Switching between customer and traveler is a view mode in the app, not a security role.

## 5. USER REGISTRATION

Implement authentication using Firebase.

Support email registration, email verification, phone authentication, Google sign-in, Apple sign-in where supported, password recovery, secure logout, and account deletion.

Collect full name, email, phone number, profile picture, preferred language, country, and city. Optional: short biography.

Require users to accept Terms of Service, Privacy Policy, and Community Guidelines. Use a minimum age of 18. Do not expose private contact information to other users by default.

Store the date and version of each accepted policy. Collect an 18+ confirmation at sign-up; Level 2 identity verification confirms age for travelers.

Phone sign-in sends paid SMS messages. In development, use the Auth emulator and test phone numbers. Enable real SMS only after owner approval.

iOS: if Google sign-in is offered, check the current App Store Review Guideline 4.8 (login services) and add Sign in with Apple when it applies. The App Store also requires in-app account deletion.

## 6. USER VERIFICATION

Create a verification system for travelers.

**LEVEL 1: Email and phone verified.**

**LEVEL 2: Identity verified through an approved identity verification provider.**

**LEVEL 3: Trusted traveler based on successful deliveries and account standing.**

Display appropriate verification badges. Identity documents must not be publicly accessible. Do not store sensitive identity documents unless absolutely necessary. Prefer a regulated third-party verification provider. Never use an AI-generated identity score as the sole basis for approving or rejecting a user.

## 7. HOME SCREEN

Create a beautiful, interactive home screen.

Top section: application logo, current city, notification icon, profile avatar.

Welcome message: Arabic "وين رايح اليوم؟"; English "Where are you going today?"

Search bar: "Search places, malls, shops, or destinations"

Main categories: Shopping Malls; Coffee Shops; Restaurants; Supermarkets; Electronics; Pharmacies; Cinema; Travel; Other Places.

Sections: Trips Near You; Happening Today; Popular Destinations; International Travelers; Recently Posted Trips.

Trip cards should show traveler name, profile picture, rating, verification badge, destination, departure time, expected return time, approximate distance, available request capacity, suggested service fee, and number of accepted requests.

Include list view, map view, filters, sorting, pull-to-refresh, and pagination.

## 8. POST A TRIP

Create a prominent button: Arabic "أنا رايح"; English "I'm Going".

When clicked, open a trip creation wizard.

**STEP 1: Choose destination. Examples: Doha Festival City, Villaggio Mall, Place Vendome, City Center Doha, Mall of Qatar, Starbucks, Carrefour, Lulu Hypermarket, Hamad International Airport. Allow searching Google Places.**

**STEP 2: Choose trip category.**

**STEP 3: Choose departure date and time.**

**STEP 4: Choose expected return time.**

**STEP 5: Select approximate starting area.**

**STEP 6: Choose delivery method: Meet at a public location; Deliver to customer; Arrange pickup.**

**STEP 7: Specify request capacity. Examples: Small items only; Maximum 3 requests; Maximum 5 kg; No fragile items.**

**STEP 8: Set minimum acceptable service fee.**

**STEP 9: Add optional notes.**

**STEP 10: Publish trip.**

TRIP STATUS: Draft; Published; Active; Completed; Cancelled; Expired.

Automatically expire trips after their scheduled availability window. Prevent users from accepting requests after trip expiration. Allow editing trips before commitments are accepted. Protect existing commitments from unilateral changes.

Run trip expiry as a scheduled Cloud Function, not on the device. Google Places and Google Maps need restricted API keys (Android, iOS, and web keys locked to the app). Paid usage needs owner approval.

## 9. TRIP DISCOVERY

Users should discover trips through destination search, category search, city search, nearby locations, date filters, time filters, traveler ratings, verification status, and service fee range.

Example: A user searches "Villaggio Mall". The application displays people planning to visit Villaggio Mall.

Each trip should have a detailed page with destination, approximate starting area, departure time, expected return time, traveler profile, rating, verification badge, available capacity, delivery options, service fee expectations, and request button.

Never display the traveler's live location publicly.

## 10. REQUEST AN ITEM

Create a complete request workflow. Customer selects a trip and clicks Arabic "اطلب منه يجيبلك" or English "Ask Them to Bring It".

Request form: item name; description; quantity; estimated item price; optional item image; optional product URL; preferred brand; alternative product allowed?; maximum purchase budget; suggested service fee; delivery preference; special instructions.

Example: Starbucks Coffee; quantity 2; estimated purchase price QAR 40; service fee QAR 15; total QAR 55.

The traveler can accept, reject, propose a different service fee, or ask questions. The customer must approve the final quote.

The app does not handle payment. Before the traveler buys anything, the two users agree how and when the customer pays (in chat or by phone). Show a short safety reminder on this step.

## 11. NEGOTIATION SYSTEM

Allow negotiation of the service fee.

Example: Customer offers QAR 10; traveler counters QAR 15; customer accepts QAR 15.

Both parties must explicitly approve the final amount. Once accepted, record the agreed fee and create an order. The agreed fee is information only; the app moves no money. Negotiation history must be stored. Prevent unauthorized price changes.

Each offer has an expiry time. An expired offer cannot be accepted.

## 12. PAYMENT AND COMMISSION SYSTEM

Removed by owner decision. The app has no payments: no payment provider, checkout, card entry, refunds, payouts, or commission. Customers pay travelers directly, outside the app. The platform takes no fee at launch. Terms of Service must state that payment is a private arrangement between users and that the platform is not a party to it.

## 13. ORDER MANAGEMENT

Order lifecycle:

1\. Request Submitted

2\. Traveler Reviewing

3\. Negotiating

4\. Quote Accepted

5\. Traveler Accepted

6\. Shopping

7\. Item Purchased

8\. Ready for Handover

9\. Delivered

10\. Customer Confirmed

11\. Completed

Removed: Payment Authorized, Payout Eligible, Paid Out, Refunded.

Additional statuses: Cancelled; Rejected; Expired; Disputed.

Use a controlled backend state machine. Validate every transition. Prevent duplicate completion events. Do not allow a customer or traveler to directly modify status fields.

Before coding this, write docs/order-state-machine.md: a table of every allowed move (from, to, who can trigger it, condition, side effects). Include time limits for each waiting status, for example: traveler does not confirm after the quote is accepted, or customer does not confirm delivery. Time-limit values are an owner decision. Generate the transition tests from this table.

## 14. REAL-TIME CHAT

Implement private in-app messaging.

Features: text messages, product images, purchase receipt images, message timestamps, read receipts, unread message count, push notifications, block user, report conversation.

Chat should be associated with a specific request or order. Prevent unauthorized users from accessing conversations. Do not reveal private phone numbers unless their owner chooses to share them (below). Include abuse reporting and moderation.

A user may choose to share their own phone number with the other user of an order (a "Share my number" button), so they can agree on payment by phone. It is never shared automatically.

## 15. DELIVERY CONFIRMATION

Create a secure handover process. When the traveler arrives, generate a one-time delivery code. The customer provides the code during physical handover. The traveler enters the code. The backend validates it. Mark the order delivered. Notify the customer. Allow customer confirmation.

Add a dispute window before an order is marked Completed. Never rely only on a client-side button to complete an order. Provide an alternative support workflow if the code cannot be used.

Store only a hash of the delivery code. The code expires and allows a limited number of attempts.

## 16. TRAVELER WALLET

Removed: no money in the app. Travelers see their completed orders and reviews in their profile instead.

## 17. REVIEWS AND RATINGS

Implement two-way reviews. Customer rates traveler; traveler rates customer.

Rating categories: Communication; Reliability; Timeliness; Overall experience.

Use 1 to 5 stars. Allow written feedback. Only verified completed transactions can receive reviews. Prevent duplicate reviews. Provide a reporting and moderation system.

## 18. NOTIFICATIONS

Use Firebase Cloud Messaging.

Notification events: New request; New message; Request accepted; Request rejected; New counteroffer; Trip starting; Item purchased; Traveler arriving; Delivery completed; New review; Dispute update.

Support Arabic and English notifications. Allow notification preferences.

## 19. MAPS AND LOCATION

Integrate Google Maps.

Features: Destination selection; Nearby trips; Location search; Distance estimation; Map markers; Meeting point selection.

Location privacy: Do not continuously track users by default. Request location permission only when needed. Use approximate location for public trip discovery. Reveal exact meeting locations only to authorized participants. Allow users to disable location access.

## 20. INTERNATIONAL TRAVEL

Support international trips as a future-ready feature, but do not enable cross-border purchases by default.

Example: Traveler Doha to Dubai; customer requests an item from Dubai.

Include origin country, destination country, travel date, return date, item restrictions, customs warnings, maximum item value.

Do not automatically calculate customs duties without reliable jurisdiction-specific rules. Prohibit undeclared, illegal, or restricted cross-border deliveries. Require legal review before enabling international fulfillment.

## 21. SAFETY AND TRUST

Implement strong marketplace protections.

Features: Verified traveler badges; Report user; Block user; Fraud detection signals; Suspicious activity monitoring; Account suspension; Dispute management; Transaction audit logs; Rate limiting.

Prohibited categories: Illegal drugs; Weapons; Counterfeit goods; Stolen property; Hazardous materials; Items prohibited by local law.

Restricted categories: Prescription medications; Alcohol; Tobacco; Age-restricted products; High-value goods; Perishable goods; International shipments.

Disable restricted categories until applicable licensing and safety requirements have been reviewed. Recommend public meeting locations. Never encourage users to enter private homes or unsafe locations.

Remind users that the app does not handle payments, and show simple safe-payment tips (agree before buying, keep receipts, meet in public).

## 22. ADDITIONAL FEATURES

**FEATURE A: Favorite Travelers. Customers can follow trusted travelers.**

**FEATURE B: Favorite Destinations. Users can save locations.**

**FEATURE C: Trip Alerts. Notify users when someone publishes a trip to a favorite destination.**

**FEATURE D: Repeat Requests. Customers can reorder previously requested items.**

**FEATURE E: Multiple Requests Per Trip. Travelers can accept multiple requests within their declared capacity.**

**FEATURE F: Traveler Availability. Show whether the traveler is still accepting requests.**

**FEATURE G: Smart Recommendations. Recommend relevant trips using favorite destinations, approximate location, previous searches, and preferred categories. Start with simple rule-based recommendations.**

**FEATURE H: Referral Program. Create a configurable referral system. Do not issue real monetary rewards until promotion rules are approved.**

**FEATURE I:** Removed: no payments, so no promotional codes.

**FEATURE J: Saved Addresses. Allow users to securely save preferred delivery locations.**

**FEATURE K: Help Center. Create FAQs and support requests.**

## 23. DATABASE DESIGN

Design a scalable Firestore database.

Suggested collections:

users

user_private

traveler_verifications

trips

trip_requests

orders

order_events

conversations

messages

reviews

notifications

disputes

reports

favorites

saved_locations

app_settings

admin_audit_logs

For each collection define schema, required fields, relationships, indexes, security rules, data validation, timestamps, and ownership restrictions.

Use server-generated timestamps. Implement pagination. Use transactions for critical operations. Create Firestore security rules, Storage security rules, and automated security tests.

Keep the schema in docs/data-model.md. Start it in Phase 1 and extend it in the phase that adds each collection. Keep composite indexes in firestore.indexes.json. Test security rules in the emulator with

@firebase/rules-unit-testing.

## 24. ADMIN DASHBOARD

Build a protected administrative interface. Prefer Flutter Web for the initial dashboard if it keeps the technology stack simple.

Dashboard sections: Overview; Users; Trips; Requests; Orders; Disputes; Reports; Settings.

Overview metrics: Total registered users; Active travelers; Published trips; Completed orders; Open disputes. Growth: new users per day and week, and how many invited users joined.

Support filtering by date. Record all administrative changes. Never expose admin controls to ordinary users.

Hosting the dashboard (for example Firebase Hosting) is a deploy step and needs owner approval.

## 25. APPLICATION NAVIGATION

Use bottom navigation.

Tabs: HOME; TRIPS; POST TRIP; ORDERS; PROFILE.

Arabic labels: الرئيسية; الرحلات; أضف رحلة; طلباتي; حسابي.

Create the following screens:

1\. Splash Screen

2\. Language Selection

3\. Welcome Screen

4\. Login

5\. Registration

6\. Verification

7\. Home

8\. Search

9\. Search Results

10\. Trip Details

11\. Create Trip

12\. Edit Trip

13\. My Trips

14\. Create Request

15\. Request Details

16\. Negotiation

17\. Chat

18\. Order Tracking

19\. Delivery Confirmation

20\. Reviews

21\. Notifications

22\. Favorites

23\. Profile

24\. Edit Profile

25\. Settings

26\. Help Center

27\. Report Problem

28\. Dispute Details

Removed: Checkout, Earnings, Transaction History.

Every screen must include loading states, empty states, error handling, form validation, accessible navigation, Arabic translations, and English translations.

## 26. USER EXPERIENCE

The application must be easy enough for nontechnical users.

Main customer journey:

Open App → Search Destination → Find Traveler → View Trip → Request Item → Negotiate Fee → Chat (agree payment) → Receive Item → Pay the traveler directly → Confirm Delivery → Leave Review.

Main traveler journey:

Open App → Post Destination → Receive Request → Review Item → Agree on Fee → Confirm Acceptance → Purchase Item → Arrange Handover → Deliver Item → Earn Money (paid directly by the customer).

Optimize these journeys. Avoid unnecessary screens. Use clear progress indicators.

## 27. APPLICATION SECURITY

Follow mobile application security best practices.

Requirements: Secure authentication; Firebase security rules; Backend authorization; Input validation; Secure secret management; Abuse prevention; App Check; Rate limiting; Audit logging; Account deletion workflow; Privacy controls.

Never store API secrets in Flutter code. Never trust client-provided user roles or order status. Never expose private identity documents. Use least-privilege access. Follow OWASP mobile security guidance.

Use the App Check debug provider in development only.

## 28. TESTING

Create automated tests.

Unit tests: Trip validation; Request validation; Fee offer validation; Order status transitions.

Widget tests: Login; Registration; Home; Trip creation; Request creation; Order tracking.

Integration tests: Registration to login; Traveler publishes trip; Customer creates request; Traveler accepts request; Customer approves quote; Order fulfillment; Delivery confirmation.

Security tests: Unauthorized data access; Unauthorized order modifications; Cross-user conversation access; Invalid state transitions; Phone number never visible unless its owner shared it.

Backend tests: Cloud Functions unit tests, and security rules tests, run in the Firebase Emulator Suite. RTL check: key screens tested in Arabic and English.

Run: flutter analyze; flutter test. Fix errors before declaring completion. Also run the formatter, the functions tests, and the emulator rules tests listed in CLAUDE.md.

## 29. DEVELOPMENT PHASES

**PHASE 1: Project setup and architecture. Create Flutter project. Configure routing, themes, localization, and dependencies.**

**PHASE 2: Authentication and onboarding.**

**PHASE 3: Home screen and trip discovery.**

**PHASE 4: Trip publishing and management.**

**PHASE 5: Item requests and negotiation.**

**PHASE 6: Real-time chat.**

**PHASE 7: Order management and tracking.**

**PHASE 8: Ratings, reviews, and notifications.**

**PHASE 9: Admin dashboard.**

**PHASE 10: Security, testing, and optimization.**

**PHASE 11: Production configuration and deployment documentation.**

Removed: the old Phase 8 (payments) and Phase 9 (earnings and payouts).

Complete each phase with working code. After each phase: summarize completed work; list files created or modified; run available tests; report failures; explain required external configuration; identify remaining work. Do not mark incomplete features as complete.

**Phase map.** Each phase reads only the sections it needs. Sections 20 and 22, Levels 2–3 of section 6, and meeting points (19) had no phase before; they are now placed below. Phase 0 is new: an environment check before any code.

| **Phase**                              | **Spec sections**                                     | **Done when (exit check)**                                                                                                                                                         |
|----------------------------------------|-------------------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------|
| **0 Environment check**                | 32 (step 1)                                           | Tool versions reported; missing tools listed; nothing installed without approval.                                                                                                  |
| **1 Setup and first milestone**        | 2, 3, 25, 26; 32 (steps 2–10); data model draft (23)  | App runs on the Android emulator; Arabic/English switch with RTL/LTR; light and dark themes; splash, onboarding, home, trip cards and trip wizard show sample data; analyze clean. |
| **2 Authentication and onboarding**    | 5, 6 (Level 1), 4 (roles); 22-J                       | Sign up, sign in, sign out, delete account work in the Auth emulator; rules tests for users and user_private pass.                                                                 |
| **3 Home and trip discovery**          | 7, 9, 19 (discovery); 22-A, B, F, G                   | List and map views, filters, search, pagination on sample data; no exact location shown publicly.                                                                                  |
| **4 Trip publishing**                  | 8; 20 (data fields only, feature off)                 | Wizard publishes a trip; status rules and scheduled expiry tested.                                                                                                                 |
| **5 Requests and negotiation**         | 10, 11, 12 (Terms note); 22-D, E                      | Agreed fee recorded only after both sides approve; offer history stored; capacity limit enforced; no payment screens.                                                              |
| **6 Real-time chat**                   | 14                                                    | Only order participants can read a conversation (rules test); report and block work; phone shared only by its owner.                                                               |
| **7 Orders and delivery**              | 13, 15, 19 (meeting point)                            | State machine table approved; every allowed and blocked move tested; delivery code checked on the backend.                                                                         |
| **8 Reviews and notifications**        | 17, 18; 22-C, H (no money rewards); 6 (Level 3)       | One review per completed order; ar/en notifications sent from the backend; trusted-traveler level computed on the backend.                                                         |
| **9 Admin dashboard**                  | 24, 21 (moderation), 22-K; 6 (Level 2, mock provider) | Admin claim required; every admin change logged; a normal user is blocked (test).                                                                                                  |
| **10 Security, testing, optimization** | 21, 27, 28                                            | All test groups in section 28 pass; security review findings fixed or listed.                                                                                                      |
| **11 Production setup and docs**       | 30                                                    | All deliverables present; deploy steps written; nothing deployed without owner approval.                                                                                           |

## 30. DELIVERABLES

Produce:

1\. Complete Flutter source code.

2\. Android project configuration.

3\. iOS project configuration.

4\. Firebase backend configuration.

5\. Cloud Functions source code.

6\. Firestore database schemas.

7\. Firestore security rules.

8\. Firestore indexes.

9\. Storage security rules.

10\. Automated tests.

11\. Admin dashboard.

12\. README documentation.

13\. Environment configuration template.

14\. Firebase setup instructions.

15\. Android build instructions.

16\. iOS build instructions.

17\. Deployment checklist.

18\. CLAUDE.md (project rules for Claude Code).

19\. docs/PROGRESS.md (phase status, kept current).

20\. docs/adr/ (architecture decision records).

21\. docs/data-model.md and docs/order-state-machine.md.

Removed: Payment integration guide.

The project should be maintainable and ready for further development. Do not fabricate successful builds, tests, or deployment results.

## 31. IMPORTANT DEVELOPMENT INSTRUCTIONS

Moved to CLAUDE.md (Build rules, Golden rules, Stop and ask the owner). Nothing was removed.

## 32. START NOW

Start by:

1\. Checking the available development environment.

2\. Creating the Flutter project named: bilmarra.

3\. Setting up the application architecture.

4\. Creating the complete navigation structure.

5\. Implementing the application theme.

6\. Configuring Arabic and English localization.

7\. Creating the splash and onboarding screens.

8\. Creating the main home screen.

9\. Creating reusable trip cards.

10\. Creating the trip publishing interface.

Use realistic sample data for the initial UI while the backend is being configured. After implementing these components, run all available checks and tests. Show me what was actually implemented. Explain how to launch the application in an Android emulator. Then continue through the development phases.

The final objective is a professional, secure, bilingual mobile marketplace that can be prepared for release on Google Play and the Apple App Store.

In Claude Code, this section runs as the kickoff prompt (Part 4A): Phase 0 and Phase 1.

## Implementation notes

- Start with Qatar-based local errands; leave international fulfillment disabled pending legal review.

- No payments in the app at launch (owner decision).

- Firebase is a practical starting backend for authentication, Firestore, functions, storage, and messaging.

- Cloud Functions need the Blaze (pay-as-you-go) plan to deploy, and a new default Cloud Storage bucket also needs Blaze. The Emulator Suite runs both locally at no cost. Set budget alerts before enabling Blaze.

## Reference links

https://firebase.google.com/docs/flutter/

https://docs.flutter.dev/data-and-backend/firebase

https://firebase.google.com/docs/functions/faq-and-troubleshooting

https://firebase.google.com/docs/firestore/locations

https://firebase.google.com/docs/emulator-suite

https://firebase.google.com/docs/storage/faqs-storage-changes-announced-sept-2024

## Open decisions for the owner (Part 6 of the plan)

Claude Code asks for these when the phase needs them. Each has a proposal so work is not blocked.

| **Decision**                                 | **Proposal**                                                                                                                             | **Needed by**                        |
|----------------------------------------------|------------------------------------------------------------------------------------------------------------------------------------------|--------------------------------------|
| **Firestore and Functions region**           | me-central1 (Doha). It cannot be changed later.                                                                                          | Before creating the Firebase project |
| **Time limits for waiting statuses**         | Owner sets values, e.g. traveler confirm window, customer confirm window, dispute window.                                                | Phase 7                              |
| **"Share my number" button**                 | Opt-in only, per order; never automatic. Declare it in the App Store privacy labels and the Play Data safety form.                       | Phase 6                              |
| **Terms of Service wording**                 | State that payment is a private arrangement between users and the platform is not a party to it. Legal review advised.                   | Before launch                        |
| **Blaze (paid) plan**                        | Needed to deploy Cloud Functions and for a new Storage bucket. Stay on the emulator (demo-bilmarra) until then; set budget alerts first. | First deploy                         |
| **App ID / bundle ID**                       | com.\<your domain\>.bilmarra — owner picks the domain. Cannot change after release.                                                      | Phase 1                              |
| **Phone sign-in (SMS) and Google Maps keys** | Use emulator test numbers and sample map data until approved.                                                                            | Phases 2 and 3                       |
| **Identity verification provider**           | Regulated third-party provider (section 6, Level 2).                                                                                     | Before traveler Level 2              |
| **Admin dashboard hosting**                  | Flutter Web on Firebase Hosting, after owner approval.                                                                                   | Phase 9                              |
