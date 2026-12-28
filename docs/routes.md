# Routes and rates

## From rate to route

![How a rate travels from its source to the route table and the route details](assets/diagrams/rate-flow.gv.png)

Rates read from the screen and typed rates are the user's *own* rates. Rates fetched from GGG are kept apart, because
they're hourly averages rather than live prices. For every direction of a pair, exactly one rate counts (see
[The rate that counts](#the-rate-that-counts)). The tool then lists every route of up to 3 trades, checks it against
the listed stock (and the gold limit, when **Max gold per trade** is ticked), and lists them in the order of the column
clicked. The route clicked in the table, or the top one, is described in detail below it.

**How a route is worked out.** Each trade multiplies the amount held by its rate. Going Chaos → Divine → Exalted with
rates of 0.05 Divine per Chaos and 400 Exalted per Divine turns 1 Chaos into 0.05 × 400 = 20 Exalted. If the direct
rate is 17.5 Exalted per Chaos, the route is 20 / 17.5 − 1 ≈ 14 % better. (These numbers are made up to keep the
arithmetic simple.) Behind the scenes, this is a search through a *graph*: every item is a node, every known direction
is an edge, and a route is a path of up to 3 edges.

## The route table

| Column | Content |
|---|---|
| **Route** | The items of the route, in order |
| **Buy : sell** | The ratio of the route. In Loop mode: **Start : end** |
| **vs direct** | The gain over the direct trade, in percent. In Loop mode: **Profit** |
| **Gold per trade** | The gold for every trade of the route once, starting with the min stock |
| **Min stock** | The fewest starting items with which every trade still gives at least one item |
| **Max stock** | The most of the final item that the listed stock allows, shown as `1000+` from 1000 up |
| **Trades, sell : buy** | Every trade with the amount needed, the icon of the item given, and the ratio |
| **Age** | The age of the oldest rate in the route |
| **Source** | Screen, typed or API |

All amounts are whole items, rounded down after every trade: the game doesn't trade fractions of an orb. That's why
**Min stock** matters. A route with a great ratio may need, say, 20 Chaos to start with, because with fewer, one of the
trades in the middle would round down to zero.

**Gold** is the exchange's fee: the game charges gold for every item bought, on every step of the route. In finance,
this is a *transaction cost*, and it's the reason a longer route has to beat the direct trade by a margin before it's
worth the trouble.

**Max stock** is about *liquidity*, meaning how much can actually be traded at the listed rate. A route is only as deep
as its thinnest step: if one trade in the middle has 30 items on offer, the whole route can't move more than that.

### Example

A loop through Vaal Orb, Orb of Augmentation and Chaos Orb, at a min stock of 4 Vaal Orbs:

```text
4x [Vaal] 1:24, 85x [Augmentation] 85:1, 1x [Chaos] 1:4.01
```

4 Vaal Orbs buy 96 Orbs of Augmentation, 85 of which buy 1 Chaos Orb, which buys 4 Vaal Orbs. The trades cost 2720 gold
(96 × 20 + 1 × 160 + 4 × 160), and the loop ends with the same 4 Vaal Orbs it started with. On paper, the loop makes a
small profit (24 ÷ 85 × 4.01 ≈ 1.13 Vaal per Vaal), but at this size rounding eats all of it: the 11 leftover
Augmentations aren't enough for another Chaos, and 4.01 Vaal rounds down to 4. 11 Vaal Orbs is the smallest start
that ends with more. Small edges plus whole-item rounding make size matter on the long run.

## The rate that counts

Prices go stale. A rate read five minutes ago is good information; one read yesterday probably isn't. So for each
direction of a pair, the tool picks one rate:

1. The own rate counts while it's younger than 10 minutes (`OwnRatesExpiryInMinutes`, see
   [Settings](configuration.md#settings-in-the-ini-file)).
2. After that, the fetched rate counts if it's less than 2 hours old. Otherwise the newer of the two counts.
3. When only one of them exists, that one counts.

When only the opposite direction is known, the tool estimates the rate from it by flipping it over (1 divided by the
known rate). That estimate ignores the spread between offers and bids, so it's on the optimistic side. An estimate has
no stock, and a direction excluded in Edit Rates is never estimated.

## Choosing a route

The tool doesn't pick a route by itself: the table's order does. Sorting by *vs direct* (or *Profit* for a loop) puts
the biggest gain on top, *Gold per trade* the cheapest, *Max stock* the deepest. The details below the table then show
the route clicked, or the top one, and what to watch out for before trading on it:

- **Fetched rates:** GGG publishes completed hours only, so fetched rates are averages of past trades, not current
  offers. A route that uses one says so in its details: read those pairs in the game with **F6** first. (In finance
  terms: past prices are a hint, not a quote.)
- **Doubtful, old or estimated rates:** a rate read with doubts (`?`), one past its age limit (`old` in the Age column),
  or one estimated from the opposite trade (`~`, no stock) is named in the details, with what to do about it.
- **Stock:** routes that the listed stock can't complete are hidden from the table. The direct trade always stays. In
  the details, the trade whose stock runs out first is marked, and the Max stock line names it: that's where the
  route runs short.
- **Gold:** with **Max gold per trade** ticked, routes that cost more gold than the limit for one round of trades are
  hidden too. The direct trade always stays, and a route whose gold cost is unknown stays as well, since there's
  nothing to compare. Gold is the exchange's fee, so this keeps long, expensive routes out of sight when only cheap ones
  are of interest.
