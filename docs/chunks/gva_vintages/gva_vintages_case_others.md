# The other cases: what the firms' accounts say

Run 19 November 2026 by Claude Code, at Dan's request. This follows the pharmaceuticals case ([gva_vintages_case_pharma.md](gva_vintages_case_pharma.md)) and covers the rest of the revised dig in [gva_vintages_case_checks.md](gva_vintages_case_checks.md): Cheshire West (case 13), the leasing near Bristol (15), Luton (18–22), Lambeth (23), Milton Keynes (24) and the Humber (26). It also covers the three new leads from the hand sort in [gva_vintages_search.md](gva_vintages_search.md): Honda in Swindon, Swindon energy and Southampton's cruise lines. The accounts were read in companieshouseopen (`analysis/gva_vintage_cases/`). The comparison is `code/gva_vintages/15_cases.R` here.

All figures are £ million, current prices. Firms' figures are GVA from their accounts: operating profit, less gains on disposals, plus staff costs, plus depreciation, amortisation and impairment. None of these firms reports much research spending, so the research adjustment the pharmaceuticals case needed makes little difference here. Firm names come from the companies' own accounts; anything else about the firms is marked unchecked.

## In short

- **One real event checks out cleanly.** Honda's Swindon car plant made £200–340 million of GVA a year until 2020. Then the company stopped. ONS's Swindon machinery block falls by about £315 million in 2021, in both recent editions. That's the firm's size, in the right year. After that, BMW's accounts back September 2026's flat block, not April 2025's rebound.
- **Where editions disagree, accounts can sometimes pick one.**
  - **Luton, 2020.** The airlines' GVA fell by two-thirds. The May 2022 and April 2023 editions had Luton's transport falling by 60–65%. From April 2024 it rises by about a fifth. The accounts back the older editions.
  - **The Humber, 2022: the latest edition is too low.** The two refiners and the area's 17 chemicals, plastics and minerals firms made £1.65 billion. The latest edition has the whole block at £1.46 billion, down from £2.67 billion two editions before. April 2025's £1.90 billion fits the accounts.
  - **Milton Keynes, 2021–2022.** VW's and Mercedes' GVA is flat. The April 2024 edition halved 2021, and the April 2025 edition more than doubled 2022. Neither move shows in their accounts.
- **The booking cases are not one firm's margin.** In Lambeth, Milton Keynes and the leasing area, the obvious large firms account for only 8–43% of ONS's figure for the area's industry. In Lambeth, Shell's companies employ about half the industry's jobs but earn a tenth to two-fifths of its GVA.
- **Two leads don't hold up.**
  - **Cheshire West.** Shell Research's GVA didn't fall in 2015, when the area's research block lost £520 million.
  - **Swindon energy.** Npower's GVA is a fifth to a third of what December 2019 added to the area each year. RWE Generation UK, the power generator registered in Swindon and dug on 23 November, doesn't close the gap either: the two together are near the December 2018 edition's level, not December 2019's.
- **Thames Water: its value rose steadily, but London's measured water industry didn't follow it.** Its accounts give GVA of £1.2 billion in 2012, rising to £1.8 billion by 2023, through depreciation and staff costs, while its operating profit fell. Two things in ONS's figures stand out:
  - December 2019 raised the whole UK water and sewerage industry by about half, and London's with it.
  - Since then, London's water and sewerage GVA has slipped from 117% of Thames Water's GVA to 69%.
- **One lead can't be tested.** The company number taken for Southampton's cruise lines files Carnival plc's worldwide group accounts, with no UK figures of its own.
- **Year-to-year correlations** are only worth reading for the five firm groups with eight or more years. Honda's same-year correlation is the strongest of any case (0.61, against 0.15 a year later). There's no sign of the one-year lag.

## What was read

Forty companies, 300 sets of accounts, made up to 2009–2025. As in the pharmaceuticals case, each set gives two years, its own and the comparative.

