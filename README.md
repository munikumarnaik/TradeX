# TradeX

A Flutter trading app with a mock realtime market feed: **Watchlists**, **Live Market**, a **Buy/Sell ticket**, and **Holdings** with live P&L. No backend and no setup:

```bash
flutter pub get && flutter run
```

Flutter stable (built and tested on 3.41). Dark, fintech-style UI. Tests: `flutter test` (25 tests) · lints: `flutter analyze` (clean).

## Screenshots

### Watchlist

<img src="docs/screenshots/watchlist.jpg" width="280" alt="Watchlist screen">

Multiple watchlists shown as tabs with their stock counts. Each row has the live price, the change against the previous close, a sparkline and a drag handle for reordering. **Add stocks** opens the stock picker, and the buttons at the top create a list or open the list options.

### Live Market

<img src="docs/screenshots/market.jpg" width="280" alt="Live market screen">

A live card for each of the 10 stocks. The market breadth panel shows how many are up or down, with the top gainer and top loser. The button at the top right opens the feed speed settings.

### Order Ticket

<img src="docs/screenshots/order_ticket.png" width="280" alt="Buy and sell order ticket">

Buy or sell at the market price. Enter a quantity, or use the ± buttons, the presets or **Max**. The order value and available balance are shown before you confirm.

### Holdings

<img src="docs/screenshots/holdings.jpg" width="280" alt="Holdings screen">

Portfolio summary with current value, invested amount, total P&L, available cash and allocation. Each position shows quantity, average cost, last price and P&L, and can be sorted by P&L, symbol or value.

### Orders

<img src="docs/screenshots/orders.png" width="280" alt="Order history screen">

History of buy and sell orders with quantity, price, total value and time, plus the current wallet balance.

## Features

| Feature | Where | Notes |
|---|---|---|
| Watchlists | `features/watchlist` | Multiple lists (create / rename / delete), stock picker, drag-to-reorder, swipe-to-remove with undo, empty states, persisted. Tap a row → ticket. |
| Live prices | `features/market` | Card grid for the 10 stocks, green/red flash per tick, live ticks/s counter. The ⚙ button sets the tick rate (1–20 per stock per second = up to 200 ticks/s) and resets the demo account. |
| Buy/Sell ticket | `features/ticket` | Live LTP and projected value, inline validation, Max / ± helpers, confirmation screen. Wallet, holdings and orders persist. |
| Holdings | `features/holdings` | Live LTP / value / P&L per row, totals header, sort by P&L (default, desc) / symbol / value. Tap a row → ticket. |
| Orders | `features/orders` | Persisted order history. |
| Intro | `features/intro` | Animated splash and 3-page onboarding on first launch (skipped afterwards); app shell with a floating nav bar in `features/shell`. |

You start with ₹10,00,000 of virtual cash.

## Architecture

```
lib/
├── core/          Money, formatters, theme, shared widgets (PriceFlash, QuoteBuilder…)
├── domain/        Pure Dart models + rules: Quote, Order, Holding, Watchlist, OrderValidator
├── data/
│   ├── market/        MarketFeed (mock feed) + StockCatalog (the 10 stocks)
│   └── repositories/  SharedPreferences persistence (JSON)
├── application/   ChangeNotifier controllers: PortfolioController, WatchlistController, ShellController
└── features/      One folder per screen: UI + (where needed) a view model
```

Dependencies point inward (`features → application → data/domain → core`); `domain` has no Flutter UI code. State management is `provider`; the only other packages are `shared_preferences` and `intl`.

### Key design decisions

- **Money is an integer count of paise** (`core/money.dart`). There are no `double`s in any money path, so there is no floating-point drift. Order value = `price.times(qty)` is exact. A holding stores its exact total cost, and average cost is derived (rounded half away from zero) for display only. Doubles appear only for percentages shown to the user.
- **One feed, one notifier per stock.** `MarketFeed` is the only source of prices. Every stock owns a `ValueNotifier<Quote>`, and widgets subscribe by *symbol* via `QuoteBuilder`, never by list index. As a result:
  - a tick rebuilds only the cells showing that symbol;
  - two watchlists holding the same stock show identical prices (same notifier);
  - reordering can't bind a row to another stock's price (rows are keyed `watchlistId/symbol`);
  - a removed stock's row is disposed and stops listening;
  - returning to a screen always shows the current price, because the feed runs for the app's lifetime.
- **Feed under load.** A single 20 ms timer pays out ticks from a time-based budget (`rate × stocks × elapsed`), so the configured rate holds even when the timer fires late, and elapsed time is capped to avoid bursts after a stall. Prices follow a mean-reverting random walk on the 5-paise tick grid within a ±10 % circuit band. The feed pauses while the app is backgrounded.
- **Holdings stay smooth and consistent.** Rows and the summary header listen to quotes directly; the list itself doesn't rebuild on ticks. `HoldingsViewModel` only *re-sorts* (throttled to 400 ms, so rows don't jump on every tick) and notifies only when the order changes. The header and the rows compute from the same `HoldingValuation`, so the total always equals the sum of the rows.
- **Orders are validated twice.** The ticket validates live against the current LTP; `PortfolioController.placeOrder` re-checks at submission using the price *at that instant*, because the price may have moved since the last frame.
- **Defensive persistence.** Stored data is sanitised on load (unknown symbols dropped; corrupt JSON falls back to defaults rather than crashing).

### Validation rules

Quantity must be a whole number ≥ 1 and ≤ 1,00,000. Fractional, negative, zero and non-numeric input is rejected with an inline message. Buy is blocked if `qty × LTP` exceeds the wallet balance; Sell is blocked above the held quantity (no short selling).

## Testing

- `test/domain_test.dart` – money precision, Indian formatting, cost-basis maths, summary = sum of rows, order validation.
- `test/application_test.dart` – feed invariants, buy/sell/average-cost/persistence, watchlist CRUD, reorder, undo and persistence.
- `test/app_flow_test.dart` – widget test: watchlist → ticket → validation errors → buy → confirmation → holdings.

## Suggested demo flow (walkthrough video)

1. **Watchlist**: switch lists, ⋮ → rename, drag a row's handle to reorder, swipe to remove (undo), *Add stocks*. Note HDFCBANK in both lists ticks identically.
2. **Market**: ⚙ → set 20 / s *stress* and watch the ticks/s counter and scroll.
3. **Ticket**: tap a stock; try `0`, `-3`, `1.5`, an over-balance quantity; buy.
4. **Holdings**: sort chips; buy another stock; sell everything in one to see it disappear; restart the app to see persistence.
