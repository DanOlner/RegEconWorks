# The other cases: what the firms' accounts say

Run 19 November 2026 by Claude Code, at Dan's request. This follows the pharmaceuticals case ([gva_vintages_case_pharma.md](gva_vintages_case_pharma.md)) and covers the rest of the revised dig in [gva_vintages_case_checks.md](gva_vintages_case_checks.md): Cheshire West (case 13), the leasing near Bristol (15), Luton (18–22), Lambeth (23), Milton Keynes (24) and the Humber (26). It also covers the three new leads from the hand sort in [gva_vintages_search.md](gva_vintages_search.md): Honda in Swindon, Swindon energy and Southampton's cruise lines. The accounts were read in companieshouseopen (`analysis/gva_vintage_cases/`). The comparison is `code/gva_vintages/15_cases.R` here.

All figures are £ million, current prices. Firms' figures are GVA from their accounts: operating profit, less gains on disposals, plus staff costs, plus depreciation, amortisation and impairment. None of these firms reports much research spending, so the research adjustment the pharmaceuticals case needed makes little difference here. Firm names come from the companies' own accounts; anything else about the firms is marked unchecked.

## In short

- **One real event checks out cleanly.** Honda's Swindon car plant made £200–340 million of GVA a year until 2020. Then the company stopped. ONS's Swindon machinery block falls by about £315 million in 2021, in both recent editions. That's the firm's size, in the right year.
- **Where editions disagree, accounts can sometimes pick one.**
  - **Luton, 2020.** The airlines' GVA fell by two-thirds. The May 2022 and April 2023 editions had Luton's transport falling by 60–65%. From April 2024 it rises by about a fifth. The accounts back the older editions.
  - **The Humber, 2022.** The two refiners alone made £1.44 billion. The latest edition has the whole block at £1.46 billion, down from £2.67 billion two editions before. That leaves almost nothing for the area's chemicals firms, so the latest may now be too low.
  - **Milton Keynes, 2021–2022.** VW's and Mercedes' GVA is flat. The April 2024 edition halved 2021, and the April 2025 edition more than doubled 2022. Neither move shows in their accounts.
- **The booking cases are not one firm's margin.** In Lambeth, Milton Keynes and the leasing area, the obvious large firms account for only 8–43% of ONS's figure for the area's industry. In Lambeth, Shell's companies employ about half the industry's jobs but earn a tenth to two-fifths of its GVA.
- **Two leads don't hold up.**
  - **Cheshire West.** Shell Research's GVA didn't fall in 2015, when the area's research block lost £520 million.
  - **Swindon energy.** Npower's GVA is a fifth to a third of what December 2019 added to the area each year.
- **One lead can't be tested.** The company number taken for Southampton's cruise lines files Carnival plc's worldwide group accounts, with no UK figures of its own.
- **Year-to-year correlations** are only worth reading for the five firm groups with eight or more years. Honda's same-year correlation is the strongest of any case (0.61, against 0.15 a year later). There's no sign of the one-year lag.

## What was read

Nineteen companies, 159 sets of accounts, made up to 2010–2024. As in the pharmaceuticals case, each set gives two years, its own and the comparative.

