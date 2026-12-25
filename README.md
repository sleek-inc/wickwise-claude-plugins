# Wickwise - Claude Plugin

Claude plugins for [Wickwise](https://app.trywickwise.com), AI powered charting for Binance spot
and USDⓈ-M futures. This repository is a plugin marketplace with one plugin today.

**Not financial advice.** Wickwise and Claude read the market data and mark up the chart; what you
buy, sell or hold is your own decision.

| Plugin | What it does |
| --- | --- |
| [`wickwise`](plugins/wickwise) | The Wickwise MCP server (`https://app.trywickwise.com/mcp`) plus a `/wick` skill that directs how Claude uses its tools |

Privacy Policy: https://trywickwise.com/privacy-policy

## Install

### Claude Desktop

Add this repository as a marketplace: open **Plugins**, choose **Add marketplace**, pick
**GitHub repo** and enter `sleek-inc/wickwise-claude-plugins`, then install **wickwise** from it.

Or upload the plugin as a file: run `scripts/package.sh` (it writes `dist/wickwise.plugin`, a zip
of `plugins/wickwise`) and upload that file on the **Plugins** page.

### Claude Code

```
/plugin install wickwise --marketplace sleek-inc/wickwise-claude-plugins
```

or from a shell: `claude plugin install wickwise --marketplace sleek-inc/wickwise-claude-plugins`.

## Layout

```
.claude-plugin/marketplace.json     the marketplace: lists the plugins
plugins/wickwise/
  .claude-plugin/plugin.json        the plugin manifest
  .mcp.json                         the Wickwise MCP server
  skills/wick/SKILL.md          how Claude uses the tools
  skills/wick/references/       every tool, argument and limit
scripts/package.sh                  zips a plugin into dist/<name>.plugin
```

## Validate

```sh
claude plugin validate .
claude plugin validate plugins/wickwise
```

## Links

- Website: [trywickwise.com](https://trywickwise.com)
- Wickwise on X: [x.com/trywickwise](https://x.com/trywickwise)

## License

[MIT](LICENSE)
