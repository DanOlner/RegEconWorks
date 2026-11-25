# Pharmaceuticals, September 2026: what AstraZeneca's and GSK's accounts say

Run 19 November 2026 by Claude Code, at Dan's request. This is the first case dug with company accounts, covering cases 2, 3 and 4 of [gva_vintages_case_plans.md](gva_vintages_case_plans.md), and case 5 of the ranked list (Cheshire East). The accounts were read in companieshouseopen (`analysis/gva_vintage_cases/`). The comparison is `code/gva_vintages/15_cases.R` here.

All figures are £ million, current prices. Firm names come from the companies' own accounts; anything else about the firms is marked unchecked.

## In short

- **What ONS did.** The September 2026 edition added £38 billion to UK pharmaceutical GVA over 2015–2023.
  - Three-quarters of it landed in areas where AstraZeneca and GSK have sites, as their own accounts name them. Central London and Wandsworth got another £10.3 billion, and falls in a few other areas offset part of the total.
  - Research and development wasn't cut to make room: it rose too. So this is value added, not value moved between industries.
- **Size: it fits only if research counts as output.** National accounts treat research spending as investment, so a firm's own research adds to its GVA; company accounts treat it as a cost.
  - On the accounts' own basis, AstraZeneca's two UK companies are smaller than ONS's addition alone in every year from 2015 to 2021.
  - With research added back, they're 1.25 to 3.4 times the addition. ONS's own reason for the change fits this: AstraZeneca UK has 2.4 to 3.2 times as many research staff as manufacturing and distribution staff.
- **Timing: it doesn't fit either firm.**
  - ONS's addition is roughly steady, £1.7–2.8 billion a year from 2015, for AstraZeneca's two areas.
  - AstraZeneca's GVA with research nearly triples from 2015 to 2023, and ONS's new series doesn't step where the firm's GVA steps.
  - GSK's UK companies are flat at £1.5–2.2 billion, while the pharma block in their areas more than doubles, in both editions.
  - Year-to-year changes barely correlate: 0.15 for AstraZeneca and −0.21 for GSK in the same year, and about 0.25 for both a year later.
- **Reading this.** The new levels are about the right size for these firms, in the right places. But they don't follow the firms year by year, so they don't look like a measurement of them. That fits a national total for pharmaceuticals being shared out to areas by a fixed key, which ONS doesn't document. That's a reading, not something the accounts can prove.
- **Central London is mostly one firm, and its timing does fit** (added 23 November 2026).
  - Vertex Pharmaceuticals (Europe) is registered in Westminster and was coded as research. It holds the Vertex group's intellectual property outside North America.
  - Its GVA is about half of central London's addition over 2015–2023 on the accounts' own basis, and about 70% with research.
  - It steps up in 2020, as ONS's new series does: same-year changes correlate at 0.73.
- **Still unexplained:** Wandsworth's £2.8 billion, mostly from 2020.

## What ONS changed

The industry block at ITL3 is petroleum, chemicals, pharmaceuticals, rubber, plastics and minerals (SIC 19–23); ITL3 doesn't split it. At ITL1, pharmaceuticals (SIC 21) is on its own. Summed over the regions, it rose by £38.4 billion over 2015–2023 between the April 2025 and September 2026 editions.

Where it landed, ITL3, change over 2015–2023:

Every area raised by more than £0.4 billion, and the largest falls:

| Area | Change | Site named in the firms' accounts |
|---|---|---|
| Cambridgeshire CC | +14,180 | AstraZeneca and MedImmune: Cambridge, Granta Park |
| Camden and City of London + Westminster | +7,541 | Vertex: London, Paddington (registered in Westminster; found 23 November 2026) |
| Cheshire East | +6,120 | AstraZeneca: Macclesfield, Alderley Park |
| Durham CC | +2,945 | GSK: Barnard Castle |
| Wandsworth | +2,762 | none found |
| West Sussex (South West) | +2,533 | GSK: Worthing |
| Hertfordshire | +1,862 | GSK: Ware, Stevenage |
| West Surrey | +723 | none found |
| East Ayrshire and North Ayrshire mainland | +694 | GSK: Irvine |
| Wiltshire | +479 | none found |
| East Cumbria + West Cumbria | +448 | GSK: Ulverston |
| Inverclyde, East Renfrewshire and Renfrewshire | +432 | none found |
| Berkshire | −1,099 | |
| Kent Thames Gateway | −1,018 | |

