# Spense - Detailed Project Plan (v2)

## 1. Overview

Spense is a free, open-source, cross-platform (iOS & Android) expense-splitting application inspired by Splitwise. It focuses on a seamless user experience, comprehensive splitting options, and helpful integrations.

## 2. Core Philosophy

- **Free & Open Source:** Keep the core functionality free. Open-source development model.
- **User Experience:** Prioritize intuitive UI, minimal design, dark mode, and helpful features like contact sync and SMS parsing.
- **Feature Parity (Goal):** Aim to eventually include all major Splitwise functionalities while improving UX.

## 3. Revised Chosen Tech Stack
- **Mobile App:** Flutter (for cross-platform development)
- **Backend:** Supabase (PostgreSQL) - Free tier supports:
  - 50k monthly active users
  - 500MB database
  - 1GB file storage
  - Social Auth providers
- **Realtime:** Supabase Realtime (Postgres changes via websockets)
- **Edge Functions:** Deno-based for complex calculations
- **File Storage:** Supabase Storage
- **Auth:** Supabase Auth with phone/email/SSO
- **Local Storage:** Hive or Isar (for offline data persistence in Flutter)
- **Dynamic Links:** Either custom solution or third-party service like Branch.io

## 4. Detailed Feature Breakdown

### 4.1. User Management
- **Authentication:**
    - Sign up/Login with Google.
    - Sign up/Login with Sign in with Apple.
    - Mandatory Phone Number Linking & Verification (post-initial auth) using Supabase Auth.
    - Secure session management.
    - Account Linking: Ensure Google/Apple logins for the same underlying user (identified potentially by verified phone or email) link to a single Spense account ([Reference](https://medium.com/@vignarajj/handling-user-sign-in-with-both-google-and-apple-in-flutter-a-step-by-step-guide-82a01c97cfaa)).
- **User Profile:**
    - Display Name, Profile Picture (from Google/Apple or upload).
    - Linked Email & Phone Number.
    - Default Currency (INR initially).
    - Option to edit profile details.
- **Contact Sync:**
    - Request Contacts permission.
    - Securely sync/match phone numbers from contacts with registered Spense users.
    - Use synced contacts for suggesting friends when adding to groups or expenses.
- **User Onboarding:**
    - First-time tutorial walkthrough highlighting key features
    - Sample group with demo expenses to demonstrate functionality
    - Quick setup wizard for currency, contacts permission and profile completion

### 4.2. Group Management
- Create Groups (Name, Group Icon/Photo).
- Add Members:
    - From synced contacts.
    - By searching registered users (name/phone/email).
    - Via Invite Link (generated using a deep linking solution).
    - Via QR Code scan.
- View Group Members & Balances within the group.
- Group Settings: Edit name/photo, manage members (add/remove).
- Leave Group functionality.
- Default Split Setting (per group, e.g., always split equally unless changed).

### 4.3. Expense Management
- **Add Expense:**
    - Description (Text Input).
    - Amount (Numeric Input).
    - Date (Defaults to today, changeable).
    - Category (Select from predefined list, allow creating custom categories).
    - Attach Photo/Receipt (Optional, using device camera/gallery, store in Supabase Storage).
    - Paid By: Select one or multiple payers and how much each paid.
    - Split Between: Select participants for this specific expense (defaults to all group members).
- **Expense Splitting Methods:**
    1.  **Equally:** Split cost equally among selected participants.
    2.  **Unequally:** Manually enter exact amount owed by each participant.
    3.  **By Percentages:** Enter percentage share for each participant (must sum to 100%).
    4.  **By Shares:** Assign shares to participants (e.g., 2 shares vs 1 share); app calculates amounts.
    5.  **By Adjustment:** Manually adjust amounts for some participants; remainder split equally among others.
    - *UX Goal: Make selecting and configuring these methods intuitive.*
- **View/Edit/Delete Expenses:** Allow modification or deletion of expenses (with appropriate permissions/history).
- **Expense List:** Chronological list of expenses within a group or overall.

### 4.4. Balance & Debt Management
- **Balance Views:**
    - Overall: Total amount you owe and are owed across all groups/friends.
    - Group Specific: Balances between members within a single group.
    - Friend Specific: Net balance between you and another specific user across all shared expenses/groups.
- **Simplify Debts:**
    - Implement an algorithm (likely client-side initially) to calculate the minimum number of payments required to settle all debts within a group.
    - Present the simplified payment plan to users.
    - Option to toggle simplification on/off for a group.
- **Settle Up:**
    - Button to record a payment between users (outside the app).
    - Mark specific debts or overall balance as settled.
    - **Payment Handoff:** Trigger native OS payment app selector for manual payment completion by the user. No direct integration or data prefill.

### 4.5. Activity & Trends
- **Activity Feed:** Central feed showing recent activities across all groups (new expenses, settlements, members added) with timestamps.
- **Spending Trends:**
    - Visualizations (charts - bar, pie) showing spending by category, by month, etc.
    - Group-specific spending summaries.
    - *UX Goal: Provide genuinely useful insights, not just raw data.*

### 4.6. Integrations & Helpers
- **Splitwise Import:**
    - Feature to upload a CSV file exported from Splitwise.
    - Parse CSV data and map it to Spense's data models (Users, Groups, Expenses, Splits, Payments).
    - Handle potential mapping issues or data conflicts gracefully.
    - *Dependency: Relies on Splitwise's current export format.*
- **SMS Expense Suggestion (Android Only):**
    - Request READ_SMS permission on Android.
    - Background service or listener to parse incoming SMS for potential transaction keywords and amounts.
    - If a likely transaction is detected, create a system notification.
    - Tapping notification opens the "Add Expense" screen, pre-filling amount and potentially description/merchant. User selects group/participants and confirms.
    - *Privacy & Reliability: Needs clear user consent and robust parsing logic. Not available on iOS.*

### 4.7. UI/UX & Design
- **Design Language:** Minimal, clean, modern.
- **Mode:** Dark mode first, with a light mode option.
- **Interactions:** Subtle micro-interactions and animations (e.g., on button presses, screen transitions) using Flutter's animation framework.
- **Navigation:** Intuitive bottom navigation bar or similar standard mobile pattern.
- **Responsiveness:** Ensure usability across different phone screen sizes.

### 4.8.1 Enhanced Export Options
- CSV/JSON exports with custom date ranges
- Public share links (view-only) for expense reports
- Automatic monthly statement generation

### 4.4.2 Debt Visualization
- Interactive debt graph showing transaction chains
- Path highlighting for simplified payments
- Historical balance timeline

### 4.9 Privacy Controls
- Per-group data retention policies
- Anonymous guest access for limited functionality
- GDPR-compliant data purging workflows

## 5. Technical Considerations

- **Database Schema:** Design Supabase PostgreSQL tables for Users, Groups, Expenses, Splits, Payments, etc., focusing on efficient querying for balances and feeds.
- **Real-time Sync:** Leverage Supabase Realtime for real-time updates to balances, expense lists, and activity feeds.
- **Offline Strategy:**
    - Use Hive/Isar for local caching of user data, groups, recent expenses.
    - Queue offline-created/edited expenses.
    - Sync queue upon regaining connectivity.
    - **Conflict Resolution:**
      - Use optimistic concurrency control with version numbers for each record
      - For conflicting transactions, apply rule-based resolution (e.g., most recent wins for basic fields, but additive for transactions)
      - Present conflicts to users when automatic resolution isn't possible
      - Keep conflict history for audit purposes
- **Security:**
    - Use Supabase Row-Level Security (RLS) policies to ensure users can only access/modify their own data or data in groups they belong to.
    - Validate data server-side (via RLS and Edge Functions).
    - Secure handling of API keys and credentials.
    - **Data Encryption:**
      - Encrypt sensitive financial data at rest using Supabase's column-level encryption
      - End-to-end encryption for financial details during transit
      - Zero-knowledge approach for particularly sensitive information
- **Scalability:** Supabase offers automatic scaling. Structure data for common queries. Consider Edge Functions for heavy computations if needed.

### 5.6 Infrastructure Cost Control
- Use PostgreSQL row-level security for data isolation
- Leverage Supabase's free tier for initial launch
- Cold storage archiving for old transactions
- Client-side aggregation for balance calculations
- Optimized database indexes for common queries

## 6. Phased Rollout (Suggested - even if planning all features)

- **Phase 1 (Core):** Auth (Google/Apple/Phone), Group Create/Join, Add Expense (Equal Split), Basic Balance View, Manual Settle Up (no handoff).
- **Phase 2 (Splitting & Sync):** All Splitting Methods, Contact Sync, QR/Link Invites, Activity Feed, Payment Handoff.
- **Phase 3 (Advanced):** Simplify Debts, Spending Trends, Categories, Receipt Uploads.
- **Phase 4 (Integrations):** Splitwise Import, SMS Sync (Android).
- **Phase 5 (Refinement):** Offline improvements, UI Polish, Notifications, Performance Tuning.

## 7. Open Questions & Risks

- **Splitwise Import Reliability:** Format changes by Splitwise could break import. Requires ongoing maintenance.
- **SMS Parsing Accuracy:** Reliably parsing diverse SMS formats is challenging. May require significant iteration and pattern matching. Privacy concerns need careful handling.
- **Simplify Debts Algorithm:** Complexity can grow, especially with multi-currency (if added later). Needs thorough testing.
- **Scalability Costs:** While Supabase has a generous free tier, extensive usage (especially Edge Functions, Storage) could incur costs. Monitor usage.
- **User Adoption:** Building a community/user base for a free app requires effort.

## 8. Testing Strategy

- **Unit Testing:** Core algorithms like debt simplification and expense splitting calculations
- **Integration Testing:** API interactions with Supabase backend
- **Widget Tests:** Flutter UI component validation
- **End-to-End Testing:** Complete user flows using Flutter integration tests
- **Security Testing:** 
  - Regular penetration testing for authentication flows
  - Data access validation through RLS policies
- **Performance Testing:**
  - Load testing for large group transactions
  - Offline mode stress testing
- **User Testing:**
  - Closed beta program for early feedback
  - A/B testing for critical UX decisions

## 9. Cost Analysis & Monetization Options

### 9.1 Free Tier Usage Projections
- **Users:** Free tier supports 50k MAU
  - Projected to reach in ~18 months with moderate growth
- **Database:** 500MB limit
  - Estimated capacity: ~100k users with average usage patterns
  - Projected to reach in ~12 months assuming 5KB per user
- **Storage:** 1GB limit
  - Estimated capacity: ~10k receipt images (assuming 100KB per image)
  - Projected to reach in ~8 months with heavy usage

### 9.2 Optional Premium Features (Future Sustainability)
While keeping core functionality free, consider optional premium features:
- Advanced analytics and expense insights
- Higher resolution receipt storage
- Extended transaction history
- Custom categories and tags
- API access for power users
- Priority support

## 10. Open Source Strategy
- AGPLv3 license for community contributions
- Plugin system for third-party integrations:
  - Alternative auth providers
  - Payment gateways
  - Regional compliance modules
- Community translation system using Weblate
- Docker-based local development environment

This detailed plan provides a solid foundation. We can now start thinking about the initial project setup and Phase 1 development.

- **Phase 1 Addendum:** Implement Supabase basic integration
- **Phase 3 Expansion:** Add plugin architecture foundation
- **Phase 5 Update:** Open source preparation (LICENSE, CONTRIBUTING.md) 