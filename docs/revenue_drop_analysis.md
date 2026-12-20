# Revenue Drop Analysis

**Scope:** Delivered orders, Jan 2017 to Aug 2018 (historical Olist data, not current performance).
**Method:** Daily z-score against the trailing 28-day mean (threshold |z| > 3), plus a month-over-month
decomposition of each major decline into an order-volume effect and an average-order-value (AOV) effect,
then a breakdown by category and state.
**Note:** These are observed relationships. The dataset has no campaign or promotion records, so causes
cannot be proven.

## 1. Daily anomalies
Six days exceeded |z| > 3, and **all six were unusually high, none were unusually low**.

| Date | Sales | z-score |
|---|---|---|
| 2017-07-18 | 27,935 | 3.4 |
| 2017-08-29 | 33,237 | 4.3 |
| 2017-11-20 | 43,406 | 6.5 |
| 2017-11-23 | 43,102 | 3.6 |
| 2017-11-24 | 149,917 | 18.6 |
| 2018-02-26 | 43,373 | 3.4 |

- The revenue declines in this dataset are **month-level movements, not sudden single-day crashes**.
- **2017-11-24** is by far the largest day (z = 18.6). It coincides with Black Friday 2017.
  Together with 25 Nov (59,929) it makes up about 21% of November sales. This is a hypothesis
  that the day is promotion-related, since no campaign data exists to confirm it.

## 2. November to December 2017 (-261,732, -26.5%)
- **Order volume effect: -240,674 (about 92% of the drop).**
- **AOV effect: -21,058 (about 8%).**
- The drop is almost entirely fewer orders, not smaller baskets.
- Largest category falls: bed_bath_table (-37,876), computers_accessories (-32,248),
  furniture_decor (-31,018), watches_gifts (-25,735), cool_stuff (-18,181).
- Largest state falls: SP (-75,838), MG (-41,533), RJ (-35,523), PR (-15,857), RS (-15,558).
  The top 3 states account for about 58% of the decline, and SP alone for about 29%.
- **Base effect:** November was inflated by the 24 Nov spike. Without that single day, November would
  be about 837,848 (still +29% over October), and December would be about 13% below it, not 26.5%.
  So part of the December "drop" is a return to the trend after an abnormal peak.

## 3. May to June 2018 (-121,467, -12.4%)
- **Order volume effect: -94,148 (about 77%).**
- **AOV effect: -27,319 (about 23%).** The AOV effect is larger here than in the Dec 2017 drop.
- Largest category falls: [fill from cell 5]
- Largest state falls: [fill from cell 5; visible part shows GO -9,547, RS -6,408, DF -5,936]
- May 2018 was a very strong month (it contains two of the five best days in the dataset, 7 May and
  16 May), so June is partly compared against an unusually high base.
- Largest category falls: watches_gifts (-34,337, about 28% of the net drop), garden_tools (-19,752),
  sports_leisure (-14,294), furniture_decor (-11,664), cool_stuff (-10,633). These five together
  account for about 75% of the net decline.
- Largest state falls: SP (-84,031, about 69% of the net drop), RJ (-23,978), GO (-9,547),
  RS (-6,408), DF (-5,936). SP and RJ together account for about 89%.

## 4. Interpretation
- Both declines are mainly an **order-volume problem**, so the focus should be on demand and
  acquisition more than pricing or basket size.
- The Dec 2017 decline is broad across categories and concentrated by size in SP, MG and RJ,
  which matches where most sales are anyway.
- The Dec 2017 decline was broad across categories and states (SP alone was about 29%). The Jun 2018
  decline was **much more concentrated**: SP alone was about 69% and watches_gifts about 28%.
  Check SP and watches_gifts first when investigating June 2018.

## 5. Management recommendations (based on historical patterns)
1. Plan stock and fulfilment capacity for a late-November peak, which can make up about 20% of a month's sales.
2. Do not read a December fall after a peak month as a business problem without checking the base effect.
3. Monitor monthly order counts, not only sales value, as an early warning (volume drove most of both drops).
4. Investigate why order volume did not recover after May 2018 (needs data not in this dataset).

## 6. Limitations
- No campaign, pricing or marketing data, so causes are not proven.
- The window is short (20 months) and covers only 2017 to 2018.
- The z-score uses a trailing mean, which lags behind a rising trend.