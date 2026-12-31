# Wickwise tools reference

The `wickwise` MCP server bundled with this plugin offers these 42 tools to Claude. Four more are used only by the chart app and Claude never calls them: `chart_command` (the user's own toolbar actions), `chart_picture`, `chart_footprint` and `chart_book` (what the chart in the chat sends for `look_at_chart`, `get_footprint` and the order book reads).

Shared shapes:

- **Market**: `{ "venue": "binance", "type": "spot" | "usdm", "symbol": "BTCUSDT" }`. The symbol is 2 to 30 uppercase letters or digits.
- **Interval**: `1m 3m 5m 15m 30m 1h 2h 4h 6h 8h 12h 1d 3d 1w 1M`.
- **Time**: unix seconds, integers. A time that a tool writes out in words is UTC.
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
| `set_view` | `chartId`, optional `market`, `interval`, `range`, `style`, `footprint` | A new market clears drawings, the summary, stories, comments and book alerts; `spot` drops derivatives panes. `style`: `candles`, `heikin_ashi`, `renko` or `footprint`. `footprint`: `{ ratio: 2 \| 3 \| 4, zones, valueArea, summary }`, what a footprint marks |
| `set_colours` | `chartId`, optional `template` (`wickwise`, `classic`, `colour_blind`, `red_up`, `mono`), `background` (`dark`, `dim`, `light`), `hollowUp`, `grid`, `up`, `down`, `backgroundColour`, `gridColour`, `axis` (`#rrggbb`), `reset` | Only when the user asks; what is left out stays |
| `add_pane` | `chartId`, `pane` | See pane below |
| `remove_pane` | `chartId`, `id` | Destructive; removes the drawings on that pane too |
| `list_drawings` | `chartId`, optional `ink` (`claude` or `user`) | Drawings with ids and coordinates |
| `snapshot_chart` | `chartId` | Text summary: price in view, panes, indicators, stories, comments, the order book and its alerts, every drawing relative to the last close |
| `look_at_chart` | `chartId` | A picture of the chart as the user sees it, to check how it looks; never read numbers from it. Needs the chart open in the chat |

Every chart tool that changes the chart returns the full chart state. A chart holds at most 500 drawings and 8 panes. Charts untouched for 7 days are dropped.

### Pane

`{ "id": "oi", "metric": "open_interest", "interval": "1h", "height": 1 }`

- `id`: 1 to 40 lowercase letters, digits, `_` or `-`, unique on the chart, not `main` (the price pane).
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

`draw` also takes `story`, the letter (`A` to `D`) of a story made first with `set_story`, which the new drawings join.

Example, a `draw` call with these arguments:

- `chartId`: the id from `open_chart`
- `drawings`:
  - `{"kind": "hline", "price": 98420, "label": "Range high 98.4k", "detail": "Rejected three times since 18 Dec."}`
  - `{"kind": "zone", "top": 95200, "bottom": 94100, "from": 1797800400, "label": "Demand 94.1-95.2k", "detail": "Each dip into this band was bought within two bars."}`
  - `{"kind": "hline", "pane": "oi", "price": 4940000000, "label": "OI floor 4.94B", "detail": "Open interest has not closed below this since the flush."}`
- `summary`: `"BTC is ranging between 94.1k and 98.4k while open interest rebuilds from its floor."`

## Indicators and patterns

| Tool | Arguments | Notes |
| --- | --- | --- |
| `add_indicator` | `chartId`, `kind`, optional `settings`, `color` (`blue`, `amber`, `pink`, `cyan`, `olive`), `id` | At most 16 on a chart. Those on price draw over the candles, the rest get a pane of their own |
| `update_indicator` | `chartId`, `id`, optional `settings`, `color` | Settings left out stay |
| `remove_indicator` | `chartId`, `id` | |
| `get_indicator` | `market`, `interval`, `kind`, optional `settings`, `to`, `limit` (120, max 500) | CSV: time, close, one column per output, oldest first. No chart needed |
| `get_patterns` | `chartId`, or `market` and `interval`; optional `kinds`, `finished` (false), `minQuality` (50), `swing` (`small`, `medium`, `large`), `from` | Patterns in the last 1000 closed candles with status, quality and reasons, swings, edges, breakout, target and the price that proves them wrong. Newest first, at most 20 |

Indicator kinds and their settings (defaults, ranges):

| `kind` | Where | Outputs | Settings |
| --- | --- | --- | --- |
| `sma`, `ema`, `vwma` | price | `value` | `length` 20 (1-500) |
| `vwap` | price | `value` | `days` 1 (1-31): since 00:00 UTC, or since Monday with 7 |
| `bollinger_bands` | price | `upper`, `middle`, `lower` | `length` 20, `multiplier` 2 (0.1-20) |
| `keltner_channel` | price | `upper`, `middle`, `lower` | `length` 20, `multiplier` 2, `atr_length` 10 |
| `donchian_channel` | price | `upper`, `middle`, `lower` | `length` 20 |
| `supertrend` | price | `up`, `down` | `length` 10, `multiplier` 3 |
| `volume_profile` | price | none | `value_area` 70 (10-100), `width` 25 (5-80), `row` 6 (2-40), `split` true, `left` false |
| `chart_patterns` | price | none | `min_quality` 60, `forming`, `targets`, `finished`, `small`, `medium`, `large`, and one switch per family |
| `rsi` | own pane | `value` | `length` 14 |
| `stochastic_rsi` | own pane | `k`, `d` | `rsi_length` 14, `stoch_length` 14, `k` 3, `d` 3 |
| `macd` | own pane | `macd`, `signal`, `histogram` | `fast` 12, `slow` 26, `signal` 9 |
| `awesome_oscillator` | own pane | `value` | `fast` 5, `slow` 34: the fast average of the candles' midpoints minus the slow one. Bars are green when higher than the bar before, red when lower |
| `atr` | own pane | `value` | `length` 14 |
| `adx` | own pane | `adx`, `plus`, `minus` | `length` 14, `smoothing` 14 |

A chart has at most one `volume_profile` and one `chart_patterns`.

## Stories and comments

| Tool | Arguments | Notes |
| --- | --- | --- |
| `set_story` | `chartId`, optional `id` (`A` to `D`), `name` (60), `bias` (`long`, `short`, `watch`), `thesis` (400), `kills` (`{ price?, rule? }`), `order` (drawing ids, 50), `plan` (one `rr` drawing id) | Makes or changes one read of the chart. Left out, a new story takes the next free letter; what is left out stays |
| `remove_story` | `chartId`, `id` | Its drawings stay, loose |
| `read_comments` | `chartId`, optional `waiting` (false) | The user's pins on a candle, a stretch or a drawing, with the candle's numbers and what was said |
| `answer_comment` | `chartId`, `id`, `text` (1 to 2000) | Shows in a small card beside the pin: one to four short sentences |
| `resolve_comment` | `chartId`, `id` | Destructive: takes the comment off the chart |

## Bar replay

| Tool | Arguments | Notes |
| --- | --- | --- |
| `replay` | `chartId`, `action` (`start`, `random`, `step`, `play`, `pause`, `stop`), optional `at` (for `start`), `candles` (-500 to 500, for `step`), `speed` (1, 3 or 10, for `play`) | While a replay is on, read market data only up to its time (set `to`) and never say what came after |

## Pictures and pages

| Tool | Arguments | Notes |
| --- | --- | --- |
| `take_picture` | `chartId`, optional `shape` (`wide`, `square`, `tall`), `mark` (true) | Opens a card for the user to copy or save a picture. Only when they ask |
| `freeze_chart` | `chartId`, optional `intervals` (4 at most) | Keeps the chart as it is now for a page; returns its id and drawing numbers |
| `write_page` | `chartId`, `name` (lowercase-with-hyphens), `title` (120), `html`, optional `css`, `mark` | A page with frozen charts (`<wick-chart chart="ID"></wick-chart>`, `<wick-size chart="ID"></wick-size>`, `<wick-signals chart="ID"></wick-signals>`, `<wick-marks chart="ID"></wick-marks>`, `data-step="N"`). No scripts, images or anything loaded. The same `name` makes a new version, at the same link. Where Wickwise hosts pages, the page is hosted at a link of its own, private to the user: signed in, it answers with the link; signed out, it says to call `host_page` |
| `pages` | `chartId`, `action` (`list`, `read`, `delete`), `name` for `read` and `delete` | The pages written of this chart |
| `host_page` | `chartId`, `name` (as `write_page` took it) | Hosts the page at its link on Wickwise, made by the chart in the chat; asks the user to sign in first. Call it when `write_page` says so. Starts private; the user changes that on the page |
| `hosted_pages` | none | The user's hosted pages: name, title, link, public or not, version |

## Footprint and order book

| Tool | Arguments | Notes |
| --- | --- | --- |
| `get_footprint` | `chartId`, optional `from`, `to`, `ratio` (1.5 to 10) | Needs `set_view` `style: "footprint"` and the chart open in the chat. Per candle: delta, volume, point of control, value area, diagonal imbalances, stacks and whether price came back. At most 60 candles |
| `set_book` | `chartId`, optional `on`, `heatmap`, `depth`, `dots` (`off`, `big`, `more`), `labels`, `imbalance`, `contrast` (`auto`, `low`, `high`) | Shows the order book on a `usdm` chart. What is left out stays |
| `get_book` | `chartId` | Best bid and ask, spread, size within 0.1, 0.5 and 1%, queue imbalance, imbalance over 10 rows, weighted mid, standing walls, behaviour, and the book alerts |
| `get_book_events` | `chartId`, optional `from`, `to` | Walls and how they ended, absorption, sweeps; newest first, the last 30 minutes at most, since `watched_since` |
| `get_flow` | `chartId`, optional `minutes` (1, 5, 10 or 30; 10) | Order flow imbalance and its fit, markouts, signed buckets, resilience |
| `set_book_alert` | `chartId`, `words` (200), optional `label` (80), `id` (to replace) | Book words such as `pulled @wall-1`, `sweep sell ≥ 5 levels through @zone`, `imbalance 10 levels > 0.6 for 15s`, `absorb ≥ 30 BTC at @retest`, `wall ask ≥ 200 BTC at 47_000`. Drawings by label or id. At most 20 |
| `remove_book_alert` | `chartId`, `id` | |

The order book exists only on `usdm`, live from Binance while the chart is open in the chat: its past starts when it is turned on.

## Account (needs sign-in)

| Tool | Arguments | Notes |
| --- | --- | --- |
| `save_chart` | `chartId` | Saves the chart's drawings for its market to the user's Wickwise account |
| `list_saved_charts` | none | Markets with saved drawings and how many |

Both need the `playbook` scope. `host_page` and `hosted_pages` need the `pages` scope, and are there only where Wickwise hosts pages. The order book tools (`set_book`, `get_book`, `get_book_events`, `get_flow`, `set_book_alert`, `remove_book_alert`) need the `book` scope. Without a Wickwise sign-in the server answers with a sign-in challenge, and the client offers the user a Wickwise sign-in. Every other tool works without an account.
