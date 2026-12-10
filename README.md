# 021Trade

A Flutter paper-trading app with Riverpod and live simulated quotes for 10 NSE stocks.

## Modules

On launch, the [splash screen](lib/utils/splash_screen.dart) displays `assets/images/app_logo.png` while the saved account and preferences load. The Dashboard opens automatically when startup is complete.

### 1. Dashboard

[`lib/screens/dashboard/`](lib/screens/dashboard/)

- View simulated NIFTY 50 and SENSEX benchmarks alongside live stock prices. The default Stress mode updates all 10 stocks every 200 ms, for 50 price updates per second. Choose Normal in Feed Settings to update all stocks every 1.5 seconds.
- Search the market by symbol or company name and filter for gainers or losers.
- Open a stock to explore its interactive price chart and start a Buy or Sell order.
- Check available cash and portfolio totals in the Wallet.

### 2. Watchlists

[`lib/screens/watchlist/`](lib/screens/watchlist/)

- Create, rename, switch between, and delete watchlists.
- Search for stocks, add or remove them, and drag to reorder each list.
- Follow live prices and daily changes. Tap a stock to open its order ticket.
- Saved watchlists and their stock order are restored after restart.

### 3. Holdings

[`lib/screens/holdings/`](lib/screens/holdings/)

- View invested amount, current portfolio value, and live profit or loss.
- Switch between Holdings and Positions to see share quantities, average purchase prices, and cost basis.
- Search holdings and sort by profit or loss, stock symbol, or current value. Tap a holding to trade it.

### 4. Orders

[`lib/screens/orders/`](lib/screens/orders/)

- Place simulated market orders using the current price. The order ticket checks available cash for buys and shares held for sells.
- Search order history, filter by status, and open receipts to see trade details.
- Filled orders update cash and holdings immediately. Order history is stored locally and restored after restart.

### 5. Profile

[`lib/screens/profile/`](lib/screens/profile/)

- Open Profile from the avatar on the Dashboard to view account and wallet details.
- Choose Light, Dark, or System default for the whole app.
- Hide or show available cash across Profile, Wallet, and Buy tickets. Theme and balance visibility are saved on the device.

## Market Feed & Performance Optimization

The application uses a centralized simulated market-data feed shared across all trading screens.

### Feed Configuration

- **Stress Mode (Default)** updates all 10 stocks every 200 ms, generating 50 individual stock price updates per second.
- **Normal Mode** updates all 10 stocks every 1.5 seconds.
- Update frequency is configurable through Feed Settings.

### Performance Optimizations

- Batched market data updates.
- Stock-specific Riverpod subscriptions.
- Selective widget rebuilds.
- Efficient reuse of historical chart data points.
- Optimized nearest-point lookup during chart interactions.
- Isolated chart repaint boundaries.
- Lightweight 150 ms price flash animations.
- Integer-based monetary calculations to avoid floating-point precision errors.

### Testing & Verification

- Flutter static analysis found no issues.
- All 19 automated tests passed.
- Holdings scrolling was tested with all 10 stocks.
- Market scrolling and interactive 1D chart dragging were tested on an Android emulator using a profile build.
- No crashes were observed during emulator testing.

### Run Analysis & Tests

```sh
flutter analyze
flutter test
```

## Run the app

Use the Flutter SDK with Dart 3.12.2 or later. From the project root, install dependencies.

```sh
flutter pub get
```

- **Chrome** — `flutter run -d chrome`
- **Windows** — `flutter run -d windows` with the Windows desktop toolchain installed.
- **Android** — Start an emulator or connect a device, then run `flutter run`.


