# Spense - Expense Splitting App

A free, open-source expense splitting app built with Flutter and Supabase, inspired by Splitwise.

## App Preview

### Authentication & Onboarding
```
┌─────────────────────────┐     ┌─────────────────────────┐     ┌─────────────────────────┐
│                         │     │                         │     │                         │
│      WELCOME TO         │     │       LOG IN WITH       │     │    PHONE VERIFICATION   │
│        SPENSE           │     │                         │     │                         │
│                         │     │        ┌─────┐          │     │   Verify your phone     │
│    Split expenses       │     │        │  G  │          │     │       number            │
│    with friends         │     │        └─────┘          │     │                         │
│    hassle-free          │     │                         │     │   +91 ▒▒▒▒▒▒▒▒▒▒        │
│                         │     │        ┌─────┐          │     │                         │
│                         │     │        │  𝍐  │          │     │                         │
│                         │     │        └─────┘          │     │      ┌─────────┐        │
│     ┌──────────┐        │     │                         │     │      │ SEND OTP│        │
│     │  LOG IN  │        │     │                         │     │      └─────────┘        │
│     └──────────┘        │     │                         │     │                         │
│                         │     │                         │     │                         │
└─────────────────────────┘     └─────────────────────────┘     └─────────────────────────┘
```

### Core Functionality
```
┌─────────────────────────┐     ┌─────────────────────────┐     ┌─────────────────────────┐
│  ≡        GROUPS        │     │  <     WEEKEND TRIP     │     │  <     ADD EXPENSE      │
│                         │     │                         │     │                         │
│  ┌─────────────────┐    │     │  TOTAL: ₹12,400         │     │  Dinner at The Bistro   │
│  │ Weekend Trip    │    │     │                         │     │                         │
│  │ You are owed ₹750    │     │  YOU ARE OWED ₹750      │     │  ₹2,400                 │
│  └─────────────────┘    │     │                         │     │                         │
│                         │     │  ┌─────────────────┐    │     │  Paid by:               │
│  ┌─────────────────┐    │     │  │ Movie Tickets   │    │     │  ⦿ You                  │
│  │ Flatmates       │    │     │  │ ₹1,200 • Jun 10 │    │     │  ○ Someone else        │
│  │ You owe ₹325         │     │  │ John paid       │    │     │                         │
│  └─────────────────┘    │     │  └─────────────────┘    │     │  Split:                 │
│                         │     │                         │     │  ☑ EQUAL                │
│  ┌─────────────────┐    │     │  ┌─────────────────┐    │     │  ☐ UNEQUAL             │
│  │ Office Team     │    │     │  │ Hotel Stay      │    │     │  ☐ PERCENTAGE          │
│  │ Everyone settled     │     │  │ ₹8,000 • Jun 11 │    │     │  ☐ SHARES              │
│  └─────────────────┘    │     │  │ You paid        │    │     │                         │
│                         │     │  └─────────────────┘    │     │     ┌──────────┐        │
│  + CREATE GROUP         │     │                         │     │     │   SAVE   │        │
│                         │     │  + ADD EXPENSE          │     │     └──────────┘        │
└─────────────────────────┘     └─────────────────────────┘     └─────────────────────────┘
```

## Implementation Details

### User Management
- ✅ **Authentication** via Google, Apple, Email
- ✅ **Mandatory Phone Verification** with OTP
- ✅ **Contact Sync** for finding friends

### Expense Management
- ✅ **Add/Edit/Delete Expenses**
- ✅ **Multiple Split Options** (Equal, Unequal, Percentage, Shares)
- ✅ **Receipt Upload** via Camera/Gallery
- ✅ **Categories** for expense classification

### Group Management
- ✅ **Create/Edit/Join Groups**
- ✅ **Invite via Link or QR Code**
- ✅ **View Group Balances**
- ✅ **Simplify Debts** algorithm

### Tech Stack
- **Mobile App:** Flutter
- **Backend:** Supabase (PostgreSQL)
- **Auth:** Supabase Auth with phone verification
- **Local Storage:** Hive
- **Realtime Updates:** Supabase Realtime
- **File Storage:** Supabase Storage

## Getting Started

1. Clone the repository
   ```bash
   git clone https://github.com/yourusername/spense.git
   ```

2. Install dependencies
   ```bash
   flutter pub get
   ```

3. Run codegen for Hive adapters
   ```bash
   flutter pub run build_runner build
   ```

4. Update Supabase credentials in `lib/main.dart`

5. Run the app
   ```bash
   flutter run
   ```

## Supabase Setup

1. Create a new Supabase project
2. Run the SQL schema in `db/schema_update.sql`
3. Deploy Edge Functions from `supabase/functions`

## Contributing

Contributions are welcome! Please check out our [contributing guidelines](CONTRIBUTING.md).

## Features

- **Free & Open Source:** Keep the core functionality free with an open-source development model.
- **Cross-Platform:** Available on iOS and Android devices.
- **User-Friendly:** Intuitive interface for easy expense management.
- **Comprehensive Splitting:** Multiple ways to split expenses (equally, unequally, percentages, shares).
- **Group Management:** Create and join groups for shared expenses.
- **Debt Simplification:** Minimize transactions needed to settle debts.
- **Offline Support:** Work offline and sync when back online.

## Project Structure

```
lib/
├── models/        # Data models
├── screens/       # UI screens
│   ├── auth/      # Authentication screens
│   └── home/      # Main app screens
├── services/      # API and business logic
├── utils/         # Utilities and constants
└── widgets/       # Reusable UI components
```

## Tech Stack

- **Frontend:** Flutter
- **Backend:** Supabase (PostgreSQL)
- **Authentication:** Supabase Auth
- **Storage:** Supabase Storage
- **Realtime:** Supabase Realtime
- **Local Storage:** Hive

## License

This project is licensed under the AGPL-3.0 License - see the LICENSE file for details.

## Roadmap

See the [PLANNING.md](PLANNING.md) file for detailed project plans and roadmap. 