| Case | Companies | Area and industry block (ITL3) |
|---|---|---|
| Honda, Swindon | Honda of the U.K. Manufacturing; BMW (UK) Manufacturing (from 23 November) | Swindon, machinery and transport equipment (SIC 28–30) |
| Luton airlines | easyJet Airline Company, TUI Airways, Wizz Air UK | Luton, land, water and air transport (SIC 49–51) |
| Luton tour operators | TUI UK, easyJet Holidays | Luton, employment, tourism and security (SIC 78–80) |
| The Humber | Phillips 66, Prax Lindsey Oil Refinery; from 23 November, the 17 chemicals, plastics and minerals firms registered in the area with full or group accounts, and Wren Kitchens | North and North East Lincolnshire, petroleum, chemicals and minerals (SIC 19–23) |
| Milton Keynes | Volkswagen Group UK, Mercedes-Benz UK | Milton Keynes, motor trades (SIC 45) |
| Lambeth | Shell International Trading and Shipping, Shell Trading International, Shell U.K. Oil Products | Lambeth, wholesale (SIC 46) |
| Leasing | ALD Automotive, Ford Fleet Management UK; Motability Operations | Bath and North East Somerset, North Somerset and South Gloucestershire, rental and leasing (SIC 77) |
| Cheshire West | Shell Research | Cheshire West and Chester, research and advertising (SIC 72–73) |
| Swindon energy | Npower; RWE Generation UK and Thames Water Utilities (from 23 November) | Swindon, energy and water (SIC 35–39) |
| Southampton cruise lines | Carnival UK Ltd. (its filings are Carnival plc's) | Southampton, transport (SIC 49–51) |

Each case compares its firms with ONS's figure for the area's industry block in two editions: the edition where the case's change came, and the one before. `case_firm_vs_editions.csv` has every edition.

**Checks.**

- **Every figure was looked for in the text it came from.** 95.8% were found as printed (6,257 of 6,532). Thames Water brings the rate down: its accounts are scans of about 200 pages, and only 73% of its figures were found. Its key years were checked against the page images instead (below).
- **Each year's figures were compared with the comparative column of the next year's accounts.** 41 figures still differ by more than 5%, leaving out Carnival.
  - The largest left are Npower's 2014 (turnover, profit and depreciation all differ, which looks like a restatement), VW's 2016 amortisation (£12.2 million against £1.2 million) and Prax's 2021–2022 operating profit (£13–32 million against £5–17 million).
  - None of these changes a finding.
- **Checked against the page by hand, and corrected in `overrides.csv` with the reasons:**
  - Shell Trading International's 2012 accounts were read in units when they're in thousands of dollars.
  - Shell International Trading and Shipping's 2012–2013, VW's 2020 and easyJet Holidays' 2024 staff costs have no printed total. The lines were added up by hand.
  - VW's 2024 notes page has a garbled text layer, so it was read from the page image.
  - OCR misread one Phillips 66 dividend figure.
- **Four accounting layouts would each have changed a case's answer.** `03_firm_years.R` now handles each one:
  - **Dividends counted in operating profit.** Phillips 66 put dividends from its investments above operating profit until 2021. Leaving them in would have overstated its GVA by $99–294 million a year.
  - **Depreciation of leased-out cars shown separately.** Motability puts the depreciation of the cars it leases out on its own line. Without it, its GVA would be understated by £0.3–1.2 billion a year.
  - **Staff costs that are a recharge.** Shell Trading International's "staff costs" are a charge from Shell International Trading and Shipping, which employs the traders. Without the fix, they'd be counted twice.
  - **Revaluations of hedges inside operating profit** (added 23 November). Most of RWE Generation UK's profit in 2022–2023 is the "fair value movement on derivatives": +£1,517 million and +£1,320 million, after −£1,222 million in 2021. These are revaluations, not production, so they're taken out like disposal gains. They were entered from the pages for every year from 2015, the first set of accounts that shows them.
- **Each lead firm's key years were checked against the page by hand** (23 November 2026; the list is companieshouseopen's `analysis/gva_vintage_cases/hand_checks.csv`).
  - **Checked:** easyJet 2019–2021, Honda 2019–2020, Phillips 66 2020–2023, VW and Mercedes-Benz UK 2021–2022, and Shell's two trading companies 2020–2022.
  - **Later the same day:** RWE Generation UK (other income, 2014–2024) and Thames Water (the years to March 2016–2017 and 2022–2025). Thames Water's year to March 2022 is a sideways scan that OCR can't read, so that year comes from the next accounts' comparative column, read from the page image.
  - **Two corrections.** Phillips 66's depreciation of right-of-use assets ($22–25 million a year, 2020–2023) had been missed. A small gain below Shell Trading International's operating profit had been taken out of it. Both are now in `overrides.csv`.
  - Everything else matched.
- **Two points of definition, which don't change the findings:**
  - **Furlough.** Honda's year to March 2021 includes £14.9 million of furlough money in other income. National accounts count furlough as a subsidy, outside GVA, so Honda's comparable 2020 figure is about £258 million. easyJet nets furlough off its staff costs, which leaves its GVA unaffected.
  - **Leases.** Under IFRS 16, from 2019, firms that lease aircraft, ships or buildings show depreciation on them instead of rent. Here that's £272 million of easyJet's 2019 depreciation, and Shell Trading International's $74–110 million a year on leased assets. National accounts count a lessee's lease payments as purchases, so from 2019 accounts GVA is higher than a national-accounts measure for these firms. Every year from 2019 is on the same basis, so the shapes compared here are unaffected.

## Honda, Swindon: machinery

ONS here is Swindon's machinery and transport equipment block. Honda's financial years end in March, so each counts in the calendar year it mostly covers.

