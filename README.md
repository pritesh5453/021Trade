# Marketline

Marketline is a Flutter paper-trading app for ten simulated NSE equities. It includes live quotes, saved watchlists, market orders, an order history, and live portfolio valuation. The demo starts with ₹2,50,000 in buying power.

## Run the app

Use Flutter stable with Dart 3.12.2 or later. The project was developed with Flutter 3.44.3. Start an Android emulator or connect a device with Flutter support.

```sh
flutter pub get
flutter run
```

No API keys, backend, environment file, or code generation are required. On Windows with the Flutter desktop toolchain, use `flutter run -d windows`. For a browser preview, use `flutter run -d chrome`. To test persistence across browser sessions, use the same browser profile and origin, for example `flutter run -d web-server --web-port 8080`.

## Walkthrough

The companion MP4 shows the light and dark themes, market search and filters, the live feed at normal and stress speeds, watchlist editing, validated buys and sells, live holdings, and data restored after a reload.

1. Open **Dashboard** to see available cash, invested capital, current value and portfolio P&L. Tap **View all 10 stocks** to browse, search and filter live quotes. Normal speed updates one stock every two seconds. Use **Feed settings** to test at 50 or 100 total ticks per second.
2. In **Watchlists**, switch between lists using the tabs. Tap **+** to create a list or **Add stocks** to update its contents. Drag the row handles to reorder, use the list header to rename or delete, or remove specific stocks from the overflow menu.
3. Tap a stock to open its order ticket. Try a fractional quantity or a buy above available cash to see inline validation. Submit a valid buy and check the receipt's fill price and exact order value.
4. Open **Holdings** to see the position and its live P&L. The sort menu offers P&L descending, symbol ascending and current value descending. Tap the position to sell shares. Selling the full quantity removes the position.
5. Open **Orders** to see the available cash and receipts. Close and reopen the app to verify watchlists, holdings, cash and orders are restored.
6. Open **Profile** from the avatar in the Dashboard header and choose **Light** or **Dark**. The app remembers the selection after a restart.

## Architecture

```text
lib/
  app/                 App shell, navigation and Material theme
  core/                INR formatting, local storage and shared widgets
  features/
    dashboard/         Live account summary, portfolio trend and market preview
    market/            Stock universe, mock feed, quote providers and market UI
    watchlists/        Watchlist model, persistence controller and stock picker
    trading/           Positions, order fills, ticket, receipts and history
    holdings/          Live valuation, sorting, totals and portfolio UI
    profile/           Account overview and persisted appearance preferences
test/                  Trading math, provider regressions and UI flows
```

- **Realtime quotes.** A single app-scoped Riverpod notifier staggers updates across the ten stocks. Each tick replaces one quote. Symbol-scoped selectors keep other rows from rebuilding. Symbol keys preserve the correct price subscription while rows move.
- **Order execution.** The controller reads the current LTP during submission, before it awaits storage, and checks the proposed fill against cash or quantity held. Buys reduce cash and add to cost basis. Sells credit cash and reduce cost basis proportionally. Fill price, cash, cost basis, order value and P&L use integer paise. Displayed average prices and percentages round at the boundary.
- **Live P&L.** Holdings derive their value from the same quote providers as the market and ticket. The summary adds each position's exact invested amount and marked value. The list changes order only when the sorted sequence of symbols changes.
- **Local storage.** `SharedPreferencesAsync` stores versioned JSON records. One account write contains cash, positions and orders together. A controller allows one write at a time and updates in-memory state after a successful save. Market quotes start a fresh simulated session on restart.

## Checks

```sh
flutter analyze
flutter test
```

The tests cover persisted appearance, market search and filters, exact decimal fills, partial and full sells, invalid quantities, concurrent submissions, storage failure and retry, watchlist editing and restoration, quote isolation at 100 ticks per second, live P&L reordering, and the buy/sell flow from the UI.
