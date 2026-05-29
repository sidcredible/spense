# Transaction Parsing & Categorization Logic

How Spense turns raw bank/card SMS into structured, categorized transactions.

**Source files**
- [`lib/services/sms_reader_service.dart`](lib/services/sms_reader_service.dart) — reads & filters the SMS inbox
- [`lib/services/transaction_parser.dart`](lib/services/transaction_parser.dart) — the parsing engine
- [`lib/services/contact_service.dart`](lib/services/contact_service.dart) — resolves phone/VPA payees to contact names
- [`lib/controllers/sync_controller.dart`](lib/controllers/sync_controller.dart) — orchestrates scan → parse → resolve → dedupe → import
- [`lib/models/transaction.dart`](lib/models/transaction.dart) — the data model & enums

---

## Pipeline overview

```
Inbox SMS
   │
   ▼
SmsReaderService.readMessages()      ← keep only known bank senders
   │
   ▼
TransactionParser.parse(sms)
   │
   ├─ _isOtp()  ─────► discard
   ├─ _isPromo() ────► discard
   │
   ▼
route by sender → bank-specific parser (regex)
   │                         │ (no match / unknown sender)
   │                         ▼
   │                    _parseGeneric()
   ▼
_buildTransaction()
   ├─ _normalizeMerchant()   → clean payee name
   ├─ _categorize()          → assign category
   └─ _withTime()            → real txn date + time
   │
   ▼
Transaction object
   │
   ▼
SyncController                       ← contact-name resolution + dedupe by
   ├─ ContactService.resolveName()      SMS fingerprint, then import
   └─ _fingerprint()
```

---

## Stage 1 — Reading the inbox (`SmsReaderService`)

Before parsing, the inbox is filtered down to likely bank messages. Only messages from these senders are kept (`_isBankMessage`):

**Short-code sender patterns** (matched as substrings against `sender` + `address`, upper-cased):

| Pattern   | Bank |
|-----------|------|
| `HDFCBK`  | HDFC Bank |
| `SBICRD`  | SBI Card |
| `AXISBK`  | Axis Bank |
| `PNBSMS`  | Punjab National Bank |
| `SBIBNK`  | State Bank of India |
| `ICICIB`  | ICICI Bank |
| `KOTAKB`  | Kotak |
| `BOIIND`  | Bank of India |
| `CANBNK`  | Canara Bank |
| `IABORB`  | (bank short code) |

**RCS / domain senders** (matched against `address`, lower-cased):
- `punjab_national_bank`
- `sbi_cards_and_payment_services`

Anything whose body starts with `{` (JSON-like RCS payloads) is rejected. Everything else is dropped.

`readMessages()` queries up to **5000** inbox messages, optionally filters by a `since` date (incremental sync), and returns them sorted newest-first.

> Note: the SMS reader's bank list (`ICICIB`, `KOTAKB`, etc.) is **wider** than the set of banks the parser has dedicated logic for (HDFC, SBI Card, Axis, PNB). Messages from the other banks fall through to the generic parser.

---

## Stage 2 — Noise filtering

Two guards run before any parsing (`TransactionParser.parse`):

### `_isOtp(body)`
Rejects OTP messages. A message is an OTP **only if** it mentions `otp` / `one time password` **and does not** also contain a settled-transaction verb (`debited`, `credited`, `spent`). This deliberately keeps real transaction alerts that happen to mention OTP.

### `_isPromo(body)`
Rejects promotional noise:
- body starts with `{` (JSON/RCS blob), **or**
- body contains both `offer` and `cashback` **but not** `debited` / `spent`.

---

## Stage 3 — Sender-based routing

`parse()` dispatches to a bank-specific parser based on the sender string:

| Condition (on sender/address) | Parser |
|---|---|
| sender contains `HDFCBK` | `_parseHdfc` |
| sender contains `SBICRD` | `_parseSbiCard` |
| sender contains `AXISBK` | `_parseAxis` |
| address contains `punjab_national_bank` | `_parsePnb` |
| address contains `sbi_cards` | `_parseSbiCard` |
| *(anything else)* | `_parseGeneric` |

---

## Stage 4 — Bank-specific parsers

Each parser tries a series of regexes in priority order; the first match wins. All extract: **amount, type, mode, channel, merchant/payee, account number, date**.