| Case | Companies | Area and industry block (ITL3) |
|---|---|---|
| Honda, Swindon | Honda of the U.K. Manufacturing | Swindon, machinery and transport equipment (SIC 28–30) |
| Luton airlines | easyJet Airline Company, TUI Airways, Wizz Air UK | Luton, land, water and air transport (SIC 49–51) |
| Luton tour operators | TUI UK, easyJet Holidays | Luton, employment, tourism and security (SIC 78–80) |
| The Humber | Phillips 66, Prax Lindsey Oil Refinery | North and North East Lincolnshire, petroleum, chemicals and minerals (SIC 19–23) |
| Milton Keynes | Volkswagen Group UK, Mercedes-Benz UK | Milton Keynes, motor trades (SIC 45) |
| Lambeth | Shell International Trading and Shipping, Shell Trading International, Shell U.K. Oil Products | Lambeth, wholesale (SIC 46) |
| Leasing | ALD Automotive, Ford Fleet Management UK; Motability Operations | Bath and North East Somerset, North Somerset and South Gloucestershire, rental and leasing (SIC 77) |
| Cheshire West | Shell Research | Cheshire West and Chester, research and advertising (SIC 72–73) |
| Swindon energy | Npower | Swindon, energy and water (SIC 35–39) |
| Southampton cruise lines | Carnival UK Ltd. (its filings are Carnival plc's) | Southampton, transport (SIC 49–51) |

Each case compares its firms with ONS's figure for the area's industry block in two editions: the edition where the case's change came, and the one before. `case_firm_vs_editions.csv` has every edition.

**Checks.**

- **Every figure was looked for in the text it came from.** 98.1% were found as printed (3,273 of 3,335).
- **Each year's figures were compared with the comparative column of the next year's accounts.** 41 figures still differ by more than 5%, leaving out Carnival.
  - The largest left are Npower's 2014 (turnover, profit and depreciation all differ, which looks like a restatement), VW's 2016 amortisation (£12.2 million against £1.2 million) and Prax's 2021–2022 operating profit (£13–32 million against £5–17 million).
  - None of these changes a finding.
- **Checked against the page by hand, and corrected in `overrides.csv` with the reasons:**
  - Shell Trading International's 2012 accounts were read in units when they're in thousands of dollars.
  - Shell International Trading and Shipping's 2012–2013, VW's 2020 and easyJet Holidays' 2024 staff costs have no printed total. The lines were added up by hand.
  - VW's 2024 notes page has a garbled text layer, so it was read from the page image.
  - OCR misread one Phillips 66 dividend figure.
- **Three accounting layouts would each have changed a case's answer.** `03_firm_years.R` now handles each one:
  - **Dividends counted in operating profit.** Phillips 66 put dividends from its investments above operating profit until 2021. Leaving them in would have overstated its GVA by $99–294 million a year.
  - **Depreciation of leased-out cars shown separately.** Motability puts the depreciation of the cars it leases out on its own line. Without it, its GVA would be understated by £0.3–1.2 billion a year.
  - **Staff costs that are a recharge.** Shell Trading International's "staff costs" are a charge from Shell International Trading and Shipping, which employs the traders. Without the fix, they'd be counted twice.
- **Not done here:** a full hand check of each lead firm against the page, as was done for AstraZeneca UK. The pages above were checked; the rest relies on the figure and column checks.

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

- **The step is Honda's.** The block falls by £312 million (April 2025) or £318 million (September 2026) from 2020 to 2021. Honda's last full year was £273 million and the year before £311 million. The company's last accounts run to March 2021, and it's now in liquidation.
- **Honda was 30–60% of the block** in 2012–2020 (latest edition), with 2,800–3,800 staff.
- **Year to year, it fits too.** Changes correlate at 0.61 in the same year and 0.15 a year later, over nine years.
- **The two editions differ after the closure.** April 2025 had the block back up to £657–761 million in 2022–2023. September 2026 has it flat at £240–285 million. The accounts can't say whether another firm grew into the gap; a register search could.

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
| 2020 | −377 | 1,541 | 1,188 | 1,179 | 1,192 |
| 2021 | 374 | 2,028 | 1,979 | 1,958 | 1,892 |
| 2022 | 1,437 | | 2,665 | 1,900 | 1,459 |
| 2023 | 716 | | | 1,364 | 1,493 |
| 2024 | 383 | | | | 1,623 |

Phillips 66's GVA was £580 million in 2017, −£216 million in 2020 and £1,333 million in 2022. Prax's ranges from −£161 million (2020) to £178 million (2016).

**What it says.**

- **2022: the latest edition is about the refiners alone.** Over three editions ONS took 2022 from £2,665 million to £1,459 million. The two refiners made £1,437 million. That leaves about £20 million for every other firm in the block, and the area had about 1,050 chemicals jobs. So either the latest edition has gone too low, or not all of the refiners' GVA belongs here. Phillips 66 Limited is registered in the City, and its accounts may cover more than the refinery (unchecked).
- **Other years don't follow the margins.**
  - In 2020 the refiners lost £377 million, but every edition has the block at £1.1–1.5 billion.
  - In 2023–2024 the refiners' GVA fell (£716 million, then £383 million) while ONS's rose (£1,493 million, then £1,623 million).
- **The refiners are 64–86% of the block in 2017–2018,** but under half in 2019 and 2021.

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
| 2022 | 982 | 1,855 | 2,366 | 3,396 |
| 2023 | 1,116 | | 2,317 | 2,625 |
| 2024 | 736 | | | 2,229 |

The 2020 figure leaves out Shell U.K. Oil Products, whose accounts for that year weren't read.

**What it says.**

- **Shell is 8–43% of the block,** in every year but 2020. Its two employing companies have 1,200–1,600 staff, about half of Lambeth's 2,000–2,500 wholesale jobs. So Shell earns less per job than ONS's figure for the rest of the block, which isn't what a booking case predicts. Either other firms in Lambeth earn more, or ONS's level isn't built from firms like this.
- **2020 goes the wrong way.** Shell's GVA rose, from £634 million to £799 million. ONS's block halved, from £2,032 million to £1,088 million.
- **2022.** Shell's GVA rose by £337 million. April 2024's rise for that year (+£476 million) is closest. September 2026 put 2022 up by £1,906 million on 2021 and added £1,030 million to the previous edition. That's more than Shell's whole GVA.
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
- **So the firm behind Swindon's energy GVA hasn't been found.** That needs a register search.

## Southampton: cruise lines

The company number taken for Carnival UK, at Carnival House in Southampton, files Carnival plc's annual report: group accounts in dollars, covering Costa and AIDA as well as P&O Cruises and Cunard. The report says Cunard and P&O Cruises (UK) are divisions of Carnival plc, so there are no UK company figures to compare. This lead needs another source.

## What these cases show

1. **When a large firm stops, ONS's area series drops by about its GVA, in the right year.** Honda is the clearest case in the whole chunk. That's evidence the regional series does pick up real events at firm level, at least for manufacturing with a single site.
2. **Accounts can sometimes say which edition is right, and each answer is a specific question for ONS.** Luton's 2020 fits the older editions. Milton Keynes' 2021–2022 fits no edition's swings. The Humber's latest 2022 looks too low once other firms are allowed for.
3. **The booking cases aren't one firm's margin.** In Lambeth, Milton Keynes and the leasing area, the firms that seemed to explain the high GVA per job are a minority of it. Lambeth is the sharpest case: Shell's companies have about half the jobs and a tenth to two-fifths of the GVA. Unless other firms turn up, the high levels aren't these firms' own value placed where they sit.
4. **Leads from the hand sort need checking before they're believed.** Two of the three new leads didn't hold up: Npower was too small, and Carnival's accounts are worldwide.
5. **Reading accounts needs care.** Three layouts (dividends inside operating profit, leased-asset depreciation shown apart, staff costs recharged) would each have changed a case's answer. The fixes are now general, in `03_firm_years.R`.

## Next

- **Register searches, which need companieshouseopen's database, then a second dig for whatever they find:**
  - machinery firms in Swindon from 2021;
  - energy firms in Swindon;
  - research firms in Cheshire West, 2010–2014;
  - other lessors in South Gloucestershire;
  - other wholesalers in Lambeth;
  - other motor trades firms in Milton Keynes;
  - chemicals firms in North and North East Lincolnshire.
- **Questions for ONS, when the time comes:**
  - what lifted the East's air transport for 2020 in April 2024;
  - why Milton Keynes' motor trades swung in April 2024 and April 2025;
  - what took the Humber's 2022 down over three editions.
- **Southampton's cruise lines:** look for a UK operating company, or drop the lead.
