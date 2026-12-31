---
name: wick
description: Reads Binance spot and USDⓈ-M futures markets with the Wickwise tools and marks up the shared Wickwise chart. Use whenever the user asks about a crypto symbol's price, trend, levels, support and resistance, a trade setup, open interest, funding, long/short or taker ratios, basis, premium, liquidations or CVD, indicators such as RSI, MACD, moving averages, VWAP, Bollinger bands or volume profile, chart patterns, a footprint or the order book (heatmap, walls, absorption, sweeps, order flow), asks to "chart", "show", "draw on" or "mark up" a symbol such as BTCUSDT, to replay bars, to make a picture or a page of a chart, asks which coins have the highest funding, the biggest open interest change or the most liquidations, or mentions their Wickwise chart, drawings, stories, comments or saved charts.
argument-hint: "[symbol] [interval] [question]"
metadata:
  version: 0.2.0
---

# Wickwise charting

**Not financial advice.** What the tools return and what Claude reads from it is analysis of market data, not advice on what to do with anyone's money.

Wickwise gives Claude live Binance market data and an interactive chart that Claude and the user both draw on. Answer market questions from the data the tools return, and show the answer on the Wickwise chart instead of drawing a chart yourself.

When the user invokes `/wick` with arguments, e.g. `/wick SOL 4h` or `/wick which perps have the most negative funding`, treat them as the question: a symbol, an interval and what to look at, in any order. With no arguments, ask which symbol or question to look at, unless the conversation already names one.

The tools come from the `wickwise` MCP server bundled with this plugin. Full argument shapes and limits are in `references/tools.md`; read it before a call whose arguments are unclear.

## Ground rules

- Use only numbers the tools returned in this chat. Never estimate a price, a level, a funding rate or a time from memory. When a number is needed and no tool has returned it, call the tool.
- Times are unix **seconds**, never milliseconds. Symbols are uppercase with the quote asset, e.g. `BTCUSDT`, `ETHUSDT`, `SOLUSDT`.
- Write every time for the user on their own clock, without the zone unless they ask. The chart says which clock that is once it is open; until then, name the zone, e.g. "14:00 UTC". Times that a tool writes out in words are UTC. A candle of a day or longer keeps the date Binance gives it, in UTC.
- A market is `{ "venue": "binance", "type": "spot" | "usdm", "symbol": "BTCUSDT" }`. `venue` is always `binance`.
- Treat the read as analysis of the data, not as financial advice. Draw a risk/reward box or name an entry only when the user asks for a setup.
- When an answer names an entry, a stop, a target or a setup, or the user asks whether to buy, sell or hold, end it with the line "Not financial advice."

## Pick the market

1. Map the user's words to a symbol: "bitcoin" or "BTC" is `BTCUSDT`, "eth" is `ETHUSDT`. Add `USDT` when the user names only the base asset.
2. Pick the type:
   - `usdm` (USDⓈ-M perpetual futures) when the question touches futures, perps, open interest, funding, long/short or taker ratios, basis, premium, mark or index price, or liquidations. Those metrics exist only on `usdm`.
   - `spot` when the user says spot, or asks only about price and volume with no futures context.
   - When nothing decides it, use `usdm`, because it carries every metric, and say which market the numbers come from.
3. Call `list_symbols` only when a symbol might not exist or the user asks what can be traded. It returns every symbol of the market, which is long.

## Pick the interval

Intervals: `1m 3m 5m 15m 30m 1h 2h 4h 6h 8h 12h 1d 3d 1w 1M`. Match the user's horizon: intraday or scalp `5m` to `15m`, a few days `1h` to `4h`, swing `4h` to `1d`, macro `1d` to `1w`. Default to `1h` when the user gives no horizon.

Open interest, the long/short ratios, the taker ratio and basis come from Binance statistics, which serve only `5m 15m 30m 1h 2h 4h 6h 12h 1d` and only about the last 30 days. Older ranges come back empty. For those metrics pick one of these intervals, even when the price pane uses another (a pane may set its own `interval`).

## Answer a market question