| Year | Honda GVA | ONS, Apr 2025 | ONS, Sep 2026 |
|---|---|---|---|
| 2015 | 198 | 694 | 596 |
| 2016 | 246 | 858 | 758 |
| 2017 | 238 | 913 | 784 |
| 2018 | 239 | 808 | 682 |
| 2019 | 311 | 854 | 742 |
| 2020 | 273 | 732 | 595 |
| 2021 | | 420 | 277 |
| 2022 | | 657 | 262 |
| 2023 | | 761 | 285 |
| 2024 | | | 239 |

**What it says.**

- **The step is Honda's.** The block falls by £312 million (April 2025) or £318 million (September 2026) from 2020 to 2021. Honda's last full year was £273 million (about £258 million without its furlough money) and the year before £311 million. The company's last accounts run to March 2021, and it's now in liquidation.
- **Honda was 30–60% of the block** in 2012–2020 (latest edition), with 2,800–3,800 staff.
- **Year to year, it fits too.** Changes correlate at 0.61 in the same year and 0.15 a year later, over nine years.
- **The two editions differ after the closure.** April 2025 had the block back up to £657–761 million in 2022–2023. September 2026 has it flat at £240–285 million.

**BMW (UK) Manufacturing** (added 23 November 2026). The register search found no large machinery firm registered in Swindon. But BMW (UK) Manufacturing, registered in Rushmoor, runs Plant Swindon (its pressings plant) with Plant Oxford and Hams Hall. Its accounts don't split staff or value by plant, so only an unknown share of its GVA belongs to Swindon.

| Year | BMW (UK) Manufacturing, all plants | ONS, Apr 2025 | ONS, Sep 2026 |
|---|---|---|---|
| 2019 | 418 | 854 | 742 |
| 2020 | 349 | 732 | 595 |
| 2021 | 425 | 420 | 277 |
| 2022 | 408 | 657 | 262 |
| 2023 | 419 | 761 | 285 |
| 2024 | 327 | | 239 |

- **BMW's GVA is flat in 2021–2023,** at £408–425 million for all three plants, with 3,400–3,800 staff. The register search found no other large machinery firm in Swindon. So nothing in the accounts read could have added £340 million to Swindon's block between 2021 and 2023, as April 2025 did.
- **The accounts back September 2026,** whose flat £262–285 million fits a block with Honda gone and BMW's pressings plant left. Both BMW's GVA and the latest edition fall in 2024.

## Luton: the airlines

ONS here is Luton's land, water and air transport block. The firms are easyJet Airline Company (the lead), TUI Airways and Wizz Air UK.