The seven areas with an AstraZeneca or GSK site account for £28.8 billion of the £38.4 billion, and central London, where Vertex is, for another £7.5 billion.

**Research wasn't cut to make room.** The documents say ONS moved these firms from research and development into pharmaceutical manufacturing ([gva_vintages_documents.md](gva_vintages_documents.md)). If that were all, research would fall where pharmaceuticals rose. It didn't:

- UK research and development (with market research, SIC 72–73) rose by £39.0 billion over the same years;
- Cambridgeshire's research block rose by £1.7 billion, and Cheshire East's by £1.0 billion;
- Camden and Westminster's research fell by £1.3 billion, against a pharmaceuticals rise of £7.5 billion.

So the edition added value to pharmaceuticals in these places rather than moving it in from research.

## What was read

Twelve companies, 138 sets of accounts, all made up to 2013–2025. Each set gives two years, its own and the comparative.

- **AstraZeneca:** AstraZeneca UK Limited (the lead) and MedImmune Limited. Napp Pharmaceutical Group was also read as a check; it's too small to matter.
- **GSK, six operating companies:** Glaxo Operations UK (manufacturing), GlaxoSmithKline Research & Development, SmithKline Beecham, GlaxoSmithKline UK, GlaxoSmithKline Export and ViiV Healthcare UK.
- **Vertex Pharmaceuticals (Europe),** added on 23 November 2026 after the register searches (below). Its accounts are in dollars from 2015 and are converted at the ECB's annual average rates.
- **GSK, two holding companies,** read and left out of the totals: Glaxo Group Limited and ViiV Healthcare Limited. Neither has staff of its own. Their operating profit is mostly dividends from subsidiaries (£4.4 billion for ViiV Healthcare in 2019) and gains or write-downs on investments. That's income from owning things, not production.

**GVA from accounts** is operating profit, less gains on disposals, plus staff costs, plus depreciation, amortisation and impairment. **With research** adds the year's research and development spending, as national accounts do.

The "with research" total is an upper bound. Research one company buys from another counts as the seller's output, not the buyer's. If AstraZeneca UK pays MedImmune for research, adding both companies' spending counts it twice.

**Checks.**