### HDFC Bank (`_parseHdfc`) — 6 formats
1. **UPI Sent** — `Sent Rs.X From HDFC Bank A/C *NNNN To <payee> On DD/MM/YY` → debit / UPI. Payee is a VPA (→ name extraction) or a merchant string (→ normalized).
2. **UPI Credit** — `Rs.X credited to HDFC Bank A/c XXNNNN on DD-MM-YY from VPA <vpa>` → credit / UPI. Payee from VPA.
3. **Card spend** — `Spent Rs.X On HDFC Bank Card NNNN At <merchant> On YYYY-MM-DD:HH:MM:SS` → debit / card.
4. **Forex debit** — `INR X debited from HDFC Bank XXNNNN ... Info: ...USD<amt>` → debit / netBanking, merchant `Forex (USD …)`, category forced to `other`.
5. **Generic debit** — `Rs./INR X debited from ... XXNNNN` → debit / netBanking.
6. **Generic credit** — `Rs./INR X credited` → credit / netBanking.

### SBI Card (`_parseSbiCard`) — 1 format
- `Rs.X spent on your SBI Credit Card ending NNNN at <merchant> on DD/MM/YY` → debit / card.
- Runs through Unicode normalization first (see Stage 7).

### Axis Bank (`_parseAxis`) — 2 formats
1. **Card spend** (multi-line) — `Spent INR X \n Axis Bank Card no. XXNNNN \n DD-MM-YY HH:MM:SS IST \n <merchant>` → debit / card.
2. **CC bill auto-debit** — `INR X is due for payment on DD-MM-YY towards Axis Bank CC no. XXNNNN ... auto debit` → debit / card, merchant `CC Bill Payment`, category forced to `bills`.

### PNB (`_parsePnb`) — 3 formats
- Runs Unicode normalization first (PNB obfuscates text — see Stage 7).
1. **Credit** — `a/c XXNNNN is credited for INR X on DD-MM-YY` → credit; mode UPI if body mentions `upi`, else netBanking.
2. **Debit** — `Ac XXNNNN Debited with Rs.X, DD-MM-YYYY` → debit / netBanking.
3. **UPI debit** — `A/c XXNNNN debited INR X ... DD-MM-YY` → debit / UPI.

---

## Stage 5 — Generic fallback (`_parseGeneric`)

Used for unknown senders or when a bank-specific parser returns nothing.

1. **Amount** — first `Rs./INR <number>` match; must be `> 0` or the message is discarded.
2. **Direction** — keyword scan:
   - debit if body has `debited`, `spent`, `paid`, or `withdrawn`
   - credit if body has `credited`, `received`, or `refund`
   - if neither → discarded (not a transaction).
3. **Mode** — keyword scan, first hit wins:

   | Keyword(s) in body | `PaymentMode` |
   |---|---|
   | `upi` | upi |
   | `card`, `pos` | card |
   | `neft`, `imps`, `rtgs` | netBanking |
   | `wallet`, `paytm` | wallet |
   | *(none)* | unknown |
4. **Payee** — first match of `(to\|at\|for) <Name>` captures a merchant candidate, then normalized.
5. Date falls back to the SMS received date.

---

## Stage 6 — Payee / merchant extraction

### From a UPI VPA (`_extractNameFromVpa`)
`kpsri98@okaxis` → take the handle before `@` (`kpsri98`) → strip trailing digits/`._-` (`kpsri`) → title-case (`Kpsri`). If stripping leaves nothing, the raw handle is kept.

### Merchant normalization (`_normalizeMerchant`)
The raw string is matched against a regex → canonical-name map. The **first** matching rule wins; if none match, the string is just title-cased.

Canonical mappings (`_merchantMap`):

| Matches (regex, case-insensitive) | Canonical name |
|---|---|
| `PYU*Swiggy`, `WWW.SWIGGY.IN`, `Swiggy Limi`, `swiggy` | Swiggy |
| `ZOMATO LIMITED`, `zomato` | Zomato |
| `MYNTRA DESI`, `myntra` | Myntra |
| `TATA1MG`, `TATA 1MG HEA` | Tata 1mg |
| `AMAZON PAY`, `AMAZON` | Amazon |
| `MEESHO TECHNOLOGIES` | Meesho |
| `URBANCLAPT`, `URBAN CLAP` | Urban Company |
| `RAZ Amul`, `RAZAMUL`, `AMUL` | Amul |
| `FLIPKART` | Flipkart |
| `BIGBASKET`, `BIG BASKET` | BigBasket |
| `BLINKIT`, `GROFERS` | Blinkit |
| `NETFLIX` | Netflix |
| `SPOTIFY` | Spotify |
| `HOTSTAR`, `JIOHOTSTAR` | JioHotstar |
| `UBER` | Uber |
| `OLA` | Ola |
| `INSTAMART` | Swiggy Instamart |
| `APOLLO PHARMACY` | Apollo Pharmacy |
| `HP PETROL`, `INDIAN OIL`, `BHARAT PETROLEUM` | Fuel |
| `IRCTC` | IRCTC |
| `CLEARTRIP` | Cleartrip |
| `MAKEMYTRIP`, `MMT` | MakeMyTrip |
| `PVR INOX`, `PVR`, `INOX` | PVR Inox |
| `JIO`, `RELIANCE JIO` | Jio |
| `DR FUELS` | Fuel |
| `IBIBOGROUP`, `GOIBIBO` | Goibibo |
| `OPURE FOODS` | Opure Foods |

