# Wickwise plugin

Wickwise for Claude: live Binance spot and USDⓈ-M futures market data, derivatives data (open
interest, funding, long/short and taker ratios, basis, premium, liquidations, CVD) and an
interactive chart that Claude and you both draw on.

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
| Skill `/wick` | Tells Claude how to use the Wickwise tools: picking the market and interval, opening the chart, drawing levels with short labels and an explanation, respecting your drawings, scanning futures, saving charts |

## Tools

Market data: `list_symbols`, `get_ticker`, `get_candles`, `get_series`, `get_liquidations`,
`scan_derivatives`.

Chart: `open_chart`, `draw`, `set_summary`, `update_drawing`, `remove_drawing`, `set_view`,
`add_pane`, `remove_pane`, `list_drawings`, `snapshot_chart`.

Account: `save_chart`, `list_saved_charts`.

See [`skills/wick/references/tools.md`](skills/wick/references/tools.md) for every
argument and limit.

## Sign-in

No account is needed for market data and the chart. Saving drawings to come back to them in a
later chat (`save_chart`, `list_saved_charts`) needs a Wickwise account; the first save asks you
to sign in through Wickwise's OAuth page. No environment variables or API keys are needed.

## Try it

Type `/wick` with a symbol or question, or just ask; Claude also uses the skill on its own for market questions.

- "/wick SOL 4h"

- "What's going on with BTC on the 4h?"
- "Which perps have the most negative funding right now?"
- "Open ETHUSDT with open interest and funding panes and mark the key levels."
- "Check the trendline I drew on SOL."
- "Save this chart."

## License

[MIT](LICENSE)
