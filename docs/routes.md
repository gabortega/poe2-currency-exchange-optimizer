# Routes and rates

## From rate to recommendation

![How a rate travels from its source to the recommended route](assets/diagrams/rate-flow.gv.png)

Rates read from the screen and typed rates are the own rates of the user. Rates fetched from GGG are kept apart. For
every direction of a pair, one rate counts (see [The rate that counts](#the-rate-that-counts)). The tool then lists every
route of up to 3 trades, checks it against the listed stock, and recommends one.

## The route table

| Column | Content |
|---|---|
| **Exclude?** | Ticked: the route is never recommended |
| **Route** | The items of the route, in order |
| **Buy : sell** | The ratio of the route. In Loop mode: **Start : end** |
| **vs direct** | The gain over the direct trade, in percent. In Loop mode: **Profit** |
| **Gold per trade** | The gold for every trade of the route once, starting with the min stock |
| **Min stock** | The fewest starting items with which every trade still gives at least one item |
| **Max stock** | The most of the final item that the listed stock allows, shown as `1000+` from 1000 up |
| **Trades, sell : buy** | Every trade with the amount needed, the icon of the item given, and the ratio |
| **Age** | The age of the oldest rate in the route |
| **Source** | Screen, typed or API |

All amounts are whole items, rounded down after every trade.

### Example

A loop through Vaal Orb, Orb of Augmentation and Chaos Orb, at a min stock of 4 Vaal Orbs:

```text
4x [Vaal] 1:24, 85x [Augmentation] 85:1, 1x [Chaos] 1:4.01
```

4 Vaal Orbs buy 96 Orbs of Augmentation, 85 of which buy 1 Chaos Orb, which buys 4 Vaal Orbs. The trades cost 2720 gold
(96 × 20 + 1 × 160 + 4 × 160), and the loop ends with the 4 Vaal Orbs it started with. Rounding takes the gain at that
size; 11 Vaal Orbs is the smallest start that ends with more.

## The rate that counts

For each direction of a pair:

1. The own rate counts while it is younger than 10 minutes (`own rate minutes`, see
   [Settings](configuration.md#options-in-the-ini-file)).
2. After that, the fetched rate counts if it is less than 2 hours old. Otherwise the newer of the two counts.
3. When only one of them exists, that one counts.

When only the opposite direction is known, the tool estimates the rate from it. An estimate has no stock, and an
excluded direction is never estimated.

## Recommendations

- **Best route:** a longer route must beat the direct trade by at least 1 % (`MinEdge`). When the direct trade is
  excluded or its rate is not reliable, the best usable route is named.
- **Usable route:** not excluded, read with confidence, recent, and with enough stock to complete. A typed rate may
  lack a stock; a rate read from the screen or estimated may not.
- **Fetched rates:** GGG publishes completed hours only, so the fetched rates are averages of past trades, not current
  offers. A route that uses a fetched rate is never named best. The best such route is suggested for checking with
  in-game rates instead.
- **Stock:** routes that the listed stock cannot complete are hidden from the table. The direct trade always stays.
