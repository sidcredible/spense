# Spense App Preview

## Authentication Flow

### 1. Splash Screen
```
┌──────────────────────────┐
│                          │
│                          │
│         ┌─────┐          │
│         │  ₹  │          │
│         └─────┘          │
│                          │
│         SPENSE           │
│                          │
│  Split expenses          │
│  effortlessly            │
│                          │
│        [●●●]             │
│                          │
│                          │
└──────────────────────────┘
```

### 2. Login Screen
```
┌──────────────────────────┐
│                          │
│         ┌─────┐          │
│         │  ₹  │          │
│         └─────┘          │
│                          │
│    WELCOME TO SPENSE     │
│                          │
│  Split expenses with     │
│  friends and track       │
│  who owes what           │
│                          │
│       LOG IN WITH        │
│                          │
│  ┌──────────────────┐    │
│  │     Google       │    │
│  └──────────────────┘    │
│                          │
│  ┌──────────────────┐    │
│  │     Apple        │    │
│  └──────────────────┘    │
│                          │
└──────────────────────────┘
```

### 3. Phone Verification Screen
```
┌──────────────────────────┐
│ ← Phone Verification     │
│                          │
│  Verify your phone       │
│  number                  │
│                          │
│  To use Spense, we need  │
│  to verify your phone    │
│  number                  │
│                          │
│  ┌──────────────────┐    │
│  │ +91 9876543210   │    │
│  └──────────────────┘    │
│                          │
│                          │
│  ┌──────────────────┐    │
│  │     SEND OTP     │    │
│  └──────────────────┘    │
│                          │
└──────────────────────────┘
```

### 4. OTP Entry Screen
```
┌──────────────────────────┐
│ ← Phone Verification     │
│                          │
│  Enter OTP sent to       │
│  your phone              │
│                          │
│  We've sent a 6-digit    │
│  code to +91 9876543210  │
│                          │
│    ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐ ┌─┐│
│    │2│ │4│ │8│ │6│ │ │ │ ││
│    └─┘ └─┘ └─┘ └─┘ └─┘ └─┘│
│                          │
│      Resend OTP          │
│                          │
│  ┌──────────────────┐    │
│  │    VERIFY OTP    │    │
│  └──────────────────┘    │
│                          │
└──────────────────────────┘
```

### 5. Home Screen
```
┌──────────────────────────┐
│ Spense            ⏏      │
│                          │
│ Welcome, John            │
│ Your profile is complete │
│ with verified phone      │
│                          │
│ ┌────────────────────┐   │
│ │ Your Profile       │   │
│ │ ───────────────    │   │
│ │ Name     John      │   │
│ │ Email    j@e.com   │   │
│ │ Phone    +919876.. ✓│   │
│ │ Currency INR       │   │
│ │ Auth     google    │   │
│ └────────────────────┘   │
│                          │
│ Your Groups              │
│                          │
│ ┌────────────────────┐   │
│ │ Weekend Trip       │   │
│ │ You are owed ₹750  │   │
│ └────────────────────┘   │
│                          │
│ ┌────────────────────┐   │
│ │ Flatmates          │   │
│ │ You owe ₹325       │   │
│ └────────────────────┘   │
│                          │
│ ┌────────────────────┐   │
│ │ + CREATE GROUP     │   │
│ └────────────────────┘   │
└──────────────────────────┘
```

## Technical Flow Diagram

```
┌─────────────────────┐                       ┌─────────────────────┐
│                     │                       │                     │
│   Flutter App       │                       │    Supabase Auth    │
│                     │                       │                     │
└──────────┬──────────┘                       └──────────┬──────────┘
           │                                             │
           │ 1. User logs in with                        │
           │ Google/Apple                                │
           │                                             │
           ├─────────────────────────────────────────────►
           │                                             │
           │                                             │ 2. Create user
           │                                             │ profile
           │                                             │
           │ 3. Return auth token                        │
           ◄─────────────────────────────────────────────┤
           │                                             │
           │                                  ┌──────────▼──────────┐
           │ 4. Check if phone               │                     │
           │ verified                        │  Supabase Database  │
           ├────────────────────────────────►│                     │
           │                                 └──────────┬──────────┘
           │                                            │
           │ 5. Not verified, show                      │
           │ verification screen                        │
           │                                ┌───────────▼──────────┐
┌──────────▼──────────┐                    │                      │
│                     │  6. Send OTP       │   Edge Functions     │
│  Phone Verify       ├───────────────────►│                      │
│  Screen             │                    └──────────┬───────────┘
│                     │                               │
└──────────┬──────────┘                               │
           │                                          │
           │                            ┌─────────────▼───────────┐
           │ 7. User enters OTP         │                        │
           ├─────────────────────────────►  Verify OTP Edge Func │
           │                            │                        │
           │                            └─────────────┬──────────┘
           │                                          │
           │                                          │
           │                            ┌─────────────▼───────────┐
           │                            │                        │
           │                            │  Mark User Verified    │
           │                            │                        │
           │                            └─────────────┬──────────┘
           │                                          │
           │ 8. Verification successful               │
           ◄──────────────────────────────────────────┘
           │
           │
┌──────────▼──────────┐
│                     │
│    Home Screen      │
│                     │
└─────────────────────┘
```

This visual representation shows the complete flow from login to phone verification to the home screen, illustrating both the user interface and the technical interactions between the Flutter app and Supabase backend. 