- Their financial years end in September (Wizz Air UK's in March), so "2020" is October 2019 to September 2020, five months of it before the pandemic.
- Their staff fly from many UK airports: about 11,000–14,000 at easyJet and 3,600–4,000 at TUI Airways. ONS rightly puts most of their value elsewhere, so the firms are four to five times ONS's Luton figure. The level isn't the test here; the shape is.

| Year | Airlines' GVA | ONS, May 2022 | ONS, Apr 2023 | ONS, Apr 2024 | ONS, Sep 2026 |
|---|---|---|---|---|---|
| 2018 | 2,040 | 448 | 418 | 407 | 407 |
| 2019 | 2,028 | 523 | 494 | 492 | 488 |
| 2020 | 690 | 183 | 204 | 596 | 595 |
| 2021 | 235 | | −164 | 592 | 612 |
| 2022 | 1,927 | | | 1,042 | 546 |

easyJet's GVA was £1,408 million, £1,728 million, £402 million, £67 million and £1,322 million over these years. TUI Airways' was £612 million, £273 million, £272 million, £147 million and £605 million. Wizz Air UK's is £16–27 million.

**What it says.**

- **2020: the older editions fit.** The airlines' GVA fell by two-thirds. May 2022 and April 2023 had Luton falling by 65% and 59%. From April 2024 it rises by 21–22%. Nothing in these accounts supports a rise.
- **2021: the later editions have the sign right.** The airlines' GVA stayed positive, so April 2023's negative figure was wrong for Luton. Case checks showed it came from a national change that was shared out to the regions.
- **2022: the editions move away from the airlines.** Their GVA rose eightfold. April 2024 had Luton up by three-quarters, April 2025 up 3%, and September 2026 down 11%.
- **The question for ONS:** what in the April 2024 edition lifted the East's air transport in 2020, when the airlines' own accounts fell?

**The tour operators** (TUI UK and easyJet Holidays) had negative GVA in 2020 (−£414 million) and 2021 (−£235 million), then £76 million, £174 million and £325 million in 2022–2024.

- The block they sit in also holds employment agencies and security firms. It stays positive and rises, from £621 million in 2020 to £1,179 million in 2024 (latest edition).
- The firms' rise in 2022 (+£311 million) is close to the block's (+£400 million), but there are too few years to test.

## The Humber: refining

ONS here is North and North East Lincolnshire's petroleum, chemicals and minerals block. The firms are Phillips 66 (Humber refinery, the lead; it reports in dollars) and Prax Lindsey Oil Refinery (its year ends in February from 2021).

| Year | Refiners' GVA | ONS, Apr 2023 | ONS, Apr 2024 | ONS, Apr 2025 | ONS, Sep 2026 |
|---|---|---|---|---|---|
| 2017 | 740 | 1,149 | 1,154 | 1,154 | 1,148 |
| 2018 | 888 | 1,018 | 1,026 | 1,026 | 1,038 |
| 2019 | 673 | 1,655 | 1,660 | 1,660 | 1,600 |
| 2020 | −359 | 1,541 | 1,188 | 1,179 | 1,192 |
| 2021 | 392 | 2,028 | 1,979 | 1,958 | 1,892 |
| 2022 | 1,454 | | 2,665 | 1,900 | 1,459 |
| 2023 | 736 | | | 1,364 | 1,493 |
| 2024 | 383 | | | | 1,623 |

Phillips 66's GVA was £580 million in 2017, −£199 million in 2020 and £1,351 million in 2022. Prax's ranges from −£161 million (2020) to £178 million (2016). Prax's accounts were read to February 2024, so 2024 is Phillips 66 alone.

**What it says.**

- **2022: the latest edition is about the refiners alone.** Over three editions ONS took 2022 from £2,665 million to £1,459 million. The two refiners made £1,454 million. That leaves about £5 million for every other firm in the block, and the area had about 1,050 chemicals jobs. So either the latest edition has gone too low, or not all of the refiners' GVA belongs here. Phillips 66 Limited is registered in the City, and its accounts may cover more than the refinery (unchecked).
- **Other years don't follow the margins.**
  - In 2020 the refiners lost £359 million, but every edition has the block at £1.1–1.5 billion.
  - In 2023–2024 the refiners' GVA fell (£736 million, then £383 million) while ONS's rose (£1,493 million, then £1,623 million).
- **The refiners are 64–86% of the block in 2017–2018,** but under half in 2019 and 2021.

**The area's other firms** (added 23 November 2026). The register search listed 18 firms registered in North or North East Lincolnshire with full or group accounts and a SIC code in petroleum, chemicals, plastics or minerals (19–23). Their accounts for about 2018–2024 were read. They include Tronox Pigment UK, Lenzing Fibers Grimsby, Jotun Paints, Dunlop Oil & Marine and ProAmpac's two plants. Three file group accounts and are left out (Singleton Birch, about £20 million a year, and two smaller firms).

Wren Kitchens is shown apart. It's a kitchen maker, but its main SIC on the register is 23700 (cutting and shaping stone). If ONS's register codes it the same way, its value sits in this block.

| Year | Refiners | Chemicals firms (17) | Both | Wren Kitchens | ONS, Apr 2024 | ONS, Apr 2025 | ONS, Sep 2026 |
|---|---|---|---|---|---|---|---|
| 2018 | 888 | 156 | 1,044 | 163 | 1,026 | 1,026 | 1,038 |
| 2019 | 673 | 185 | 859 | 243 | 1,660 | 1,660 | 1,600 |
| 2020 | −359 | 211 | −149 | 267 | 1,188 | 1,179 | 1,192 |
| 2021 | 392 | 212 | 604 | 385 | 1,979 | 1,958 | 1,892 |
| 2022 | 1,454 | 190 | 1,645 | 436 | 2,665 | 1,900 | 1,459 |
| 2023 | 736 | 217 | 953 | 385 | | 1,364 | 1,493 |

- **The chemicals firms are small and steady,** at £156–217 million a year together.
- **2022: the latest edition is below the firms registered in the area.**
  - The refiners and chemicals firms made £1,645 million, and the latest edition has the whole block at £1,459 million.
  - April 2025's £1,900 million leaves £255 million for group-filers, smaller firms and firms registered elsewhere, which is plausible.
  - April 2024's £2,665 million is too high, even with Wren (£2,081 million in all).
  - So the accounts support April 2025 for 2022, and September 2026's cut went too far.
- **Other years still don't follow the firms.** In 2018 they match ONS almost exactly (£1,044 million against £1,026–1,038 million). But in 2019–2021 ONS is £0.8–1.4 billion above them (£0.6–1.1 billion with Wren), including 2020, when the refiners lost money.

## Milton Keynes: motor trades

ONS here is Milton Keynes's motor trades block. The firms are Volkswagen Group UK (the lead) and Mercedes-Benz UK, both importers with head offices there.

| Year | VW and Mercedes | ONS, Apr 2023 | ONS, Apr 2024 | ONS, Apr 2025 | ONS, Sep 2026 |
|---|---|---|---|---|---|
| 2017 | 485 | 1,983 | 2,011 | 2,011 | 2,015 |
| 2018 | 444 | 2,022 | 2,027 | 2,027 | 2,039 |
| 2019 | 504 | 1,969 | 1,939 | 1,939 | 1,968 |
| 2020 | 386 | 1,441 | 1,164 | 1,164 | 1,182 |
| 2021 | 360 | 1,833 | 958 | 906 | 940 |
| 2022 | 370 | | 949 | 2,265 | 2,456 |
| 2023 | 481 | | | 2,211 | 2,298 |
| 2024 | 494 | | | | 2,300 |

VW's GVA is £214–339 million a year and Mercedes-Benz UK's £82–258 million.

**What it says.**

- **The firms are flat through 2020–2022,** at £360–390 million.
  - April 2024 halved 2021, from £1,833 million to £958 million. April 2025 then more than doubled 2022, from £949 million to £2,265 million.
  - Neither move shows in these two companies.
- **They're a minority of the block:** 15–38% of the latest edition's figure. They employ 1,400–1,950 of the area's 4,500–6,000 motor trades jobs. The swings must come from other firms, or from how the block is estimated.
- **Year to year,** changes correlate at 0.53 in the same year and −0.33 a year later, over eight years.
- **An older swing:** the December 2018 edition had the block at £3,059–3,659 million in 2016–2017. Later editions brought it down in steps, to £1,730–2,020 million from April 2023, nearer the firms' flat line.

## Lambeth: wholesale

ONS here is Lambeth's wholesale block. The firms are Shell's three trading companies at the Shell Centre:

- **Shell International Trading and Shipping (the lead)** employs the traders, 800–1,300 of them. It charges its costs on, so its GVA is mostly its staff costs.
- **Shell Trading International** keeps the trading margin. It reports in dollars, and its staff are the first company's.
- **Shell U.K. Oil Products** is small: about £25 million of GVA.

| Year | Shell's GVA | ONS, Apr 2024 | ONS, Apr 2025 | ONS, Sep 2026 |
|---|---|---|---|---|
| 2012 | 300 | 1,510 | 1,510 | 1,562 |
| 2014 | 339 | 1,749 | 1,748 | 1,811 |
| 2016 | 392 | 1,673 | 1,673 | 1,758 |
| 2018 | 155 | 1,943 | 1,943 | 2,018 |
| 2019 | 634 | 1,969 | 1,969 | 2,032 |
| 2020 | 799 | 1,056 | 1,055 | 1,088 |
| 2021 | 645 | 1,379 | 1,449 | 1,490 |
| 2022 | 984 | 1,855 | 2,366 | 3,396 |
| 2023 | 1,116 | | 2,317 | 2,625 |
| 2024 | 736 | | | 2,229 |

The 2020 figure leaves out Shell U.K. Oil Products, whose accounts for that year weren't read.

**What it says.**

- **Shell is 8–43% of the block,** in every year but 2020. Its two employing companies have 1,200–1,600 staff, about half of Lambeth's 2,000–2,500 wholesale jobs. So Shell earns less per job than ONS's figure for the rest of the block, which isn't what a booking case predicts. Either other firms in Lambeth earn more, or ONS's level isn't built from firms like this.
- **2020 goes the wrong way.** Shell's GVA rose, from £634 million to £799 million. ONS's block halved, from £2,032 million to £1,088 million.
- **2022.** Shell's GVA rose by £339 million. April 2024's rise for that year (+£476 million) is closest. September 2026 put 2022 up by £1,906 million on 2021 and added £1,030 million to the previous edition. That's more than Shell's whole GVA.
- **Year to year,** changes correlate at 0.37 in the same year and −0.82 a year later, over nine years. Neither suggests ONS is measuring these firms.

## Leasing near Bristol

ONS here is the rental and leasing block for Bath and North East Somerset, North Somerset and South Gloucestershire. The firms are ALD Automotive (the lead) and Ford Fleet Management UK, both registered at Emersons Green in South Gloucestershire. Motability Operations is shown on its own, because its accounts name offices in Bristol, London and Edinburgh, not which part of Bristol. A lessor's GVA is mostly depreciation of the vehicles it leases out: £159–406 million a year of ALD's.

| Year | ALD and Ford Fleet | Motability | ONS, Apr 2025 | ONS, Sep 2026 |
|---|---|---|---|---|
| 2010 | 120 | 42 | 175 | 250 |
| 2011 | 158 | 45 | 257 | 351 |
| 2012 | 205 | 48 | 671 | 674 |
| 2013 | 253 | 53 | 999 | 992 |
| 2015 | 306 | 615 | 1,708 | 1,680 |
| 2017 | 346 | 1,146 | 1,983 | 1,850 |
| 2019 | 379 | 316 | 2,413 | 2,376 |
| 2021 | 376 | 990 | 2,764 | 2,827 |
| 2022 | 412 | 962 | 2,919 | 3,429 |
| 2023 | 471 | 890 | 3,246 | 3,759 |
| 2024 | 540 | 1,449 | | 3,951 |

**What it says.**

- **The 2011–2012 step isn't ALD's.** ONS's block rises by £323–414 million; ALD's GVA by £47 million.
- **ALD grows with the block, but falls behind it.**
  - Changes go the same way in 12 of 14 years, but correlate at only 0.27.
  - ALD was about 45% of the block in 2009–2011 and 12–30% since.
  - Its staff grew from about 240 (2009) to 740 (2023), against 1,250–3,450 leasing jobs in the area.
- **Motability isn't in this series.** Its GVA jumps in 2015, from £54 million to £615 million: its turnover rose from £2.0 billion to £3.0 billion, and its accounts start showing depreciation on leased cars (why is unchecked). ONS's block has no jump, and changes correlate at −0.16.
- **The latest edition raised 2022–2023 by about £510 million** on the one before, and 2009–2011 by about £75–95 million a year. Neither shows in ALD's accounts.

## Cheshire West: research

ONS here is Cheshire West and Chester's research and advertising block. The firm is Shell Research, whose Thornton centre was the lead. Its accounts read name no site, and it's registered in Lambeth.

| Year | Shell Research GVA | Its staff | ONS, Sep 2026 |
|---|---|---|---|
| 2010 | 52 | | 621 |
| 2011 | 75 | | 627 |
| 2012 | 68 | 589 | 594 |
| 2013 | 69 | 552 | 552 |
| 2014 | 85 | 477 | 548 |
| 2015 | 77 | 454 | 26 |
| 2016 | 92 | 428 | 24 |

**What it says.**

- **The fall isn't in Shell Research's accounts.** The block loses £522 million in 2015, in every edition. Shell Research's GVA doesn't fall, and its staff shrink gradually, by 160 over four years. The area's research jobs fell from about 900 to 225 in 2014.
- **It was never most of the block:** 8–16% of ONS's figure before 2015.
- **So either the Thornton work moved within the company** (its staff and GVA held up), or the value ONS had in the area belonged to another firm. A register search for research firms in Cheshire West in 2010–2014 would tell.

## Swindon: energy

ONS here is Swindon's energy and water block. The firm is Npower, whose head office was at Windmill Hill; the hand sort guessed it. December 2019's revision raised the block for every year it covered.

| Year | Npower GVA | ONS, Dec 2018 | ONS, Dec 2019 | Added |
|---|---|---|---|---|
| 2012 | 238 | 476 | 1,157 | 681 |
| 2013 | −6 | 487 | 1,220 | 733 |
| 2014 | 170 | 566 | 1,345 | 779 |
| 2015 | 235 | 477 | 1,374 | 897 |
| 2016 | 193 | 499 | 1,057 | 558 |
| 2017 | 171 | 492 | 729 | 237 |

Npower's 2013 figure is net of a £220 million gain on a disposal.

**What it says.**

- **Npower is too small.** December 2019 added £560–900 million a year in 2012–2016, about three to five times Npower's whole GVA. And not all of Npower was in Swindon: it had 1,900–2,550 staff.
- **Later years point elsewhere too.** Npower wound down from 2021: its GVA was about nil in 2022–2023, with 475 staff in 2023. Meanwhile ONS's block rose to £1,437 million in 2023 and £1,581 million in 2024 (latest edition).
- **So the firm behind Swindon's energy GVA hasn't been found.**

**RWE Generation UK** (added 23 November 2026). The register search found this power generator registered in Swindon (Windmill Hill). Its accounts to 2013 are under the name RWE Npower plc. They describe a fleet of gas-fired and other power stations across Great Britain (Pembroke, Staythorpe, Didcot and others), with 790–2,580 staff. Its GVA, with the hedge revaluations taken out (see Checks):

| Year | RWE Generation UK | Npower | Both | ONS, Dec 2018 | ONS, Dec 2019 | ONS, Sep 2026 |
|---|---|---|---|---|---|---|
| 2012 | 423 | 238 | 661 | 476 | 1,157 | 1,156 |
| 2013 | 210 | −6 | 204 | 487 | 1,220 | 1,230 |
| 2014 | 115 | 170 | 285 | 566 | 1,345 | 1,373 |
| 2015 | 199 | 235 | 434 | 477 | 1,374 | 1,424 |
| 2016 | 245 | 193 | 438 | 499 | 1,057 | 1,065 |
| 2017 | 149 | 171 | 320 | 492 | 729 | 715 |
| 2020 | 19 | 220 | 239 | | | 715 |
| 2021 | 312 | −81 | 231 | | | 372 |
| 2022 | 892 | 7 | 899 | | | 826 |
| 2023 | −93 | −3 | −96 | | | 1,437 |

- **The two companies are about the size of the December 2018 edition's figures,** not December 2019's: £204–661 million a year in 2012–2017, against £476–566 million and £729–1,374 million.
- **Their shape doesn't fit.** Changes correlate at −0.44 in the same year over nine years for RWE alone. In 2023 both companies were in loss while ONS's block rose to £1,437 million.
- **RWE's value is made at power stations elsewhere,** and ONS's files say value is placed where the activity takes place. So this firm was never likely to sit wholly in Swindon.
- **Thames Water is in Swindon too.** Its accounts name its customer contact centre there, and 175 new jobs in Swindon in 2022/23. If ONS shares a firm's value between its sites by staff, part of Thames Water's lands in Swindon's energy and water block. Its accounts don't give staff by site, so the share isn't known. See the next section.

## Thames Water: how its value is measured

Added 23 November 2026. Thames Water Utilities is the regulated water and sewerage company for London and the Thames Valley, with its head office in Reading. It came up in the Swindon search, but it says more about measurement than about Swindon.

The comparison is with ONS's water supply and sewerage block (SIC 36–37) for London, at region level (ITL1), where that block is published on its own in every edition. Most of London is Thames Water's area; a few other companies supply parts of outer London, and Thames Water also serves the Thames Valley. The company files group accounts for itself and its financing subsidiaries, all UK, so the group's figures are used. Its years end in March and count in the calendar year before.

| Year | Thames Water GVA | Staff | London, Dec 2018 | London, Dec 2019 | London, Sep 2026 | Latest as a share of Thames Water |
|---|---|---|---|---|---|---|
| 2012 | 1,205 | 4,681 | 910 | 1,385 | 1,410 | 117% |
| 2014 | 1,459 | 4,809 | 889 | 1,353 | 1,388 | 95% |
| 2016 | 1,417 | 4,967 | 739 | 1,225 | 1,249 | 88% |
| 2017 | 1,350 | 5,421 | 727 | 1,118 | 1,187 | 88% |
| 2018 | 1,383 | 6,063 | | 923 | 1,131 | 82% |
| 2019 | 1,511 | 6,296 | | | 1,204 | 80% |
| 2020 | 1,469 | 6,525 | | | 1,417 | 96% |
| 2021 | 1,526 | 7,082 | | | 1,166 | 76% |
| 2022 | 1,540 | 7,242 | | | 1,152 | 75% |
| 2023 | 1,785 | | | | 1,226 | 69% |
| 2024 | 1,756 | | | | 1,217 | 69% |

**What its accounts show.**

- **Steady growth in GVA, falling profit.** Thames Water's GVA rose from £1.2 billion to £1.8 billion between 2012 and 2024. The growth is in depreciation (£458 million to £779 million) and staff costs (£198 million to £513 million). Operating profit fell, from £742 million in the year to March 2016 to £356 million in the year to March 2023.
- **GVA is measured before interest.** Value added is what the business produces, before it pays its lenders. So Thames Water's debt doesn't reduce its GVA: its accounts show finance expense of £700 million in the year to March 2023, against operating profit of £356 million. Its GVA rose steadily while its finances failed, and both are true at once.
- **Penalties are costs in the accounts but not in national accounts.** The year to March 2025 charges £104 million for Ofwat's wastewater investigation and £18 million for its dividend investigation. National accounts treat fines as transfers, not costs of production, so on their basis Thames Water's GVA for 2024 would be about £122 million higher than shown here.
- **Its own building work counts as output.** Thames Water capitalised £227–303 million a year of its own staff's work on its assets in the years to March 2022–2025 ("own works capitalised"). National accounts count that as output, and so does GVA from accounts here, since staff costs are taken in full.

**What ONS shows.**

- **One edition raised the whole industry by half.** December 2019 lifted UK water and sewerage GVA from £9.4 billion to £13.7 billion for 2012, and similarly for every year back to 2009. London's rose with it, from £0.91 billion to £1.39 billion. Nothing in Thames Water's accounts changed. Before that edition, London's water and sewerage was 52–76% of Thames Water's GVA in 2012–2017, which is plausible for a company that also serves the Thames Valley. After it, London was 83–115% for the same years. Which Blue Book 2019 change did this isn't yet known: its change articles haven't been read.
- **Since then, London hasn't followed the company.** In the latest edition, London's water and sewerage is flat at £1.1–1.4 billion while Thames Water's GVA rose by half. London's share of the company's GVA slides from 117% in 2012 to 69% in 2023–2024. Year-to-year changes correlate at only 0.16 in the same year, over 12 years.
- **A question for ONS:** what did December 2019 change in water and sewerage, and how is a regional water company's value placed between London and the Thames Valley?

## Southampton: cruise lines

The company number taken for Carnival UK, at Carnival House in Southampton, files Carnival plc's annual report: group accounts in dollars, covering Costa and AIDA as well as P&O Cruises and Cunard. The report says Cunard and P&O Cruises (UK) are divisions of Carnival plc, so there are no UK company figures to compare. This lead needs another source.

## What these cases show

1. **When a large firm stops, ONS's area series drops by about its GVA, in the right year.** Honda is the clearest case in the whole chunk. That's evidence the regional series does pick up real events at firm level, at least for manufacturing with a single site.
2. **Accounts can sometimes say which edition is right, and each answer is a specific question for ONS.** Luton's 2020 fits the older editions. Milton Keynes' 2021–2022 fits no edition's swings. The Humber's latest 2022 is below what the firms registered there made.
3. **The booking cases aren't one firm's margin.** In Lambeth, Milton Keynes and the leasing area, the firms that seemed to explain the high GVA per job are a minority of it. Lambeth is the sharpest case: Shell's companies have about half the jobs and a tenth to two-fifths of the GVA. Unless other firms turn up, the high levels aren't these firms' own value placed where they sit.
4. **Leads from the hand sort need checking before they're believed.** Two of the three new leads didn't hold up: Npower was too small, and Carnival's accounts are worldwide.
5. **Reading accounts needs care.** Four layouts (dividends inside operating profit, leased-asset depreciation shown apart, staff costs recharged, hedge revaluations inside operating profit) would each have changed a case's answer. The fixes are now general, in `03_firm_years.R`.
6. **A big firm's value and its measured industry can part ways.** Thames Water's GVA rose by half while London's measured water and sewerage stayed flat. And one edition, December 2019, raised the whole UK industry by half with nothing changing in the companies.

## Register searches, 23 November 2026

These are the searches for the firms the cases haven't found, done with companieshouseopen's `analysis/gva_vintage_cases/04_register_search.R`. The searches are listed in `register_searches.csv` there, and the results are in `local/reports/gva_vintage_cases/data/register_search.csv`. Two routes:

- **The register:** companies registered in the area with a SIC code in the industry. The register here holds every company seen since June 2018, at its latest office, so firms dissolved before 2018 are missing.
- **Named in accounts:** large employers (1,000+ staff in the gender pay gap file) that file on paper, whose latest accounts were read for the paper filers' work, and which name a place in the area.

Sizes are the largest staff and turnover in our accounts data, the 2024 gender pay gap size band, and GVA from the paper filers' reads of their latest accounts. Facts about the firms beyond these are unchecked.

| Open question | What the search found | Next |
|---|---|---|
| Swindon machinery after Honda | Nothing large registered in Swindon: the biggest is Multivac UK, with 157 staff. BMW (UK) Manufacturing, registered in Rushmoor, names Swindon in its accounts (2,946 staff and £296 million of GVA across its sites) | Dug the same day: BMW's GVA is flat, which backs September 2026 (see Honda, Swindon) |
| Swindon energy | RWE Generation UK plc is registered in Swindon (500–999 staff in the pay gap file). Thames Water Utilities names Swindon in its accounts (5,000–19,999 staff) | RWE and Thames Water were dug the same day (see Swindon: energy, and Thames Water) |
| Cheshire West research | Nothing large: BMG Research (304 staff), and SGS United Kingdom (testing, 1,438 staff) | The register can't see firms dissolved before 2018, so 2010–2014 needs another source |
| Leasing | Nothing near ALD's size: Power Electrics (300 staff), Plantforce Rentals (212), Kelston Sparkes (141), Danco International (111) | The £2–4 billion isn't firms registered in the area. A lessor registered elsewhere with staff there is next |
| Lambeth wholesale | White Stuff (1,265 staff, £42 million of GVA), Holland Bazaar (£167 million turnover), ViewSonic Europe (£127 million turnover), and smaller firms | Lambeth's level still isn't explained by firms registered there |
| Milton Keynes motor trades | Scania (Great Britain) (1,691 staff, £247 million of GVA) and Marshall Motor Group (2,514 staff, £142 million), with dealers such as Truckeast, Haydock Commercial Vehicles and Pentagon | Add Scania and Marshall to the dig. With VW and Mercedes, they'd be well under half the block |
| Humber chemicals | Tronox Pigment UK and Jotun Paints (250–499 staff each), ProAmpac's two plants (278 and 135 staff), Singleton Birch (175). Air Products names Immingham in its accounts | Dug the same day, with all 18 firms filing full accounts there: £190 million in 2022, so the latest edition is too low (see The Humber) |

Pharmaceuticals is in [gva_vintages_case_pharma.md](gva_vintages_case_pharma.md).

## Next

- **A second dig** for the leads still open: Scania (Great Britain) and Marshall Motor Group in Milton Keynes; and, for pharmaceuticals, Alliance Pharmaceuticals, Porton Biopharma and the Hertfordshire firms. Vertex, RWE Generation UK, BMW (UK) Manufacturing, Thames Water and the Humber firms were dug on 23 November.
- **Questions for ONS, when the time comes:**
  - what lifted the East's air transport for 2020 in April 2024;
  - why Milton Keynes' motor trades swung in April 2024 and April 2025;
  - what took the Humber's 2022 down over three editions, to below what the firms registered there made;
  - what December 2019 changed in water and sewerage, which rose by about half nationally, and how a regional water company's value is placed between London and the Thames Valley.
- **Southampton's cruise lines:** look for a UK operating company, or drop the lead.
