# shop_assist

The complete buy/sell shop standard: one line in, a proper
shop interface out. Buy/Sell tabs, category tabs built from
data, search, sort (name / price / owned), item rows with
price, owned and stock, affordable highlighting, locked rows
with their reason, a detail panel (icon, description, buy
and sell price, owned, stock), a quantity stepper with Max,
the exact total before confirm, a balances header, and a
44px touch floor. Q/E cycle categories, Esc closes, every
control is focusable for keyboard/gamepad. The caller owns
the catalog, wallet, and inventory; this owns the interface
and the transaction guards. No game names, no preloads,
zero dependencies.

## Install

Copy the folder into `addons/`, then one line:

```gdscript
var shop = ShopAssist.install(self, {
    "title": "Shop",
    "catalog": [
        {"id": "potion", "name": "Potion", "category": "consumables",
         "description": "Restores health.", "buy_price": 50,
         "currency": "gold", "stock": -1},
    ],
    "balances": {"gold": 500},
    "inventory": {},
})
shop.item_bought.connect(_on_bought)
```

`balances` and `inventory` dictionaries are mutated in
place, so the caller reads results from its own data.
Delete the folder and the line to uninstall.

## Catalog entry fields

| field | meaning |
|---|---|
| `id` | required, unique; first duplicate wins |
| `name`, `description`, `category`, `tags` | display + search |
| `icon` | Texture2D, optional; initial-letter placeholder |
| `buy_price` (or `price`) | clamped at 0 |
| `sell_price` | optional; defaults to `sell_fraction` of buy |
| `currency` | currency id, default `default_currency` |
| `stock` | -1 infinite; buys decrement, sells restock |
| `max_stack` | carry cap, -1 none |
| `locked`, `lock_reason` | greyed, unbuyable, reason shown |
| `rarity_color` | name/row tint |

## Config

| key | meaning |
|---|---|
| `title`, `palette` | heading; color overrides by key |
| `sell_fraction` | default sell price fraction (0.5) |
| `buy_markup` | buy price multiplier (1.0) |
| `allow_buy`, `allow_sell` | tab switches |
| `currencies` | `[{id, name}]` header list; derived if absent |
| `balances`, `inventory` | caller dictionaries, mutated |
| `balance_fn(currency)`, `owned_fn(id)` | read hooks |
| `debit_fn(currency, amount) -> bool` | wallet out |
| `credit_fn(currency, amount) -> bool` | wallet in |
| `add_fn(id, qty) -> bool`, `remove_fn(id, qty) -> bool` | bag |
| `can_buy_fn(id, qty)`, `can_sell_fn(id, qty)` | veto hooks |
| `on_buy(id, qty, total, currency)`, `on_sell(...)` | callbacks |

Hooks override dictionaries. A missing wallet never makes
priced items free, balances never go negative, and a refused
add refunds the debit (a refused credit returns the goods).

## API

- `try_buy(id, qty)` / `try_sell(id, qty)` return
  `{ok, id, qty, total, currency, reason}`; reasons include
  `cant_afford`, `out_of_stock`, `none_owned`, `locked`,
  `max_stack`, `vetoed`, `unknown_item`.
- `quote_buy` / `quote_sell`, `max_buy_qty` / `max_sell_qty`,
  `buy_price_of` / `sell_price_of`, `balance`, `owned`,
  `stock_of`, `restock(id, n)`, `set_stock(id, n)`.
- Pure logic for headless tests: `normalize_catalog`,
  `filter_items`, `sort_items`, `categories_of`,
  `example_catalog`.
- Signals: `item_bought`, `item_sold`, `transaction_failed`,
  `shop_closed`. `close()` frees the shop.

Tested by `tests/test_shop_assist.gd`.

Round 147: shop junk values are inert
(Variant entry points, config, rows and
caller vars, padded/StringName keys land
first-wins, bool/string/NAN tuning reads
shipped, wrong-arity hooks ignored).

Round 186: shop junk second pass is inert
(string/container prices, qty, wallet, and
tuning land, exact keys win padded/cased
twins, wrapped/keyed catalogs, config,
hooks, currencies, and colors land, bool is
not a number, junk shipped).
