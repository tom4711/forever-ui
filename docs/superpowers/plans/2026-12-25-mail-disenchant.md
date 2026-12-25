# Entzaubern im Post-Helfer

**Goal:** Green gear nobody needs goes to the enchanter, unless selling it clearly brings more.

**Approved by Thomas (2026-12-25):** compare sale and materials, show both values, use Mastercraft's scanned prices when present, no scanner of our own.

## Decisions

- Order stays: rules, own use, crafts, professions, upgrades. The new step comes right before the bank character and only covers quality 2 weapons and armor without shirts and tabards. Blue and epic gear is unchanged.
- "Clearly more" is 25 %. The 5 % auction cut is taken from both sides. A merchant who pays clearly more than the materials counts as a sale.
- An unknown price or yield never produces a comparison: the item goes to the enchanter and the row says so.
- The enchanter is the own character with the highest skill; when it is the current one, the item stays in the bags.
- `Modules/Mail/Prices.lua` reads `MastercraftDB` at runtime, checks every field and never writes. Exactly one price book must end with the own faction. Prices older than three days are unknown.
- A price with fewer than five listings and over 20 times the vendor price is not believed.
- `Modules/Mail/Disenchant.lua` holds the yields. Mastercraft's license forbids copying its tables, so they come from [wow-professions.com](https://www.wow-professions.com/forever/disenchanting-guide) and rankedboost.com. The item ids were checked on Wowhead's Forever tooltips.
- Switch: `comfort.mailDisenchant`, on by default.

## Known limits

- Yields are averages. The upper rows were published by required level and are moved up by five to item level, as in the rows both sources share.
- Random suffixes share one price, the cheapest of all variants.
- Items the game refuses to disenchant are not recognised.