### Title-casing (`_titleCase`)
Splits on whitespace; words ≤ 2 chars are upper-cased (`A/C` → `A/C`), longer words become `Capitalized`.

### Contact-name resolution (`ContactService`, applied in `SyncController`)
Person-to-person UPI payments often resolve to a bare phone number (e.g. a VPA like `9876543210@okhdfcbank`, which `_extractNameFromVpa` reduces to `9876543210`). [`ContactService`](lib/services/contact_service.dart) loads the device address book into a **last-10-digits → contact name** map, and during sync each parsed `merchant` is run through `resolveName()`:

- The pre-`@` local part is taken, reduced to digits, and the last 10 digits are looked up.
- A match replaces the numeric `merchant` with the contact's display name; no match leaves the original text untouched.

Contacts are loaded (with permission) during a manual SMS sync, silently on app open when already granted, and `TransactionController.resolvePayees()` re-runs resolution over already-imported transactions when the contact list becomes available.

---

## Stage 7 — PNB / SBI Unicode normalization (`_normalizePnbUnicode`)

PNB (and some SBI Card) messages are sent using **Unicode Mathematical Alphanumeric Symbols** (U+1D400–U+1D7FF) — styled letters/digits that look normal but break plain regexes. Before parsing, every rune is remapped back to ASCII (`_mapMathAlphanumeric`):

| Unicode block | Maps to |
|---|---|
| Bold A–Z / a–z | ASCII letters |
| Italic A–Z / a–z | ASCII letters |
| Bold-Italic A–Z / a–z | ASCII letters |
| Sans-serif A–Z / a–z | ASCII letters |
| Sans-serif Bold A–Z / a–z | ASCII letters |
| Sans-serif Italic A–Z / a–z | ASCII letters |
| Bold / Sans / Sans-Bold / Monospace digits | ASCII `0`–`9` |

Characters outside these ranges pass through unchanged.

---

## Stage 8 — Date parsing

Real transaction dates come from the SMS body (not the received timestamp) where possible. Parsers used:

| Helper | Input format | Example |
|---|---|---|
| `_parseDateDDMMYY` | `DD-MM-YY` | `23-03-26` |
| `_parseDateDDMMYYSlash` | `DD/MM/YY` | `26/01/26` |
| `_parseDateDDMMYYYY` | `DD-MM-YYYY` | `25-01-2026` |
| `_parseDateYMDHMS` | `YYYY-MM-DD:HH:MM:SS` | `2026-03-23:22:17:23` |
| `_parseDateDDMMMYY` | `DD-MMM-YY` | `27-MAR-26` |

Two-digit years are interpreted as `2000 + YY`. If body-date parsing fails, the parser falls back to `sms.date`, then `DateTime.now()`.

`_parseAmount` strips commas and parses to `double` (returns `0` on failure).

### Time-of-day (`_withTime`)
Most bank SMS bodies carry only a **date**, so body-parsed dates land at midnight (00:00) — which previously made every transaction display as "12:00 am". `_withTime()` fixes this: when the parsed date has no time component, it keeps the **day from the body** but takes the **time-of-day from the SMS's received timestamp** (`sms.date`), which arrives within seconds of the transaction. If the body already contained a time (e.g. the `YYYY-MM-DD:HH:MM:SS` card-spend format) or there's no SMS timestamp, the parsed value is left untouched.

---

## Stage 9 — Category assignment (`_categorize`)

If a bank parser didn't force a category, the **normalized merchant name** is keyword-matched against the table below. The **first** category with a matching keyword wins; no match → `other`.