- **Every figure was looked for in the text it came from.** 98.9% were found as printed (3,475 of 3,513, with Vertex).
- **AstraZeneca UK's accounts for 2013, 2017, 2021 and 2025 were checked against the page by hand.** That's eight years of figures, and they match. One OCR misread was found: in the 2021 accounts, the 2020 column's £377 million gain on disposals became "G77)". The 2020 figures come from the 2020 accounts, which read it correctly, so no result is affected. The comparative has been corrected anyway, in `overrides.csv`.
- **Each year's figures were compared with the comparative column of the next year's accounts.** 28 figures differ by more than 5%; most are restatements. Two were OCR turning a 1 into a 4 (ViiV Healthcare UK's 2022 operating profit, GSK R&D's 2015 amortisation), and one a 3 into an 8 (GSK R&D's 2015 staff costs). All three were checked against the page's own sums and corrected in `overrides.csv`, with the reasons.
- **Haiku called two company P&Ls group P&Ls:** Glaxo Operations UK's for 2014, and ViiV Healthcare Limited's for 2013. Companies House lists both filings as single-company accounts, so both were set back to the company's own.
- **Dividends above operating profit.** SmithKline Beecham's 2017, 2018 and 2020 income statements put £4–11 million of income from subsidiaries above operating profit. It's taken out, because it's property income, not production.

## AstraZeneca: Cambridgeshire and Cheshire East

ONS is the two areas' SIC 19–23 block, so it includes other firms as well as AstraZeneca. The firm's figures are AstraZeneca UK and MedImmune together.

| Year | Accounts GVA | With research | ONS, Apr 2025 | ONS, Sep 2026 | ONS change |
|---|---|---|---|---|---|
| 2012 | 1,402 | 2,850 | 3,205 | 3,463 | 258 |
| 2013 | 1,043 | 2,294 | 3,200 | 3,833 | 633 |
| 2014 | 901 | 2,146 | 3,183 | 3,809 | 626 |
| 2015 | 816 | 2,611 | 3,428 | 5,163 | 1,735 |
| 2016 | 689 | 2,989 | 3,806 | 6,049 | 2,243 |
| 2017 | -64 | 2,437 | 3,232 | 5,179 | 1,947 |
| 2018 | 881 | 3,196 | 3,108 | 5,608 | 2,500 |
| 2019 | 1,132 | 3,590 | 2,891 | 5,609 | 2,718 |
| 2020 | 1,531 | 4,354 | 2,893 | 4,603 | 1,710 |
| 2021 | 536 | 4,275 | 2,050 | 4,608 | 2,558 |
| 2022 | 2,551 | 6,944 | 2,659 | 4,717 | 2,058 |
| 2023 | 3,229 | 7,589 | 3,210 | 6,041 | 2,831 |
| 2024 | 4,758 | 9,091 |  | 6,204 |  |

The two companies separately:

| Year | AstraZeneca UK: GVA | AstraZeneca UK: research | MedImmune: GVA | MedImmune: research |
|---|---|---|---|---|
| 2012 | 1,574 | 1,247 | -172 | 202 |
| 2013 | 1,278 | 984 | -235 | 268 |
| 2014 | 1,203 | 897 | -302 | 349 |
| 2015 | 1,121 | 1,134 | -305 | 661 |
| 2016 | 1,526 | 1,244 | -837 | 1,057 |
| 2017 | 806 | 1,520 | -870 | 981 |
| 2018 | 1,747 | 1,329 | -866 | 986 |
| 2019 | 1,510 | 1,272 | -378 | 1,186 |
| 2020 | 1,638 | 1,651 | -107 | 1,172 |
| 2021 | 1,314 | 2,417 | -778 | 1,322 |
| 2022 | 2,828 | 2,869 | -277 | 1,524 |
| 2023 | 2,534 | 3,224 | 695 | 1,136 |
| 2024 | 3,763 | 3,387 | 995 | 946 |

**Size.**

- On the accounts' own basis, the two companies are smaller than ONS's addition alone in every year 2015–2021. MedImmune's GVA is negative until 2022, because it spends more on research than it earns.
- With research, they're between 1.25 times ONS's addition (2017) and 3.4 times (2022). So the addition fits within the firm only if its research counts as output, which is how national accounts count it.
- With research, the two companies are smaller than ONS's whole new level for the two areas until 2021. From 2022 they're larger (£6.9–9.1 billion against £4.7–6.2 billion). But AstraZeneca UK's accounts cover all its UK operations, including a Liverpool site and 1,100–1,300 sales and marketing staff, so not all of this belongs to these two areas.

**Staff.** ONS's reason for the change was that these firms were classified to research "because of the high number of R&D employees compared with those in manufacturing" (q04 in the documents step). AstraZeneca UK's accounts split its staff by category from 2020. Manufacturing is the accounts' "Manufacturing & Distribution"; the rest are sales and marketing and administration.

| Year | Staff | Research | Manufacturing and distribution |
|---|---|---|---|
| 2020 | 7,173 | 2,560 | 1,054 |
| 2021 | 8,185 | 3,150 | 1,124 |
| 2022 | 9,105 | 3,726 | 1,221 |
| 2023 | 10,057 | 4,178 | 1,310 |
| 2024 | 10,459 | 4,271 | 1,483 |
| 2025 | 9,953 | 3,976 | 1,582 |

MedImmune's accounts from 2019 say all its staff (175–523 a year) work in research and development.

**Timing.**

- **2015.** ONS's new series steps up by £1.35 billion. The firm's GVA with research rises by £0.47 billion that year; without research it falls slightly.
- **2021–2024.** The firm's GVA with research more than doubles, from £4.3 billion to £9.1 billion. ONS's new series is flat at £4.6–4.7 billion in 2020–2022, then rises to £6.2 billion by 2024.
- **Year to year.** Changes in the firm's GVA and in ONS's new series correlate at 0.15 in the same year and 0.25 a year later, over 11 years. With research, the figures are 0.12 and 0.28. A one-year lag fits slightly better, but neither fits.

## GSK: Durham, West Sussex, Hertfordshire, Ayrshire, Cumbria, Angus

ONS here is the SIC 19–23 block in the six areas where GSK's accounts name sites. The firm's figures are GSK's six UK operating companies together.

| Year | Accounts GVA | With research | ONS, Apr 2025 | ONS, Sep 2026 | ONS change |
|---|---|---|---|---|---|
| 2012 | 1,651 | 2,693 | 3,711 | 3,737 | 26 |
| 2013 | 1,904 | 2,901 | 3,874 | 4,141 | 267 |
| 2014 | 1,829 | 2,837 | 3,928 | 4,405 | 477 |
| 2015 | 1,656 | 2,626 | 3,875 | 4,350 | 475 |
| 2016 | 1,673 | 2,620 | 4,265 | 4,766 | 501 |
| 2017 | 1,654 | 2,672 | 4,488 | 4,901 | 413 |
| 2018 | 1,786 | 2,779 | 4,669 | 5,206 | 537 |
| 2019 | 1,967 | 3,008 | 5,113 | 6,423 | 1,310 |
| 2020 | 1,508 | 2,692 | 6,048 | 7,592 | 1,544 |
| 2021 | 1,497 | 2,833 | 6,372 | 8,032 | 1,660 |
| 2022 | 1,538 | 2,897 | 6,170 | 7,999 | 1,829 |
| 2023 | 1,622 | 3,011 | 7,675 | 7,905 | 230 |
| 2024 | 2,155 | 3,689 |  | 8,440 |  |

The six companies, accounts GVA:

| Company | 2013 | 2015 | 2017 | 2019 | 2021 | 2023 | 2024 |
|---|---|---|---|---|---|---|---|
| Glaxo Operations UK | 346 | 416 | 468 | 561 | 444 | 478 | 575 |
| GlaxoSmithKline Research & Development | 543 | 516 | 560 | 629 | 651 | 753 | 697 |
| SmithKline Beecham | 253 | 141 | 239 | 381 | 68 | 87 | 570 |
| GlaxoSmithKline Export | 125 | 102 | 30 | 80 | 87 | 48 | 19 |
| GlaxoSmithKline UK | 222 | 92 | 79 | 95 | 77 | 92 | 103 |
| ViiV Healthcare UK | 414 | 389 | 279 | 220 | 171 | 163 | 192 |

**What it says.**

- **GSK's UK companies are flat.** GVA is £1.5–2.2 billion a year, or £2.6–3.7 billion with research, from 2012 to 2024. Glaxo Operations UK's accounts put its 3,100–4,200 staff all in manufacturing, and GSK R&D's put its 3,000–3,800 all in research.
- **Both editions roughly double the areas' block,** from £3.7 billion in 2012 to £8.0 billion in 2021–2022. GSK's companies don't explain that rise. It must come from other firms in the block in these areas, or from GSK companies not read here.
- **ONS's addition switches on in 2019** (£1.3–1.8 billion a year in 2019–2022) and mostly off in 2023 (£0.2 billion). Nothing in GSK's accounts changes in 2019 or 2023.
- **Year to year.** Changes correlate at −0.21 in the same year and 0.24 a year later.

## Vertex: central London

Added 23 November 2026. ONS here is the SIC 19–23 block in Camden, the City of London and Westminster (one series, as the 2025 boundaries merged them). The firm is Vertex Pharmaceuticals (Europe).

- **What the company is.** It's registered in Westminster and coded on the register as research (72190), which is the kind of firm September 2026 moved into pharmaceuticals.
- **What its accounts say it does:**
  - from 2015, it holds the Vertex group's intellectual property outside North America, now for all marketed cystic fibrosis medicines;
  - it sells medicines in the UK and manufactures them for sale to group companies worldwide;
  - it does research for its US parent at an Oxford research centre.
- **Currency.** Its accounts are in dollars from 2015.

| Year | Accounts GVA | With research | ONS, Apr 2025 | ONS, Sep 2026 | ONS change | Staff | Research staff |
|---|---|---|---|---|---|---|---|
| 2015 | -66 | 76 | 82 | 202 | 120 | 192 | 107 |
| 2016 | -7 | 144 | 139 | 440 | 301 | 211 | 108 |
| 2017 | 9 | 237 | 143 | 249 | 106 | 241 | 106 |
| 2018 | -12 | 160 | 139 | 386 | 247 | 299 | 136 |
| 2019 | 167 | 311 | 179 | 365 | 186 | 351 | 182 |
| 2020 | 664 | 842 | 213 | 1,761 | 1,548 | 410 | 203 |
| 2021 | 493 | 719 | 238 | 1,697 | 1,459 | 492 | 242 |
| 2022 | 1,110 | 1,381 | 290 | 2,549 | 2,259 | 564 | 307 |
| 2023 | 1,108 | 1,306 | 183 | 1,498 | 1,315 | 643 | 348 |
| 2024 | 1,468 | 1,676 | | 2,041 | | 712 | 396 |

Its sales rose from £0.9 billion in 2015 to £9.9 billion in 2024.

**What it says.**

- **Size: about half of the addition, or 70% with research.** Over 2015–2023 ONS added £7.5 billion to central London's block. Vertex's GVA over the same years is £3.5 billion, or £5.2 billion with research. In 2023, with research, it's 99% of that year's addition.
- **Timing: it fits.** ONS's new series jumps in 2020, from £365 million to £1,761 million, the year Vertex's GVA quadruples, from £167 million to £664 million. Year-to-year changes correlate at 0.73 in the same year (0.79 with research) and −0.52 a year later, over 11 years. That's the strongest fit of any firm in the chunk, and there's no lag.
- **The edition moved it, as the documents say.** In April 2025, a research-coded firm's value would sit in the research block. The case checks found central London's research and advertising cut in the same edition that raised its pharmaceuticals (£1.1 billion for Westminster and the City in 2022). So central London's addition is this reclassification, of a firm whose value is booked in London.
- **Where the value lands.** The accounts say Vertex's research is done at its Oxford research centre, and researchers are more than half its staff from 2022. Yet Oxfordshire's pharmaceuticals block didn't rise in September 2026 (it fell slightly). The value went where the company is registered and holds its intellectual property, not where most of its people work. That's the booking pattern, at about £2 million of GVA per employee in 2022.

## What this case shows

1. **The places are mostly right.** Seven of the twelve areas ONS raised by more than £0.4 billion have an AstraZeneca or GSK site named in the companies' own accounts, and they hold three-quarters of the addition. Central London has Vertex. That leaves Wandsworth, West Surrey, Wiltshire, and Inverclyde and Renfrewshire.
2. **The size is right only if research is output.** That's consistent with national accounts and with ONS's stated reason. It also means accounts GVA understates research-heavy firms, so the same adjustment is needed for any research-heavy case.
3. **The timing is Vertex's, but not AstraZeneca's or GSK's.** ONS's added amounts don't follow AstraZeneca's growth or GSK's flat line, which is what a national total shared out by a fixed key would look like. In central London they follow Vertex closely. ONS doesn't document how it placed the reclassified firms regionally, so this needs asking. The difference may be that Vertex's value is booked in one London company, while AstraZeneca's and GSK's are spread across sites.
4. **The one-year lag doesn't show.** The next-year correlations are slightly higher than the same-year ones, but on 11 years and at about 0.25 that's no evidence either way.

## Not explained, and next

- **Wandsworth:** £2.8 billion over 2015–2023, mostly from 2020. Central London is now mostly explained by Vertex (above). The register search found no large pharmaceutical firm registered in Wandsworth, so the firm is registered elsewhere.
- **West Surrey, Wiltshire, and Inverclyde and Renfrewshire:** £1.6 billion between them, firms not looked for yet.
- **The rise in GSK's areas** that both editions show. Candidates not read here include GSK's consumer healthcare companies (from 2022 the separate firm Haleon) and other pharmaceutical firms in Hertfordshire (unchecked).
- **For the report:** the research adjustment, and the gap between where value lands and when, are the points that carry over to the other cases.

**Register searches, 23 November 2026.** These looked for pharmaceutical and research companies (SIC 21 and 72) registered in each unexplained area, and for large paper filers whose accounts name a place there. The method is in [gva_vintages_case_others.md](gva_vintages_case_others.md). Facts about the firms beyond the register and our accounts data are unchecked.

- **Central London:** Vertex Pharmaceuticals (Europe), registered in Westminster and coded as research (72190). Dug the same day: see "Vertex: central London" above. Also found: Sciensus Pharma Services (1,305 staff, £56 million of GVA).
- **Wandsworth:** only small firms, the largest A. Nelson & Co (homeopathic medicines).
- **Wiltshire:** Alliance Pharmaceuticals (Chippenham) and Porton Biopharma, both registered there. Wiltshire's addition averages about £50 million a year over 2015–2023, so firms this size could explain it. Dig both.
- **West Surrey, Inverclyde and Renfrewshire:** nothing registered there larger than about 170 staff. The firms will be registered elsewhere, with sites in these areas.
- **Hertfordshire, beyond GSK:** Roche Products (Welwyn Hatfield; 1,419 staff, £274 million of GVA), Bio Products Laboratory (Hertsmere; 1,072 staff), Bristol Laboratories (Dacorum; 531 staff) and Generics (U.K.) (Hertsmere). These are candidates for the rise in GSK's areas that both editions show.
