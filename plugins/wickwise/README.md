# Wickwise plugin

Wickwise for Claude: live Binance spot and USDⓈ-M futures market data, derivatives data (open
interest, funding, long/short and taker ratios, basis, premium, liquidations, CVD) and an
interactive chart that Claude and you both draw on.

**Not financial advice.** Wickwise and Claude read the market data and mark up the chart; what you
buy, sell or hold is your own decision.

## Install

```
/plugin install wickwise --marketplace sleek-inc/wickwise-claude-plugins
```

In Claude Desktop: **Plugins**, **Add marketplace**, **GitHub repo**,
`sleek-inc/wickwise-claude-plugins`, then install **wickwise**.

## What it adds

| Component | What it does |
| --- | --- |
| MCP server `wickwise` | Connects Claude to `https://app.trywickwise.com/mcp` over streamable HTTP |
| Skill `/wick` | Tells Claude how to use the Wickwise tools: picking the market and interval, opening the chart, drawing levels with short labels and an explanation, respecting your drawings, indicators and patterns, stories, comments, bar replay, pictures and pages, the footprint and the order book, scanning futures, saving charts |

## Tools

Market data: `list_symbols`, `get_ticker`, `get_candles`, `get_series`, `get_liquidations`,
`scan_derivatives`.

Chart: `open_chart`, `draw`, `set_summary`, `update_drawing`, `remove_drawing`, `set_view`,
`set_colours`, `add_pane`, `remove_pane`, `list_drawings`, `snapshot_chart`, `look_at_chart`.

Indicators and patterns: `add_indicator`, `update_indicator`, `remove_indicator`,
`get_indicator`, `get_patterns`.

Stories, comments and replay: `set_story`, `remove_story`, `read_comments`, `answer_comment`,
`resolve_comment`, `replay`.

Pictures and pages: `take_picture`, `freeze_chart`, `write_page`, `pages`, and where Wickwise
hosts pages, `host_page` and `hosted_pages` (with a sign-in).

Footprint and order book: `get_footprint`, `set_book`, `get_book`, `get_book_events`,
`get_flow`, `set_book_alert`, `remove_book_alert`.

Account: `save_chart`, `list_saved_charts`.

See [`skills/wick/references/tools.md`](skills/wick/references/tools.md) for every
argument and limit.

## Sign-in

No account is needed for market data and the chart. Saving drawings to come back to them in a
later chat (`save_chart`, `list_saved_charts`) and the order book (`set_book` and its reads and
alerts) need a Wickwise account; the first such call asks you to sign in through Wickwise's
OAuth page. The plugin asks for nothing else and reads nothing from your computer.

## Try it

Type `/wick` with a symbol or question, or just ask; Claude also uses the skill on its own for market questions.

- "/wick SOL 4h"

- "What's going on with BTC on the 4h?"
- "Which perps have the most negative funding right now?"
- "Open ETHUSDT with open interest and funding panes and mark the key levels."
- "Check the trendline I drew on SOL."
- "Add RSI and the volume profile to BTC 1h, and tell me if a pattern is forming."
- "Replay ETH 15m from last Monday and let me practise."
- "Turn on the order book for BTC and tell me where the walls are."
- "Make a page of this setup I can send to a friend."
- "Save this chart."

## Links

- Website: [trywickwise.com](https://trywickwise.com)
- Wickwise on X: [x.com/trywickwise](https://x.com/trywickwise)

## Privacy

The plugin sends your requests to the Wickwise MCP server at `https://app.trywickwise.com/mcp`. How Wickwise handles your data is in the [Privacy Policy](https://trywickwise.com/privacy-policy).

## License

[MIT](LICENSE)