| Category | Keywords (matched in merchant, lower-cased) |
|---|---|
| **food** | swiggy, zomato, starbucks, mcdonald, domino, kfc, restaurant, café, cafe, food, biryani, pizza |
| **shopping** | amazon, flipkart, myntra, meesho, ajio, nykaa, shopping |
| **transport** | uber, ola, rapido, metro, irctc |
| **fuel** | fuel, petrol, diesel, dr fuels, hp petrol, indian oil, bharat petroleum, iocl, bpcl, hpcl |
| **subscriptions** | netflix, spotify, prime, hotstar, jiohotstar, youtube, subscription |
| **groceries** | bigbasket, blinkit, instamart, grofers, grocery, amul, dmart |
| **health** | 1mg, tata 1mg, apollo, pharma, medical, hospital, clinic, health |
| **travel** | cleartrip, makemytrip, goibibo, yatra, flight, hotel, travel |
| **bills** | bill, bbps, electricity, water, gas, recharge, cc bill, urban company, jio |
| **entertainment** | pvr, inox, cinema, movie, bookmyshow |

> **Fuel** is its own category (split out from Transport) — fuel/petrol merchants no longer count as Transport.
> Iteration order matters: e.g. **Swiggy Instamart** contains `swiggy`, so it lands in **food** before the groceries rule (`instamart`) is reached. **Amul** → groceries. **Jio** → bills.

The full category set (`TransactionCategory` enum) is: food, transport, shopping, entertainment, bills, groceries, health, travel, education, subscriptions, salary, other, **fuel**. Each has a display label, icon, and color defined in [`transaction.dart`](lib/models/transaction.dart). The UI shows categories in `kCategoryDisplayOrder` (a spending-oriented order that excludes `salary`).

---

## Stage 10 — Building the transaction (`_buildTransaction`)

Produces a `Transaction` with a generated UUID v4 `id`. Key fields:

| Field | Meaning |
|---|---|
| `amount` | parsed value |
| `type` | `PaymentType` — debit / credit / transfer / refund |
| `mode` | `PaymentMode` — upi / card / wallet / netBanking / cash / unknown |
| `channel` | bank name (e.g. "HDFC Bank") |
| `merchant` | normalized payee (later overwritten with a contact name when resolvable) |
| `category` | `TransactionCategory` (forced or auto) |
| `date` | best-known transaction date **+ time** (see `_withTime`) |
| `accountNumber` | masked, e.g. `XX0738` |
| `rawSms` | original body (kept for audit/reparse) |
| `isSplit`, `splitGroupId` | links to the Splits feature |
| `smsFingerprint` | SHA-256 of `body|timestamp`, used for dedupe |
| `isIrrelevant` | user flag — excludes the txn from all spending totals & reports |

`displayName` = `merchant ?? description ?? category.label`.

---

## Stage 11 — Resolution, dedupe & import (`SyncController`)

After the parser returns transactions, `SyncController` finalizes them before they hit storage:

1. **Contact resolution** — each `merchant` is passed through `ContactService.resolveName()` (see Stage 6) so phone-number payees show as contact names.
2. **Dedupe** — a `_fingerprint(body, date)` = `SHA-256("body|millisSinceEpoch")` is computed and checked against the set of already-processed fingerprints in local storage. Already-seen messages are skipped.
3. **Import** — surviving transactions are added to `TransactionController`, their fingerprints recorded, and `lastSyncTime` advanced (so the next sync only scans newer SMS).

Auto-sync runs on app launch and on every foreground resume ([`main.dart`](lib/main.dart)).

### Relevance & spending totals
`TransactionController` excludes `isIrrelevant` transactions (and non-debits) from every spending aggregate — weekly totals, `categoryBreakdown()`, `spendingInRange()`, the donut/trend charts, etc. Users toggle the flag and re-categorize from the transaction detail screen.

> **Note:** recurring detection (the former `RecurringDetector` — EMI/subscription/salary/frequent labeling) has been **removed** from the app.

---

## Known gaps / notes

- Parser has dedicated logic for **HDFC, SBI Card, Axis, PNB** only; ICICI/Kotak/etc. fall through to `_parseGeneric`.
- `_parseGeneric` never sets `transfer` or `refund` as a `PaymentType` (those map to debit/credit), and never infers `cash`.
- Category keyword order can mis-bucket overlapping merchants (Swiggy Instamart → food, not groceries).
- Contact resolution only matches **phone-number** payees; named VPA handles (e.g. `ashokdayma77@okaxis`) can't be mapped to a contact and keep their title-cased handle.
- The test corpus for these parsers lives in [`db/sms_samples.md`](db/sms_samples.md) (real SMS export — contains personal financial data).

