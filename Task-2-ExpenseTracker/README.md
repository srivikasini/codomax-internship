# SpendFlow — Mobile & Web Expense & Budget Tracker

**Codomax Internship — Task 2: App Logic & Local Data**

SpendFlow is a personal finance, expense, income, and monthly budget tracking application built with **Flutter**, **Dart**, and **Material 3**, featuring Indian Rupee (`₹`) formatting, structured JSON schemas, multi-dimensional filtering, custom-painted analytics charts, and persistent local database storage.

---

## Project Overview

SpendFlow manages personal cash flow using strongly typed schemas (`ExpenseEntry`, `BudgetSettings`) stored in a versioned local JSON database (`SharedPreferences`). All historical transactions are retained across months so users can compare past spending against the current month's budget.

---

## Features

- **INR (`₹`) Default & Multi-Currency Support**:
  - Indian lakh/crore comma grouping (e.g., `₹1,25,450`) plus configurable currency (`₹`, `$`, `€`, `£`).
- **4-Tab Responsive Navigation (`MainShell`)**:
  1. **Overview** — Fintech-styled **Balance Hero Card** (Net Balance, monthly spend vs. budget progress, Month Income/Spend pills), quick **Add Expense** / **Add Income** pills, summary stat cards, **This Month Split** Donut Chart, top categories, and recent entries.
  2. **Transactions** — Real-time search, date-range chips (`Today`, `This Week`, `This Month`, `All Time`), Type (`All`, `Expense`, `Income`), Category dropdown, Sort (`Newest`, `Highest ₹`, `Lowest ₹`), and a live filtered **In / Out** totals summary bar.
  3. **Analytics** — **6-Month Comparison** vertical bar chart (comparing Income vs. Expenses across past months), period-scoped Cash Flow summary, Category **Donut Chart**, Category Breakdown bars, and **Payment Method** distribution (`UPI`, `Card`, `Cash`, `Bank Transfer`).
  4. **Budget & Data** — **Daily Safe-to-Spend** allowance banner, Monthly Budget & Currency preferences, Local Database schema stats, **Export JSON** / **Import JSON** backup & restore, and confirmation-protected **Clear All Transactions**.
- **Add / Edit & Details Screens**:
  - Segmented `Expense` / `Income` toggle, quick amount chips (`+₹100`, `+₹250`, `+₹500`, `+₹1000`), category & payment method selectors, date picker, notes, strict validation, and confirmation before deleting.
- **Data Architecture & Persistence**:
  - Schema-versioned local storage (`spendflow_entries_v1`, `spendflow_budget_v1`), corrupt JSON recovery, sequential save queue, and JSON backup import/export validation.

---

## Technologies Used

- **Framework**: Flutter `3.50.1` (Material 3 via `material_ui: ^1.11.1`)
- **Language**: Dart `3.14.0`
- **Local Database**: `shared_preferences: ^2.5.6` (versioned JSON store + backup serialization)
- **Visualizations**: Custom `CustomPainter` charts (`SpendDonutChartCard`, `MonthlyComparisonCard`)
- **Testing & Linting**: `flutter_test`, `flutter_lints: ^6.0.0`

---

## Project Structure

```text
Task-2-ExpenseTracker/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── spendflow_app.dart
│   │   └── theme.dart
│   ├── controllers/
│   │   ├── expense_controller.dart
│   │   └── expense_scope.dart
│   ├── models/
│   │   └── expense_entry.dart
│   ├── screens/
│   │   ├── add_edit_entry_screen.dart
│   │   ├── analytics_screen.dart
│   │   ├── budget_data_screen.dart
│   │   ├── entry_details_screen.dart
│   │   ├── main_shell.dart
│   │   ├── overview_screen.dart
│   │   └── transactions_screen.dart
│   ├── services/
│   │   └── local_expense_database.dart
│   ├── utils/
│   │   └── formatters.dart
│   └── widgets/
│       ├── balance_hero_card.dart
│       ├── category_breakdown_card.dart
│       ├── confirm_dialog.dart
│       ├── empty_state_card.dart
│       ├── feedback_helper.dart
│       ├── monthly_comparison_card.dart
│       ├── spend_donut_chart.dart
│       ├── summary_stat_card.dart
│       └── transaction_tile.dart
├── test/
│   ├── expense_controller_test.dart
│   └── widget_test.dart
├── web/
│   ├── index.html
│   └── manifest.json
├── pubspec.yaml
└── README.md
```

---

## How to Run & Test

### 1. Install Dependencies
```powershell
cd C:\src\codomax-internship\Task-2-ExpenseTracker
flutter pub get
```

### 2. Run Static Analysis & Automated Tests (`8` tests passing)
```powershell
flutter analyze
flutter test
```

### 3. Run in Chrome (Fixed Origin for Local Storage Persistence)
```powershell
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8096
```
Open **`http://127.0.0.1:8096`** in Chrome.

---

## Detailed Demo Walkthrough

Follow these steps to demonstrate all SpendFlow features and multi-month comparisons:

1. **Configure Budget (`Budget` Tab)**:
   - Enter Monthly Budget `25000`, keep `₹ (INR)` selected, and click **Save Preferences**.
   - Point out the **Daily Safe-to-Spend** banner updating automatically.
2. **Add Income & Test Validation (`Overview` Tab)**:
   - Tap **Add Income** → tap **Save Entry** while empty to show amount/title validation.
   - Enter `45000`, title `"Monthly Salary"`, category **Salary**, payment **Bank Transfer**, and save.
3. **Add Expenses with Quick Chips**:
   - Tap **Add Expense** → tap `+₹500` and `+₹250` (`₹750`), title `"Groceries & Lunch"`, category **Food & Dining**, payment **UPI**, and save.
   - Add `"Internet & Electricity"` (`1850`, **Bills & Utilities**, **Card**).
   - Return to **Overview** and point out the **Net Balance**, **Month Spend**, **This Month Split** Donut Chart, and **Top Categories**.
4. **Search, Filter, Edit & Delete (`Transactions` Tab)**:
   - Open **Transactions** → filter by **Today** / **This Month** / **All Time**, switch **Type** (`Expense`), pick a **Category**, and sort by **Highest ₹** while watching the **In / Out** summary bar update.
   - Tap any entry to open **Transaction Details**, edit its amount, and test **Delete** with confirmation.
5. **Multi-Month Comparison (`Analytics` Tab + JSON Import)**:
   - Go to **Budget → Import JSON**, paste sample multi-month JSON (with September, October, and November entries), and click **Restore**.
   - Open **Analytics** to show the **6-Month Comparison** bars (`Sep`, `Oct`, `Nov`), **Cash Flow**, **Spending Share** Donut Chart, and **Payment Method** breakdown.
6. **Persistence & Export Check**:
   - Press **`F5`** to refresh Chrome — verify all entries, budget settings, and charts reload intact.
   - Open **Budget → Export JSON** to inspect the structured `schemaVersion: 1` backup payload.