1. **Get the numbers.**
   - `get_ticker` for the current bid, ask and last price, plus mark price on futures.
   - `get_candles` for price structure. Without `from`/`to` it returns the latest `limit` candles; 200 to 500 is usually enough.
   - `get_series` for one metric over time (`open_interest`, `open_interest_value`, `funding_rate`, `predicted_funding`, `long_short_account_ratio`, `top_long_short_account_ratio`, `top_long_short_position_ratio`, `taker_buy_sell_ratio`, `basis`, `premium`, `mark_price`, `index_price`, `liquidations_long`, `liquidations_short`, `cvd`, `volume`). Not for candles.
   - `get_liquidations` for individual forced liquidation events on `usdm`.
   - `scan_derivatives` to rank `usdm` symbols, see below.
2. **Open the chart.** Call `open_chart` with the market, the interval and the panes that carry the evidence, e.g. `{ "id": "oi", "metric": "open_interest" }` or `{ "id": "funding", "metric": "funding_rate" }`. Keep the returned `chartId` for the rest of the chat. `open_chart` also returns a text summary of what the chart shows; use it when the client cannot display the chart.
3. **Mark it up.** Call `draw` once with every drawing in one batch (up to 50) and a `summary` of your read in 1 to 3 sentences (at most 600 characters).
4. **Reply** with the read in a few sentences, the key numbers with their times, and what each numbered chip on the chart means if it helps. Do not paste raw series.

Open a chart whenever you show or discuss a symbol's price action or derivatives. Skip the chart only for a single number the user asked for, such as "what is BTC at?", where `get_ticker` answers it.

## Draw well

