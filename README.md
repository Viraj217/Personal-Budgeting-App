# Personal Budgeting App 📱💰

A privacy-focused, offline-first personal cash budgeting application for Android, crafted with modern Apple-Finance and Revolut aesthetics. Designed for seamless expense tracking, category budgeting, cash flow analytics, and instant preset shortcuts without requiring cloud accounts or internet connectivity.

---

## ✨ Features

- **💳 Metallic Balance Hero Card**: Instant visual breakdown of total cash on hand with quick action triggers for income and expense logging.
- **🔒 100% Offline & Private**: Powered by local Hive NoSQL storage. Your financial data never leaves your device.
- **⚡ Quick Shortcut Presets**: Compact, multi-column quick-action wraps for logging frequent expenses with a single tap.
- **🔀 Split Expenses**: Divide single transactions across multiple categories with real-time balance calculations.
- **🎯 Category Budget Limits**: Set monthly category limits and track real-time spending progress bars with over-budget alerts.
- **📊 Cash Flow Spline & Analytics**: Advanced interactive trend charts (`fl_chart`) with curve stabilization, monthly net savings tooltips, and category allocation breakdown.
- **📅 Scheduled Bills & Reminders**: Track recurring bills, due date countdowns, overdue badges, and mark them paid directly into your ledger.
- **📄 PDF Financial Statements**: Export detailed, professionally formatted date-filtered monthly financial statements.
- **🔐 Biometric App Lock**: Protect your financial records with device biometric and PIN authentication.
- **🎨 Obsidian Dark & Light Modes**: Sleek glassmorphism visual design system (`GlassCard`), custom curated HSL color palettes, vector icon mapping, and fluid micro-animations (`flutter_animate`).
- **🇮🇳 Indian Rupee (INR, ₹)**: Native formatting with compact, full, and delta currency representations.

---

## 🛠️ Tech Stack & Architecture

- **Core Framework**: [Flutter 3.x](https://flutter.dev) (Dart 3)
- **State Management**: [Flutter Riverpod](https://riverpod.dev) (`StateNotifierProvider`, `FutureProvider`)
- **Navigation**: [GoRouter](https://pub.dev/packages/go_router) with grounded bottom navigation shell
- **Local Database**: [Hive](https://pub.dev/packages/hive) & `hive_flutter` for lightweight key-value and object storage
- **Data Visualization**: [fl_chart](https://pub.dev/packages/fl_chart) for interactive charts
- **Animations**: [flutter_animate](https://pub.dev/packages/flutter_animate) for physics-based UI transitions
- **PDF Generation**: [pdf](https://pub.dev/packages/pdf) & [printing](https://pub.dev/packages/printing)
- **Biometrics**: [local_auth](https://pub.dev/packages/local_auth)

---

## 📁 Project Structure

```
lib/
├── core/                     # Centralized design system & services
│   ├── services/             # PDF export, AuthService biometrics
│   ├── theme/                # AppTheme, HSL colors, dark/light modes
│   ├── utils/                # CategoryIconMapper, CurrencyFormatter, FinanceCalculator
│   └── widgets/              # GlassCard, EmptyState, AmountDisplay, SectionHeader
├── models/                   # Hive data models & type adapters
│   ├── transaction.dart      # Single & split transaction models
│   ├── category.dart         # Custom & system category models
│   ├── budget.dart           # Monthly budget limit models
│   ├── preset.dart           # Quick shortcut preset models
│   └── planned_expense.dart  # Scheduled bill models
├── providers/                # Riverpod state providers & reactive queries
│   └── hive_providers.dart   # Database boxes & reactive financial metrics
└── features/                 # Modular feature screens
    ├── dashboard/            # Home screen with balance card & metrics
    ├── transactions/         # Transaction ledger & Add/Edit sheets
    ├── budgets/              # Budget limits & progress cards
    ├── analytics/            # Cash flow spline & analytics breakdown
    ├── planned/              # Scheduled bills & upcoming payments
    └── settings/             # Category manager, preset manager, preferences
```

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (v3.19 or higher recommended)
- Android Studio or VS Code with Flutter extensions
- Android SDK (Minimum SDK level: 23 / Android 6.0)

### Installation & Run

1. **Clone the repository**:
   ```bash
   git clone https://github.com/your-username/personal-budgeting-app.git
   cd personal-budgeting-app
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run code generator** (if modifying Hive models):
   ```bash
   flutter pub run build_runner build --delete-conflicting-outputs
   ```

4. **Launch application**:
   ```bash
   flutter run
   ```

---

## 📝 License

This project is open-source and available under the [MIT License](LICENSE).
