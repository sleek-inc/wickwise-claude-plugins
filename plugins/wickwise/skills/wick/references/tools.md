# Wickwise tools reference

The `wickwise` MCP server at `https://app.trywickwise.com/mcp` offers these tools to Claude. A 19th tool, `chart_command`, is used only by the chart app for the user's own toolbar actions; Claude never calls it.

Shared shapes:

- **Market**: `{ "venue": "binance", "type": "spot" | "usdm", "symbol": "BTCUSDT" }`. The symbol matches `^[A-Z0-9]{2,30}$`.
- **Interval**: `1m 3m 5m 15m 30m 1h 2h 4h 6h 8h 12h 1d 3d 1w 1M`.
- **Time**: unix seconds, integers.
- **chartId**: the string `open_chart` returned, 1 to 64 characters.
- **userAsked**: `true` only when the user asked in this chat to change their own drawing. Defaults to `false`.

## Market data (read only)

| Tool | Arguments | Returns |
| --- | --- | --- |
| `list_symbols` | `market`: `spot` or `usdm` | Every symbol of that market with tick and step sizes |
| `get_ticker` | `market` | Best bid, ask, last price and time; mark price on `usdm` |
| `get_candles` | `market`, `interval`, optional `from`, `to`, `limit` (1 to 5000) | OHLCV candles, oldest first; without `from`/`to` the latest `limit` |
| `get_series` | `key`: `{ venue, market, symbol, metric, interval }`, optional `from`, `to`, `limit` (1 to 5000) | `{ time, value }` points, oldest first |
| `get_liquidations` | `market` (`usdm`), optional `from`, `to`, `limit` (1 to 5000) | Forced liquidation events with side and notional, oldest first |
| `scan_derivatives` | `by`, optional `interval` (1h), `lookback` (24, max 500), `symbols` (up to 30), `order` (`desc`), `limit` (10, max 30) | Ranked rows `{ symbol, value, detail }` and the `skipped` symbols |

Note that `get_series` names the market type `market` inside `key`, while the other tools take a whole `market` object.

### Metrics for `get_series` and panes

| Metric | Markets | Notes |
| --- | --- | --- |
| `volume` | spot, usdm | From candles |
| `cvd` | spot, usdm | Cumulative volume delta from the candles' taker buy volume, counted from 0 at the first bar of the window, any interval |
| `open_interest`, `open_interest_value` | usdm | Contracts and USD value. Statistics: `5m` to `1d`, last ~30 days |
| `long_short_account_ratio` | usdm | All accounts. Statistics: `5m` to `1d`, last ~30 days |
| `top_long_short_account_ratio`, `top_long_short_position_ratio` | usdm | Top traders by accounts and by positions. Statistics |
| `taker_buy_sell_ratio` | usdm | Taker buy over sell volume. Statistics |
| `basis` | usdm | Perpetual basis. Statistics |
| `funding_rate` | usdm | Funding history; a rate of `0.0001` is 0.01% |
| `predicted_funding` | usdm | One point: the current predicted rate |
| `mark_price`, `index_price`, `premium` | usdm | Kline closes |
| `liquidations_long`, `liquidations_short` | usdm | Liquidated notional per bar, from Wickwise's recorder |

"Statistics" means Binance's futures statistics, which accept only `5m 15m 30m 1h 2h 4h 6h 12h 1d` (another interval fails with "Binance statistics support periods 5m-1d") and keep about 30 days (an older window returns no points). A derivatives metric on `spot` fails validation.

## Chart

| Tool | Arguments | Notes |
| --- | --- | --- |
| `open_chart` | `market`, optional `interval` (1h), `panes` (up to 8), `range` `{ from, to }` | Returns `chartId`, the chart state and a text summary. Loads the user's saved drawings for that market when they are signed in |
| `draw` | `chartId`, `drawings` (1 to 50), optional `summary` (1 to 600 characters) | Adds drawings in Claude's ink; `summary` replaces the previous read |
| `set_summary` | `chartId`, `summary` (string or `null`) | `null` clears it |
| `update_drawing` | `chartId`, `id`, `drawing` (whole drawing, same kind), optional `userAsked` | Replaces the drawing; a locked drawing must be unlocked first |
| `remove_drawing` | `chartId`, `ids` (1 to 500), optional `userAsked` | Destructive; locked drawings cannot be removed |
| `set_view` | `chartId`, optional `market`, `interval`, `range` | A new market clears drawings and the summary; `spot` drops derivatives panes |
| `add_pane` | `chartId`, `pane` | See pane below |
| `remove_pane` | `chartId`, `id` | Destructive; removes the drawings on that pane too |
| `list_drawings` | `chartId`, optional `ink` (`claude` or `user`) | Drawings with ids and coordinates |
| `snapshot_chart` | `chartId` | Text summary: price in view, panes, every drawing relative to the last close |

Every chart tool that changes the chart returns the full chart state. A chart holds at most 500 drawings and 8 panes. Charts untouched for 7 days are dropped.

### Pane

`{ "id": "oi", "metric": "open_interest", "interval": "1h", "height": 1 }`

- `id`: `^[a-z0-9_-]{1,40}$`, unique on the chart, not `main` (the price pane).
- `metric`: any metric in the table above.
- `interval` (optional): the pane's own interval; defaults to the chart's. Use it to keep a statistics metric on `5m` to `1d` while price shows another interval.
- `height` (optional): relative height, above 0 and at most 10, default 1. The price pane is 3.

### Drawings

Every drawing takes these optional fields:

- `label`: the chip text, under about 32 characters (max 200).
- `detail`: why it matters, a sentence or two (max 1000).
- `pane`: the pane id to draw on; omitted means the price pane.
- `locked`: `true` keeps the drawing from being moved or removed until unlocked. Default `false`.

A point is `{ "time": <unix seconds>, "price": <number> }`.

| `kind` | Required | Optional |
| --- | --- | --- |
| `hline` | `price` | |
| `trendline` | `a`, `b` (points) | `extend`: `none` (default), `left`, `right`, `both` |
| `ray` | `a`, `b` (points) | |
| `range` | `from`, `to` (times) | |
| `zone` | `top`, `bottom` (prices) | `from`, `to` (times) |
| `fib` | `a`, `b` (points) | `levels`, default `[0, 0.236, 0.382, 0.5, 0.618, 0.786, 1]` |
| `rr` | `side` (`long` or `short`), `entry`, `stop`, `target`, `from` | `to` |
| `note` | `at` (point), `text` (1 to 2000 characters; the first line is the chip) | |

Example:

```json
{
  "chartId": "<from open_chart>",
  "drawings": [
    { "kind": "hline", "price": 98420, "label": "Range high 98.4k", "detail": "Rejected three times since 18 Dec." },
    { "kind": "zone", "top": 95200, "bottom": 94100, "from": 1797800400, "label": "Demand 94.1-95.2k", "detail": "Each dip into this band was bought within two bars." },
    { "kind": "hline", "pane": "oi", "price": 4940000000, "label": "OI floor $4.94B", "detail": "Open interest has not closed below this since the flush." }
  ],
  "summary": "BTC is ranging between 94.1k and 98.4k while open interest rebuilds from its floor."
}
```

## Account (needs sign-in)

| Tool | Arguments | Notes |
| --- | --- | --- |
| `save_chart` | `chartId` | Saves the chart's drawings for its market to the user's Wickwise account |
| `list_saved_charts` | none | Markets with saved drawings and how many |

Both need the `playbook` scope. Without a Wickwise sign-in the server answers with a sign-in challenge, and the client offers the user a Wickwise sign-in. Every other tool works without an account.