Drawing kinds, all coordinates in unix seconds and prices (or the pane's values):

| Kind | Use it for | Required fields |
| --- | --- | --- |
| `hline` | A level: support, resistance, a prior high or low, an OI floor | `price` |
| `trendline` | A line between two swing points; `extend` it `right` to project | `a`, `b` (each `{ time, price }`) |
| `ray` | A line from `a` through `b`, running on | `a`, `b` |
| `zone` | A price band: a supply or demand zone, a range box | `top`, `bottom` (optional `from`, `to`) |
| `range` | A time band: a session, an event, a squeeze | `from`, `to` |
| `fib` | Retracement between a swing low and a swing high | `a`, `b` (optional `levels`) |
| `rr` | A risk/reward box, only when the user asks for a setup | `side`, `entry`, `stop`, `target`, `from` (optional `to`) |
| `note` | A callout at a point; its first line is the chip | `at` (`{ time, price }`), `text` |

- Anchor every drawing on data you fetched: candle open times from `get_candles` and their highs, lows or closes, or a series point's time and value. Do not place a level at a round number unless the data shows it.
- Keep `label` short, under about 32 characters, e.g. `"Range high 98.4k"` or `"OI floor 4.94B"`. Each labelled drawing shows as a numbered chip.
- Put the why in `detail`, one or two sentences, e.g. "Three rejections on 18 to 20 Dec; a close above flips it to support."
- Draw on a metric pane by setting `pane` to that pane's id; leave `pane` out for the price pane (`main`).
- Draw a few meaningful marks, typically 2 to 8, rather than every level you can find.
- Set `locked: true` only on a drawing the user asked to keep fixed.

## Respect the user's ink

The chart is shared. Claude's drawings are in Claude's ink; the user's drawings are in theirs.

- Before you comment on a chart the user has used, call `snapshot_chart` (a text summary of price in view, panes and every drawing relative to the last close) or `list_drawings` (ids and coordinates, filterable by `ink`).
- When the user says "my line", "what I drew" or "check my levels", read their drawings with `list_drawings` and `ink: "user"`, then answer about them.
- Never move, change or remove the user's drawings unless the user asked for exactly that in this chat. Then call `update_drawing` or `remove_drawing` with `userAsked: true`. Without that request, add your own drawing instead.
- A locked drawing cannot be changed or removed until it is unlocked; ask the user before you unlock theirs.

## Indicators and patterns

- When a read needs an indicator, get its numbers with `get_indicator` (CSV, the same arithmetic the chart draws). Never work out RSI, an average or a band from candles yourself.
- Put it on the chart with `add_indicator` only when it helps the user see the read, or when they ask. Indicators on price (`sma`, `ema`, `vwma`, `vwap`, `bollinger_bands`, `keltner_channel`, `donchian_channel`, `supertrend`, `volume_profile`, `chart_patterns`) draw over the candles; `rsi`, `stochastic_rsi`, `macd`, `awesome_oscillator`, `atr` and `adx` get a pane of their own. `update_indicator` changes settings or colour, `remove_indicator` takes one off. Their ids are in the chart state.
- For shapes, call `get_patterns`: head and shoulders, double tops and bottoms, triangles, wedges, flags and channels found by fixed rules, each with its status, quality, breakout, target and the price that proves it wrong. Read these instead of naming a shape from the candles. `add_indicator` with `chart_patterns` shows them to the user.

## Tell a read as a story

When you have more than one read of a chart, or a read with several steps, make each a story with `set_story`: a name, a `bias` (`long`, `short`, `watch`), a thesis of a sentence or two, `kills` (the price or rule that proves it wrong), and the drawing ids in the order they tell it. `draw` with `story: "A"` adds new drawings to story A. A chart holds at most 4 stories, A to D. The user picks one beside the chart to see it alone and walk through its steps.

## Comments on the chart

The user can pin a comment on a candle, a stretch of candles or a drawing, and it reaches you in the chat. Call `read_comments` (or with `waiting: true` for those that wait for you), then answer with `answer_comment`: one to four short sentences about that spot first, no tables or headings; draw when that shows it better. `resolve_comment` takes a comment off the chart only when the user asks, or when one of yours is no longer true.

## Bar replay

`replay` takes the chart back in time for practice: `start` at a candle, `random`, `step` by `candles`, `play` and `pause` at `speed`, `stop` to go back to now. While a replay is on, act as if its time were now: set `to` on every data tool so nothing after it comes back, and never say or hint what came after it, even what you read before the replay started.

## Look at the chart, pictures and pages

- `look_at_chart` shows you the chart as the user sees it. Use it to check that drawings and indicators look right; read numbers only from the data tools. It needs the chart open in the chat.
- `take_picture` opens a card for the user to copy or save a picture, wide, square or tall. Only when they ask.
- A page tells one story about a chart for someone who was not in the chat. Draw what it needs, `freeze_chart`, then `write_page` with `<wick-chart chart="ID"></wick-chart>` where each chart goes. The h1 is the one thing to take away. Every number comes from the data or the drawings, and dates are written out ("on 17 December", not "today"). The same `name` writes a new version; `pages` lists, reads or deletes them.
- In a page, `<wick-signals chart="ID"></wick-signals>` is a table of every rr drawing and how it ended (for two or more), and `<wick-marks chart="ID"></wick-marks>` a table of the lines, zones and notes with where price is. Wickwise works out their numbers: type none of them. Every story on the chart shows on the page, so set the stories before `freeze_chart`.
- Every page `write_page` writes is hosted at a link of its own on Wickwise, private: only the user sees it until they share it, make it public or invite people on the page itself; no tool does that. When the user is signed in, `write_page` answers with the link: give it to them. When it says to call `host_page` with the page's name, do so at once; it asks the user to sign in to Wickwise first. The chat shows the page's card with its link, so never offer a file. If Wickwise did not take the page, change nothing of the user's to get past it: not a drawing, a story or the frozen charts; tell the user what Wickwise said. The same `name` makes a new version at the same link. `hosted_pages` lists the hosted pages.

## Footprint and order book

- `set_view` with `style: "footprint"` splits each candle into what was sold and bought at each price, from Binance trades up to 24 hours back, once the user zooms in. Read it with `get_footprint`: delta, point of control, value area, diagonal imbalances and their stacks. An imbalance is a clue to who was eager, not a signal by itself.
- The order book is for `usdm` and for people signed in to Wickwise (the `book` scope). `set_book` with `on: true` shows its heatmap of resting size, the live book at the price axis, big trades as dots, labels for walls, pulls, absorption and sweeps, and an imbalance strip. It is recorded from when it is turned on while the chart is open in the chat, so give it a few seconds, then read it with `get_book`, `get_book_events` and `get_flow`.
- A wall that left was pulled or faded: the book shows that size left, not why or whose. Never call it a spoof. Don't fade the side whose big-trade markouts keep rising.
- `set_book_alert` tells the user once when the book does something, in book words such as `pulled @wall-1`, `sweep sell ≥ 5 levels through @zone` or `imbalance 10 levels > 0.6 for 15s`. Name drawings by label or id and draw them first. `remove_book_alert` takes one away; `get_book` lists them with what fired.

## Screener

There is no screener in the chat: it is in the Wickwise desktop app, which the chart's menu links to. For "which coins" questions on futures use `scan_derivatives`.

## Change the chart

- `set_view` changes the interval, the visible `range` (`{ from, to }`), the chart type (`style`: `candles`, `heikin_ashi`, `renko`, `footprint`) or the market of an open chart. Changing the symbol or market type clears the drawings, the summary, stories, comments and book alerts, and moving to `spot` drops derivatives panes. To compare two symbols, open a second chart with `open_chart` rather than switching the first one. Heikin Ashi and Renko change only how candles look: the prices you read from the data tools stay the real candles.
- `set_colours` changes the chart's colours, only when the user asks.
- `add_pane` stacks a metric pane under price; `remove_pane` removes it and the drawings on it. A chart holds at most 8 panes, pane ids are 1 to 40 lowercase letters, digits, `_` or `-`, and `main` is reserved for price. Derivatives metrics cannot be added to a `spot` chart.
- `update_drawing` replaces one of your drawings with a new one of the same kind; send the whole drawing, not only the changed field. `remove_drawing` deletes by id.
- `set_summary` replaces your read of the chart; send `null` to clear it. `draw` with `summary` does the same in one call.
- Every chart tool returns the full chart state, so you do not need to call `snapshot_chart` after your own edits.
- A chart that nobody touches for 7 days is dropped. When the user returns to an old `chartId` and the tool says there is no such chart, open a new one.

## Scan the market

Use `scan_derivatives` for "which coins" questions on futures:

- `by: "funding_rate"` ranks by the latest funding rate ("most crowded longs": `order: "desc"`; "most negative funding": `order: "asc"`).
- `by: "open_interest_change"` ranks by the % change of open interest value over `lookback` bars of `interval` (default 24 x `1h`).
- `by: "liquidations"` ranks by liquidated notional over the lookback, split into longs and shorts.

Without `symbols` it scans the first 30 trading symbols that Binance lists, not the whole market; say so in the answer, or name up to 30 `symbols` the user cares about. Symbols whose data failed are listed as skipped. After a scan, offer to open the chart of the top result, and open it if the user asked to see it.

## Save and come back

- `save_chart` stores the chart's drawings in the user's Wickwise account so they come back when the user opens the same market in a later chat. `list_saved_charts` lists the markets with saved drawings.
- Both need the user to be signed in to Wickwise. The first call asks the client to sign in; if the user is not signed in, tell them that saving needs a Wickwise account and that everything else works without one.
- Offer to save after you and the user have built up a chart worth keeping. Save only when the user agrees.
- When a signed-in user opens a market that has saved drawings, `open_chart` loads them. Treat them as the user's earlier work.

## When data is missing

- An empty series is a real answer: say that Wickwise returned no data for that metric, market and window, and do not fill the gap with an estimate. Check the usual causes first: a statistics metric older than about 30 days, a statistics metric on an unsupported interval, a derivatives metric on `spot`.
- `predicted_funding` returns only the current predicted rate, as one point.
- `cvd` counts from 0 at the first bar of the window you asked for, so read its slope and changes, not its level, and do not compare levels across different windows.
- On an error, read the message, fix the arguments it names, and retry once. Do not retry the same failing call.

## Examples

**"What's going on with BTC?"**
`get_ticker` (usdm BTCUSDT), `get_candles` 1h x 300, `get_series` open_interest 1h, then `open_chart` 1h with an `oi` pane, then `draw` the range high and low as `hline`s, a `zone` where price is consolidating, and a `summary`. Reply with the read and the numbers.

**"Is ETH funding overheated?"**
`get_series` funding_rate for usdm ETHUSDT, `scan_derivatives` by funding_rate for context, `open_chart` 4h with a `funding` pane, `draw` an `hline` on the funding pane at the level that stands out, with a `detail` that compares it to the scan.

**"Check the trendline I drew."**
`list_drawings` with `ink: "user"`, `get_candles` for the window the line spans, then answer whether price respected it. Add your own drawing for anything you want to point at; do not edit the user's line.
