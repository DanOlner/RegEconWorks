# The Annual Business Survey: a guide for this chunk

Claude Code research note, 25 November 2026, for the "uncertainty from the ABS" chunk.

It covers how the ABS is collected and turned into regional numbers, which variables we can get, how we might use them, and the processing steps that change the numbers after the survey comes in. Sources are listed at the end. Section numbers like (§5.8) refer to the [ABS technical report](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/methodologies/annualbusinesssurveytechnicalreportjanuary2024) (January 2024, last revised 10 April 2025). The [ABS QMI](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/methodologies/annualbusinesssurveyqmi) is short and mostly points to that report. Where I've checked something against our own data (`data/abs_itl1_long.csv`, 2024 edition), I say so.

## Summary: how much of an ITL1 figure is that region's own data?

This summary is for deciding what we say about how reliable the ABS is as a guide to GVA (and the other variables) at ITL1. The details and sources are in the sections below.

**Short answer.** Roughly two-thirds to four-fifths of an ITL1 figure is survey data from businesses in that region. The rest comes from ONS's model, which splits businesses that span several regions across their sites. Nothing is balanced or constrained to the national accounts on top. But the modelled part is the same one the regional accounts inherit, and nobody has measured how wrong it is.

### Three kinds of data in every ITL1 figure

ONS has split regional GVA into these three kinds ([Analysis of the extent of modelling and estimation in regional GVA](https://www.ons.gov.uk/economy/grossvalueaddedgva/articles/analysisoftheextentofmodellingandestimationinregionalgrossvalueadded/2018-03-28), 2018, for 2014 data). Its figures for the production measure are 71% ABS, and ONS says the ABS is the main source of the modelled share. So they're the best guide we have to the ABS itself.

| Kind | What it means | Share by region (not NI) | Share in the main ABS sectors |
|---|---|---|---|
| Observed | Returns from sampled businesses whose activity is all in one region | 19% to 25% | 11% (wholesale and retail) to 35% (construction) |
| Estimated | Those returns weighted up to stand for similar businesses that weren't sampled | 45% to 58% | 31% (transport) to 56% (professional services) |
| Modelled | Returns of businesses spanning regions, split between regions by ONS's model | 21% (South West) to 36% (South East) | 17% (construction) to 46% (information and communication). It's 60% to 73% in water and energy. |

- **Observed plus estimated is that region's own businesses.** Weighting up is standard survey practice, not a regional model. So by region, 64% to 79% of the value is the region's own survey data. It's lowest in London and the South East, because of headquarters and national chains, and highest in the South West and East of England.
- **Northern Ireland is the exception.** It's only 3% modelled, because NISRA collects data on businesses' Northern Ireland activity only.
- **Caveats.** These shares are for regional GVA's production measure as a whole, which has some non-ABS parts (such as rents and the public sector), and they're for 2014. A different ONS source puts 28% of the workforce in businesses spread substantially across regions in 2019 (section 4), which is consistent.

Smaller things also change the numbers:

- **A scaling factor.** One factor per variable makes the regions match the national total. It's the same for every region, so shares don't change.
- **Site classification.** Industry is each site's own activity. That moves at least 4% to 6% of aGVA between two-digit industries.
- **Suppression.** 13% of region × two-digit cells are hidden for confidentiality.
- **Revisions.** Each year is revised once. The median revision is 1.7%, and one cell in ten moves by more than 11%.

### What we know

- **It's built bottom-up** from about 73,000 businesses' compulsory returns, with about 70% response.
- **It's not balanced.** It isn't constrained to national industry totals, and it isn't a national total shared out.
- **Sampling error is measured and published.** The median CoV is about 10% for a region × two-digit cell, 6% for a section and 1.5% for a region's whole economy.
- **We know roughly how much is modelled,** from ONS's 2018 breakdown above.

### What we don't know

- **How wrong the modelled part is.** ONS has never published a test of the model, and the published SEs leave it out. It's largest in big-firm sectors, which have the smallest SEs.
- **Current or detailed shares.** ONS's breakdown is for 2014, for regional GVA rather than the ABS alone, and goes no finer than region × section (in its Annex A). Nothing is published at two-digit level.
- **Smaller gaps** are listed in section 7. They include the scaling factor's size, the calibration groups, whether imputation counts in the SEs, and why the regional UK total differs from the national release by up to 0.6%.

### On our prior

Our prior was that ITL1 ABS figures are "much more reliable than region-by-industry national accounts because direct survey data and not balanced / constrained / top down".

- **Right that the ABS skips the extra layers.**
  - There's no balancing between the income and production measures, no constraint to national industry totals, and no coverage or conceptual adjustments.
  - The only top-level step is a scaling factor that doesn't move value between regions.
  - It also has published sampling errors. The regional accounts have none: ONS says it's "not currently possible" to give them.
- **Wrong that it's much more direct within regions.**
  - For most market industries, the regional accounts use the ABS (its site-level version) as their main regional indicator. So both rest on the same survey data and the same site-splitting model.
  - ONS's breakdown has regional GVA(P) about 29% modelled overall, largely because of the ABS.
  - The ABS's advantage is fewer layers on top, not more regional data underneath.
- **"More reliable" isn't proven either way.**
  - ABS cells are noisy (median CoV 10% at two-digit), and ONS says regional ABS aGVA "is not designed to be used as a time series".
  - The regional accounts are smoother partly because they're constrained and modelled. They publish no error measures, so precision can't be compared head to head.
  - The balancing could in principle correct some ABS noise using income data, or it could add errors of its own. We can't tell which.
- **The ABS measures less.** It covers only the non-financial business economy (about two-thirds of GVA). It measures approximate GVA, in current prices only, with sites classified by their own activity. So it's a guide to business-economy value added, not to whole-economy GVA.

### Wording we could use

> At ITL1, the ABS is the most direct measure we have of business value added by region. It is built from businesses' own survey returns, isn't balanced or constrained to national totals, and comes with published sampling errors. But it isn't all regional data. Some businesses span several regions. By ONS's own estimate for 2014, they account for around a quarter to a third of the value in most regions, and more in retail, transport, energy and communications. ONS splits each such business's figures between regions with a model, and the published errors don't cover that step. The regional accounts use the same survey and the same model, then add further adjustments on top. The ABS covers about two-thirds of the economy and is in current prices only.

## Short answers to the three questions

**1. Is GVA spread over multi-site firms with a job-count proxy?** Mostly employment-based, but it isn't a straight split by jobs.

- Businesses report once, for the whole business. ONS then splits each return across the business's sites using a **regression model** (§5.8).
- The model uses each site's register employment, its industry (mainly three-digit SIC), its region and its size band. It's fitted on small businesses with one or two sites.
- So a site's share depends on its employment *and* on what small businesses of that industry, region and size typically report.
- Employment also comes in through calibration: the regional figures are calibrated to site employment on the business register (§8.2).
- The ABS *publishes* only at ITL1. Internally, though, the ABS regional system estimates smaller areas too (§5.8). Down to two-digit × ITL3 these are apportioned survey data; below that they're a straight split by site employment. Those estimates go to ad hoc requests and feed the regional accounts. They don't change the ITL1 × two-digit figures we use, with one possible exception (section 4).

Section 4 has the detail.

**2. Was I right that the negative correlation "fits regions being slices of one national sample"?** Half right, and the wording was loose.

- **Right:** there is no separate sample for each English region. Sampling strata are industry × size band × country group, so England's nine regions are cut out of shared samples (§3.2).
- **Wrong:** this doesn't apply to the whole UK. Scotland is stratified separately and Northern Ireland is surveyed separately by NISRA.
- **The data agree.** The negative correlation is entirely within England. England's SE is smaller than its nine regions' SEs combined (median ratio 0.93). But the UK's SE matches the four countries combined as if they were independent (median ratio 1.00).

Section 5 has the test.

**3. Are the regional values real survey data, or top-down allocation?** They are survey data, built bottom-up. There is no national total being shared out with an indicator, as in the regional accounts. But two steps involve modelling:

- **Apportionment.** Splitting each multi-site return across its sites, by the model in point 1. It matters most for big firms.
- **One scaling factor per variable.** This makes the regions add up to the national all-industry total. It multiplies every site by the same number, so it doesn't move value between regions. ONS doesn't publish how big it is, and the published regional SEs seem to ignore it (section 4).

"Slices" was a poor word, because it suggests a share-out. "Domains" (subsets of the sample, estimated from the businesses that fall in them) is the right term.

## 1. What the ABS is

- **Statutory.** It's an annual survey under the Statistics of Trade Act 1947. Responding is compulsory, and persistent non-responders can be taken to court and fined up to £2,500 (§4.5).
- **Size.** About 62,000 businesses in Great Britain (ONS) and about 11,000 in Northern Ireland (NISRA), so about 73,000 in total. There are around 600 questions across 38 questionnaire types: 24 long and 14 short (§2.1, §2.2).
- **Coverage.** The UK non-financial business economy, about two-thirds of GVA (§3.1):
  - In: sections B to J, L to N and R to S; part of A (01.6 and 01.7 only); and P and Q, but private provision only.
  - Out: farming itself (01.1 to 01.5); finance (K: 64, 65.3 and 66); public administration (O); medical and dental practices (86.2); households (T); and extraterritorial bodies (U).
  - Insurance (65.1 and 65.2) was collected but dropped from releases from 2012, because it was too volatile.
- **Timing.** Results for year *t* come out in April to June of *t* + 2. The 2024 regional results were published on 4 June 2026. The previous year is revised once in the same release (§1.3, §6.1).
- **Reporting period.** It's nominally the calendar year, but businesses can return any 12-month period ending up to the end of the following financial year. The QMI flags this as a possible bias when the economy is changing fast.
- **Uses.** The ABS feeds the national accounts (supply and use tables), the weights for the production and services indices, and the regional accounts. ABS aGVA was 73% to 78% of national accounts GVA in 2017 to 2021 (§8.1, table 13).

## 2. How it is gathered

### The register and three kinds of unit

The sampling frame is the Inter-Departmental Business Register (IDBR), with about 2.8 million businesses. It's built from VAT, PAYE, Companies House, Defra farm data and Northern Ireland sources (§3.1). Three units matter:

| Unit | What it is | Role in the ABS |
|---|---|---|
| Enterprise | A business, under common control | Usually the same as the reporting unit |
| Reporting unit | Where the form is sent | **The level the ABS collects at.** Big, complex enterprises can be split into several reporting units. |
| Local unit | A site: a shop, factory or office | **Not collected.** Site details (location, employment, SIC) come from the register, and BRES is "the only source of local unit (site) information" (§3.1). |

Every site has its own five-digit SIC. A reporting unit takes the SIC of the activity employing the most people, even if that's well under half its staff (§3.1).

### Sample design (§3.2)

- **A stratified random sample.** Each stratum is drawn independently.
  - The strata are six employment size bands × SIC (four-digit in England and Wales, two-digit in Scotland) × two country groups (England and Wales; Scotland).
  - Northern Ireland is sampled separately by NISRA.
  - **English regions are not strata.** The sample in each region is whatever falls there.
- **Big businesses are always surveyed.** All businesses with 250 or more employees are surveyed every year.
  - There's an exception for seven high-employment, low-turnover industries, including cleaning, security and employment agencies. There, only businesses with 1,000 or more employees are always surveyed, and half of those with 100 to 999.
  - "Inclusion markers" also pull in small businesses with high turnover.
- **Smaller businesses rotate.** They're picked using permanent random numbers and usually stay in the sample for two years, so half the sample overlaps from one year to the next.
  - Standalone businesses with 0 to 9 employees are picked for one year and then rested for at least three ("Osmotherly rules").
- **Long and short forms.**
  - Short forms ask for totals only.
  - Long forms ask for components too. 98% of businesses with 250 or more employees get them, but only 22% to 46% of smaller ones (§2.2, table 1).
  - Businesses with 250 or more employees account for over half of ABS turnover (§2.2).

### Collection (§4)

- **Timetable.** Forms go out in March and are due two months after the business's year end.
- **Response.** The targets are 64% by August and 74% by December. Non-responders get up to three reminders, then a letter to the chief executive, then enforcement.
- **What's achieved.** The QMI says response is "consistently above 70%". The files tell a slightly different story: 65.7% of sampled businesses were included in 2021 (quality file note 5) and 69.9% in 2024 (bulletin). The national quality file has rates by section and year.

## 3. From returns to published numbers

These are the processing steps after the survey comes in, in order. The last column says whether the published SE is likely to reflect each step. ONS says the SE is "the estimated value of the sampling error" (quality file note 4) and that non-sampling errors "are not easy to quantify" (QMI). So "no" is the default unless the step is part of the sample design.

| Step | What it does | Affects | In the SE? |
|---|---|---|---|
| Editing and validation (§5.1) | Checks and automatic fixes. The SELEKT tool scores each return by how suspicious it is × its impact × the variable's importance, and the worst go to staff. | All variables | No |
| Imputation (§5.2) | Fills in **large** non-responders (250 or more employees, or high turnover). It applies the median ratio of this year to last year among similar responders, within four-digit SIC (falling back to three- or two-digit), to last year's return or to register turnover. Figures from short-term surveys can be used instead where they exist. | Big-business cells | Probably not. These businesses are in the always-surveyed group, which has no sampling variance. ONS doesn't say how imputed values enter the variance. |
| Non-response by small businesses (§5.2, §5.4) | Not imputed. The weights of the businesses that did respond are raised to cover them. | Small-business cells | Partly, through the weights. Not any bias from who doesn't respond. |
| Expansion (§5.3) | Short-form businesses only give totals. Components are estimated from long-form businesses in the same four-digit SIC and size band, as ratios to totals or per worker. | Components, and so aGVA, which needs some of them (see section 6) | No |
| Weighting (§5.4) | Design weight: population ÷ sample, adjusted for business births and deaths. Calibration ("g-weight"): rescales so the sample reproduces register totals. Nationally that's register turnover (register employment for employment costs). **The regional system calibrates to site employment** (§8.2). Big businesses get a calibration factor of 1. | All variables | Yes. The variance formula is for ratio estimators in stratified sampling (§5.7). |
| Outliers (§5.5) | Flags returns with very large influence: automatically if returned turnover is over 50 × register turnover, or manually by staff. An outlier's weight is cut to 1, so it represents only itself, and the rest of its stratum is re-weighted. | Any cell with an atypical return | Not the judgement calls. It trades a small bias for lower variance. |
| Regional apportionment (§5.8) | Splits each reporting unit's return across its sites with the regression model. **See section 4.** | All regional figures | No. SEs are computed on the apportioned values as if they were data. |
| Scaling to the national total (§5.8) | For each variable, one factor applied to every site, so all regions × all industries equals the national total. | All regional figures, uniformly | No |
| Synthetic estimation (§5.8) | Internal to the ABS regional system, for estimates below ITL1, which aren't published. Below the "minimum domain" (generally two-digit SIC × NUTS3, now ITL3), values are pooled to that level and re-split per head of site employment. | Unpublished sub-ITL1 estimates (ad hoc requests, inputs to the regional accounts). Not our ITL1 × two-digit data, unless an industry's minimum domain is coarser (section 4). | No |
| Disclosure control (§5.9) | Cells failing a minimum-count rule or a dominance ("p%") rule are suppressed, plus further cells so the hidden ones can't be worked out by subtraction. Values are rounded to £m. The rule parameters are secret. | Which cells are published | No |
| Quality assurance (§5.6, §5.10) | Results are compared with the last three years and big movements are chased with respondents. Regional results are checked against national, and "any further issues ... are fed back to the national results". | Anything | No |
| Revisions (§6) | Year *t* is revised once, in the next release, for late returns and respondents' corrections. Other revisions are "unplanned", such as the 2023 processing error, corrected in September 2025. | The latest two years | No |

### How these steps show up in what the first pass found

- **Sectors are independent (first pass, section 4).** This is by design. Strata are four-digit SIC in England and Wales, so each division is sampled separately. The published ratio sits just above 1 (1.003). That's consistent with a few multi-activity businesses whose sites fall in different divisions, so one return feeds several divisions.
- **The regions sum to the UK.** This comes from apportionment, which keeps each business's own total, and the scaling factor.
  - The gap we found between the regional file's UK row and the national release (−0.4% to +0.6%) is still unexplained.
  - One possibility is the quality-assurance step in §5.10: national results can be adjusted after the regional check. But that's a guess.
- **2023 revisions move regional cells around within a division.** The UK division revision explains only 6% of the regional revision variance.
  - This fits how imputation and apportionment interact. Imputation is mostly for big businesses. When a big business's imputed figure is replaced by its real return, the revision is spread across every region it has sites in.
  - The apportionment model may also be re-fitted. ONS doesn't say.
- **Negative two-digit aGVA cells (127 of them).** Some will be real losses, or purchases above turnover. But §5.8 says "each variable is apportioned independently with its own set of weights".
  - If aGVA is built from separately apportioned turnover and purchases, a site can end up with negative aGVA while its business is positive overall.
  - ONS doesn't say whether aGVA is apportioned directly or built from apportioned parts.
- **Purchases (and so aGVA) changed apportionment method.** It was introduced in 2015 "to preserve the additivity of purchases components ... from the 2013 regional publication onwards" (§1.4).
  - The planner's line about a 2011 to 2012 discontinuity came from me and I can't trace a source for those years. This is the documented change.
  - Separately, about 92,000 PAYE-only businesses were added to the survey population in 2015 (§1.4). Whether that leaves a break in our series isn't clear.

## 4. How regional figures are built: multi-site businesses

### What happens, step by step (§5.8)

1. **The return.** A business sends one return for the whole reporting unit: total turnover, purchases, employment costs and so on. It gives no site breakdown.
2. **The register.** When the sample is drawn, ONS saves the register's list of that business's sites, with each site's region, SIC and employment.
3. **The model.** It's fitted each year on reporting units with fewer than three sites and fewer than 100 employees, because "these are believed to behave most like local units".
   - The covariates are industry (mainly three-digit SIC), geography (English regions and UK countries) and eight size bands (1 to 2, 3 to 4, 5 to 9, 10 to 19, 20 to 49, 50 to 99, 100 to 249, 250 or more).
   - Zeros distort the fit, so there are two parts: a GLM for the values and a logit model (CATMOD) for the chance of a zero. The two sets of weights are combined.
4. **The split.** For each site, the model gives an expected amount for each variable. The business's actual total is split across its sites in proportion to those expected amounts, so the sites add back to exactly what the business reported.
   - Each variable (turnover, purchases, employment costs and so on) has its own model and weights.
   - The report doesn't give the model's equation. My reading is that it predicts a per-worker amount for each type of site and scales it by the site's employment. ONS says "the regional ABS methodology uses information held on the IDBR for local unit employment", but not exactly how.
5. **Weighting up.** The sites of sampled businesses are weighted up to regional totals. The regional system calibrates to site employment on the register (§8.2).
6. **Scaling.** One factor per variable makes all regions add to the national all-industry total.
7. **Industry.** Regional tables classify each site by **its own SIC**, not the business's.
   - So national and regional totals for the same industry differ by design. ONS's example is retail (47) (§5.8).
   - It also makes regional SEs for industry totals "generally" larger than the national ones (quality file note 3).

**A worked example.** Take a supermarket chain with stores in every region and a head office in London.

- The chain returns one set of totals. Each store gets a share based on its employment, adjusted by what small food retailers of that size in that region typically report.
- So a London store gets more per worker than a same-sized Hull store only if small London retailers report more per worker than small Yorkshire ones.
- If the register classifies the head office as head-office activity (SIC 70.10), its share appears in division 70 in the regional tables, not in retail.

### Is it a job-count proxy?

Employment does most of the work, in three places:

| Where | How employment is used | Pure split by jobs? |
|---|---|---|
| Apportionment (§5.8) | Site employment and size band, modulated by industry and region effects estimated from small businesses | No |
| Regional calibration (§8.2) | The weights are calibrated to site employment on the register | No, but it pulls regional totals towards the register's employment pattern |
| Below two-digit × ITL3 (§5.8), in the unpublished sub-ITL1 estimates only | Pooled, then re-split "per head of local unit employment" | **Yes**, but it doesn't reach the published ITL1 tables |

This employment is **register** employment, largely updated from BRES. It isn't anything reported on the ABS form.

### How much of the economy is multi-region?

The technical report doesn't say. The closest published figure is in an ONS article that uses ABS microdata: [Firm-level labour productivity measures from the Annual Business Survey, Great Britain: 1998 to 2019](https://www.ons.gov.uk/economy/economicoutputandproductivity/productivitymeasures/articles/firmlevellabourproductivitymeasuresfromtheannualbusinesssurveygreatbritain/1998to2019) (7 March 2022, table 4).

- **28% of the workforce in 2019 was in "inter-regional" businesses.** The article defines these as businesses with more than 40% of their workforce outside their largest region or nation. Figures are weighted to represent workers in the non-financial business economy, using register (BRES) site employment.
- **That's about a quarter of aGVA.** Those businesses' mean aGVA per worker was £46.5k (2019 prices), against £38.5k to £80k for businesses based mainly in one region. Combining the table's worker shares and means gives inter-regional businesses about 26% of aGVA. That's my calculation from rounded figures, not ONS's.
- **By count they're very few.** The same article says about half of workers were in businesses with 250 or more employees, but there were only about 9,200 such businesses out of roughly 2.5 million. Inter-regional businesses will mostly be among them. I haven't found a published count of multi-region businesses.

Both figures understate how much apportionment touches:

- A business with 80% of its staff in one region and 20% elsewhere counts as "predominantly" one region in that table, but its return is still split across regions.
- Businesses with several sites inside one region are apportioned too. That doesn't move value between ITL1 regions, but it decides their industry (each site's own SIC), and it would matter at ITL2 and ITL3.

So about a quarter of aGVA comes from businesses substantially spread across regions, and more is apportioned across regions to some degree. The same article notes that apportioning to sites "adds an extra layer of statistical error". A proper count would need the business register's site data, for example through the Secure Research Service (access routes are in `~/Code/companieshouseopen/claude/uk_firm_data_sources.md`).

### Site SIC vs business SIC

Every site on the register has its own five-digit SIC, and the regional tables use it (§3.1, §5.8). The national ABS uses the business's SIC.

**What's published on how often they differ.** I found no open figure for the share of sites whose SIC differs from their business's; that needs the register's site files, such as the Business Structure Database in the Secure Research Service. The nearest open numbers are in ONS's [The impact of BRES on the IDBR](https://www.ons.gov.uk/businessindustryandtrade/business/activitysizeandlocation/articles/theimpactofthebusinessregisterandemploymentsurveyontheinterdepartmentalbusinessregister/2022) (2 August 2022):

- **Few businesses have site records at all.** Of 2.78 million businesses on the register in 2020, 76.8% had no site records, 21.0% had one and 2.2% (59,876) had two or more.
  - Site records are only created when a business is picked for BRES or an ONS short-term employer survey.
  - So a multi-site business that has never been picked has no recorded sites. The ABS then treats its reporting unit as its only site (§5.8). All of its value goes to the reporting unit's address, under the business's SIC.
  - That mostly affects small businesses, since BRES surveys every business with over 100 employees and every "complex" one.
- **"Complex" businesses** are those with two or more sites spanning different SICs and/or regions. BRES surveys them every year: 21,842 in 2019, all with 10 or more employees. ONS doesn't split them into different-industry and different-region cases.

**What it does to the numbers: an open-data proxy.** Both systems use the same returns. So the regional file's UK row (site SIC) minus the national figure (business SIC), division by division, shows how much aGVA changes industry. This is in [code/ABS_direct_sic_reclassification_test.R](../../../code/ABS_direct_sic_reclassification_test.R).

- **4.0% to 6.2% of aGVA moves two-digit division, net, every year from 2012 to 2024.** It drifts upwards over time and was 6.2% in 2023.
  - It's a lower bound, because value moving into and out of the same division cancels.
  - It only covers divisions published in both files (62 to 77 of 81).
- **The median division differs by 5% to 8%.** About half differ by more than two regional SEs, so this isn't sampling noise.

Largest gaps in 2023, the latest revised year:

| Division | National (business SIC) | Regional UK row (site SIC) | Gap |
|---|---|---|---|
| 70 Head offices, management consultancy | £76.3bn | £107.3bn | +41% |
| 52 Warehousing and transport support | £47.1bn | £70.2bn | +49% |
| 46 Wholesale | £107.1bn | £126.5bn | +18% |
| 71 Architecture and engineering | £48.5bn | £55.3bn | +14% |
| 47 Retail | £105.0bn | £79.7bn | −24% |
| 68 Real estate | £52.3bn | £42.7bn | −18% |
| 29 Motor vehicles | £13.9bn | £7.1bn | −49% |

The pattern fits what you'd expect. Head offices, distribution centres and engineering sites get their own activity's SIC, so retailers and manufacturers lose value to divisions 70, 52, 46 and 71. The data only show each division's net gain or loss, though; which divisions feed which is my reading.

**What it means for our work**

- **Regional two-digit figures describe what sites do, not what businesses do.**
- **LQs can mislead.** A region's apparent specialism in head offices or warehousing may really be part of a retail or manufacturing business.
- **Comparisons with business-level data need care.** Expect gaps of this size against the national ABS, or anything classified by business (such as Companies House first SIC). The Companies House GVA comparison already lists "local units' SICs against each company's first SIC" as a limit (`~/Code/companieshouseopen/claude/gva_abs_comparison_plan.md`, section 7). These figures put a rough size on it.

### The scaling factor and the SEs

What ONS says amounts to one sentence (§5.8). Once returns are apportioned and weighted up, "at the 'all industry, all region' level, the regional data are constrained to equal the national total for each variable using a scaling factor, which is then applied to every local unit". ONS doesn't publish the factor or say how big it usually is.

**Why it's needed.** The regional and national systems weight the same returns differently. The national system calibrates to register turnover (register employment for employment costs). The regional system calibrates to site employment (§8.2) and works from apportioned site values. So their raw totals differ slightly, and the factor closes the gap.

**What it does to ITL1 values**

- **Every cell for that variable and year is multiplied by the same number.** Shares, LQs and comparisons between regions or industries are unchanged, because the factor cancels.
- **Levels move by the factor.** Growth rates move by the change in the factor from one year to the next, equally for every region.
- **Each variable has its own factor.** So ratios between variables (such as employment costs ÷ aGVA) shift by the ratio of the two factors, again equally everywhere.
- **It doesn't explain the gap between the regional file's UK row and the national release** (−0.4% to +0.6%). If the scaling worked as described, that gap would be zero. My guess is that national figures are adjusted after the regional check (§5.10).

**How the values can add up when both have SEs.** The national total and the regional figures aren't separate measurements forced to agree. They're the same returns from the same sample, weighted up two ways.

An SE says how much an estimate would change if a different sample had been drawn. With a different sample, the national total would come out different, and the regional figures would all move with it and still add up to it. So the regional errors aren't independent of each other: together they make up the national error. That's why the regional SEs don't simply combine in quadrature to the UK SE (section 5).

**Are the SEs modelled?** No. They're estimated from the sample itself. The spread of returns within each stratum is put through the standard variance formula for stratified ratio estimators, adapted to each region × industry domain (§5.7).

That's unlike the regional accounts, which have no SEs at all: the regional GVA(P) QMI says it's "not currently possible" to give them. But the ABS SEs take some things as given:

- the apportionment (each site's value is treated as data);
- imputation and outlier decisions;
- and, it seems, the scaling.

**Evidence that the scaling isn't in the SEs.** If the regional UK total is scaled to equal the national estimate, it has the national estimate's sampling error. So the regional file's UK SE should match the national file's. I checked with section 3 of [code/ABS_direct_correlation_test.R](../../../code/ABS_direct_correlation_test.R).

The national file has no whole-economy row, so I combined its section SEs as if independent. That's exact by design, since each business sits in one national industry stratum.

| UK whole-economy SE, regional file ÷ national file | Median, 2012 to 2024 | Largest gaps |
|---|---|---|
| aGVA | 1.01 | 2021: 1.52; 2024: 1.38 (£12.1bn vs £8.8bn) |
| Turnover | 1.04 | 2021: 0.29; 2024: 2.41 (£46.7bn vs £19.4bn) |

- **In most years the two are within about 10% of each other.** The exceptions are 2021 and 2024, plus turnover in 2023 (1.27). That fits a factor close to 1, and two systems describing the same sample.
- **In 2021 and 2024 they're far apart.** That couldn't happen if the regional SEs reflected the constraint. So the regional SEs look like the regional system's own estimates, with the scaling treated as a fixed number. That's an inference; ONS doesn't say.

**What that means for us**

- **Shares and LQs:** no problem. The factor cancels from the values.
- **The UK total:** use the national file's SE, not the regional file's UK row.
- **Regional levels:** the regional SEs are all we have. In years where the two systems disagree a lot (2021 and 2024 so far), treat them with more caution.

### What this means for using the regional figures

- **Within a multi-region business, regional differences in aGVA per worker come from the model, not from the business.** They reflect how small single-site businesses differ by region and industry. The business's own sites might differ quite differently, for example a capital-intensive plant in one region and back-office staff in another. ONS's QMI says plainly that the regional results "are less accurate than if the data were collected at the sub-unit level".
- **The same goes for ratios between variables.** Each variable is apportioned with its own weights. So a big firm's regional labour share (employment costs ÷ aGVA) or value-added ratio (aGVA ÷ turnover) reflects small firms' regional patterns.
  - Regional differences in these ratios are most model-driven in sectors dominated by large multi-site businesses, such as retail, telecoms, transport, utilities and employment agencies.
  - That matters for planner step 8 (ratios).
- **The published SE is smallest where the model matters most.** Businesses with 250 or more employees are always surveyed, so they add no sampling variance. They're also the ones most likely to have sites in several regions, and they're over half of turnover. So in big-firm sectors, the regional SE can look reassuringly small while apportionment uncertainty, which isn't measured, is largest. This is the main thing the published SEs leave out.
- **Productivity is partly circular.** aGVA ÷ BRES employment for a region divides a figure that was apportioned and calibrated using register employment by register-based employment. Within multi-site businesses, some of the answer is built in. The technical report also warns about mixing ABS and BRES at detailed industry level (§7.2).
- **Site-level industry can mislead.** Head offices, warehouses and R&D sites of manufacturers may land outside manufacturing in the regional tables. At least 4% to 6% of aGVA changes two-digit division this way (see "Site SIC vs business SIC" above).
- **Lower geographies.** The ABS publishes only at ITL1 and "provides analysis at lower levels by request" (§5.8). Published ITL2 and ITL3 figures come from the regional accounts, not the ABS. But the ABS regional system does produce sub-ITL1 estimates internally:
  - apportioned survey data down to the "minimum domain", generally two-digit × NUTS3 (now ITL3);
  - below that, "synthetic estimation replaces actual data": values are pooled to the minimum domain and re-split "per head of local unit employment".

  These internal estimates are what an ad hoc request would get, and they're what the regional accounts draw on. The regional GVA(P) QMI lists the ABS as the indicator that "allocates output and intermediate consumption for bulk of the UK economy" at NUTS1 and NUTS2.
- **Does it touch our ITL1 data?** Mostly not. The re-split happens inside each minimum domain, so it keeps that domain's total, and ITL1 × two-digit cells are sums of whole domains. The caveat is that "other levels exist for certain industries". If any industry's minimum domain is coarser than ITL1 × two-digit (say, section × ITL1), its published two-digit cells would be per-head splits rather than survey estimates. ONS doesn't list which industries, so that's a question for ABAPS.
- **For our ITL2 and ITL3 plans:** apportionment error grows as areas get smaller, and below two-digit × ITL3 the ABS stops being survey data at all. Our SE extrapolation would only cover the sampling part.
- **Northern Ireland is handled differently** (§8.2).
  - NISRA runs the survey. ONS uses NISRA's design weights (since 2015) but re-apportions with its own model.
  - NISRA doesn't collect every variable on the GB form, so ONS models the missing ones.
  - So the NI figures in our file aren't NISRA's own NI estimates, and NI aGVA leans on modelled components more than other regions.

## 5. Are regional errors correlated? The test

I reran the first pass's comparison by country grouping, with [code/ABS_direct_correlation_test.R](../../../code/ABS_direct_correlation_test.R), which prints results only. Each ratio is a published aggregate SE divided by the SEs of its parts combined as if independent. Below 1 means negative correlation between the parts; 1 means independence. Medians are over two-digit division × year cells from 2012 to 2024, where every part has an SE.

| Comparison | aGVA | Turnover | Employment costs |
|---|---|---|---|
| England vs its nine regions | **0.93** | 0.91 | 0.84 |
| UK vs the four countries | **1.00** | 1.00 | 1.00 |
| UK vs all 12 regions (what the first pass reported) | 0.93 | 0.91 | 0.85 |

Section-level results are the same (England 0.93, countries 1.00 for aGVA).

**Reading it**

- **The countries behave as if estimated separately.** For Scotland and Northern Ireland, that's because they're sampled separately.
  - Wales shares sampling strata with England, yet the implied England-Wales correlation is about zero (median 0.04 for aGVA).
  - So the regional system probably estimates or calibrates each country on its own. The technical report doesn't say which groups the regional calibration uses, so this is an inference.
- **Within England, regions are negatively correlated, as expected for domains of one sample.**
  - Within a stratum, how many sampled businesses land in each region is down to chance.
  - Calibration then pins the stratum's total to the register, so if one region's estimate comes out high, the others tend to come out low.
  - The England total is therefore more precise than its regions' SEs suggest.
- **Sectors with big chains sit nearer 1:** retail (47) 0.98, warehousing (52) 1.02, employment agencies (78) 1.04.
  - That fits multi-region businesses adding positive correlation: one sampled return feeds several regions at once.
  - It's suggestive, not proof. The most negative is electronics (26) at 0.71.
  - 18% of division-years are above 1.
- **An oddity.** Four small divisions (01, 02, 03 and 14) have England SEs 2 to 2.6 times their regions' combined SEs. That implies near-perfect positive correlation, which might be a few multi-region businesses dominating tiny sectors. I haven't checked.

**What it means for our methods**

- **Sums across countries:** treat them as independent.
- **Sums across English regions:** independence slightly overstates the uncertainty.
- **Comparisons between English regions** (differences, shares of England, LQs): independence slightly *understates* the uncertainty. With negative covariance, Var(A − B) is more than Var(A) + Var(B). So the Monte Carlo LQ intervals for English regions are a little too narrow. Probably only modestly, given ratios around 0.93, but I haven't measured it.

I've corrected the first-pass note's sentence to match (see the end of this guide).

## 6. What we can get, and how to use it

### Variables

| Variable | Definition (§2.5, §8.1) | Regional (ITL1 × two-digit) | SEs |
|---|---|---|---|
| Total turnover | Sales of own goods, goods bought for resale, work done and services rendered | Yes, 2008 to 2024 | 2012 on |
| Total purchases | All goods and services bought in the year | Yes | 2012 on |
| Total employment costs | Gross wages, bonuses, benefits in kind, employer NI and pension contributions, and redundancy pay. **Excludes payments to working proprietors.** | Yes | 2012 on |
| Approximate GVA (aGVA), basic prices | Turnover + change in stocks + own-staff capital work + insurance claims + other subsidies + business rates + VED − purchases − Work Programme receipts − net taxes | Yes | 2012 on |
| Enterprise counts (actually reporting units), net capital expenditure (acquisitions and disposals), stocks and work in progress, retail turnover by commodity (47), services trade (GB only) | Various | **UK only.** By SIC (down to four- or five-digit) and size band | National quality file: turnover, aGVA and purchases to four-digit |
| Employment | Dropped from ABS releases from the 2020 reference year (§7.1). Use BRES. | No | n/a |

Other variables, including aGVA's components, are "available on request" from ABAPS@ons.gov.uk (§8.1), as is analysis below ITL1 (§5.8).

### Uses, and what to watch for

- **aGVA levels, shares and LQs.** These are the main use, and they're what the first pass does.
  - Watch for site-level industry classification.
  - Watch for apportionment in big-firm sectors.
  - For comparisons between English regions, note the correlation point in section 5.
- **Growth.** Nominal only, since nothing in the ABS is deflated (§8.1).
  - ONS's own [subnational user guide](https://www.ons.gov.uk/economy/grossdomesticproductgdp/methodologies/subnationaleconomicactivitystatisticsuserguide) says regional ABS aGVA estimates "can be volatile in terms of annual movements and are not designed to be used as a time series".
  - The first pass found most year-on-year changes can't be told apart from sampling noise. Slopes need that caveat.
- **Turnover.** It's not a good size measure across sectors, because it includes goods bought for resale. Wholesale and retail turnover dwarfs their value added. Use aGVA for size, and turnover for denominators within a sector.
- **Value-added ratio (aGVA ÷ turnover) and purchases ratio (purchases ÷ turnover).** These show how much of a sector's sales stays as value added. SEs can be approximated from the turnover − purchases identity (planner step 8). Leave out duty-heavy divisions (11, 12, 19 and 92).
- **Labour share (employment costs ÷ aGVA) and surplus (aGVA − employment costs).**
  - The surplus includes working proprietors' earnings, business rates, VED and subsidies. So self-employment-heavy sectors look less labour-intensive than they are.
  - In big-firm sectors, regional differences are partly model-imposed (section 4).
- **Per-worker measures with BRES.** These are possible, but partly circular for multi-site businesses (section 4), and ABS and BRES differ in timing and design (§7.2).
- **Custom sector groups.** Build SEs by adding variances across divisions; sectors are independent by design. Add up variances across countries freely. Across English regions, remember the negative correlation.

## 7. What this changes in our work

- **Corrected in this pass:**
  - The first-pass note's section 4 text now says the correlation is within England and that the countries are independent, with both ratios computed in the note.
  - The planner's checks 1 and 3 and its step 4 line on the purchases method change now match the technical report.
- **Worth correcting elsewhere:** [abs_v_regbyindustry.md](../../../llm_output/abs_v_regbyindustry.md), section 5, says apportionment assumes "workers across all sites contribute equally to the company's GVA". That's not what §5.8 describes. The model lets per-site amounts vary by industry, region and size band. I haven't edited that file.
- **For the analysis:**
  - Flag big-firm-dominated sectors, where the SE most understates the uncertainty. National ABS data by size band, or UK Business Counts, could rank sectors by their share of businesses with 250 or more employees.
  - Consider whether the LQ simulation should allow for the within-England negative correlation.
  - Caveat ratios by sector type.
- **Questions for ABAPS@ons.gov.uk:**
  1. Why does the regional file's UK row differ from the national release by up to 0.6%, when §5.8 says they're constrained to match?
  2. What groups does the regional calibration use (country? region?), and does that explain why England and Wales behave independently?
  3. Do the SEs include anything for imputation or apportionment?
  4. Is the apportionment model re-fitted when year *t* is revised?
  5. Is aGVA apportioned directly or built from apportioned components?
  6. What can be supplied at ITL2 and ITL3 × two-digit, and does it come with SEs?
  7. Which industries have a minimum domain other than two-digit × NUTS3, and is any coarser than ITL1 × two-digit? If so, some published ITL1 cells are per-head splits.
  8. How big is the scaling factor each year, and do the regional SEs allow for it? The regional file's UK whole-economy SE differs from the national one by up to 2.4 times (turnover, 2024).
  9. Is there a published figure for the share of businesses, employment or aGVA in businesses with sites in more than one region?
  10. How often does a site's SIC differ from its business's, by division or section?

## Sources

- ONS, [Annual Business Survey QMI](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/methodologies/annualbusinesssurveyqmi), last revised 10 April 2025.
- ONS, [Annual Business Survey technical report: January 2024](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/methodologies/annualbusinesssurveytechnicalreportjanuary2024), last revised 10 April 2025. The key sections are 3.2 (sample design), 5.2 to 5.5 (imputation, expansion, weighting, outliers), 5.7 (standard errors), 5.8 (regional apportionment), 5.9 (disclosure), 8.1 (aGVA) and 8.2 (Northern Ireland).
- ONS, [Non-financial business economy, UK and regional (ABS): 2024 results](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/bulletins/nonfinancialbusinesseconomyukandregionalannualbusinesssurvey/2024results), 4 June 2026.
- Notes sheets in `absregionalsectionas2024.xlsx` and `absregionalqualitymeasures2024.xlsx`, both 4 June 2026, cached in `local/abs_raw/`.
- ONS, [Subnational economic activity statistics: user guide](https://www.ons.gov.uk/economy/grossdomesticproductgdp/methodologies/subnationaleconomicactivitystatisticsuserguide), 18 August 2022.
- ONS, [Firm-level labour productivity measures from the Annual Business Survey, Great Britain: 1998 to 2019](https://www.ons.gov.uk/economy/economicoutputandproductivity/productivitymeasures/articles/firmlevellabourproductivitymeasuresfromtheannualbusinesssurveygreatbritain/1998to2019), 7 March 2022. Table 4 has the inter-regional business shares.
- ONS, [The impact of the Business Register and Employment Survey on the Inter-Departmental Business Register](https://www.ons.gov.uk/businessindustryandtrade/business/activitysizeandlocation/articles/theimpactofthebusinessregisterandemploymentsurveyontheinterdepartmentalbusinessregister/2022), 2 August 2022. Tables 1 and 3 have the site-record and complex-business counts.
- ONS, [Non-financial business economy, UK: Sections A to S](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/datasets/uknonfinancialbusinesseconomyannualbusinesssurveysectionsas) (`abssectionsas.xlsx`, 2024 edition), cached in `local/abs_raw/`. These are the national values, by business SIC.
- ONS, [Non-financial business economy, UK: quality measures](https://www.ons.gov.uk/businessindustryandtrade/business/businessservices/datasets/uknonfinancialbusinesseconomyannualbusinesssurveyqualitymeasures) (`absnationalqualitymeasures.xlsx`, 2024 edition), cached in `local/abs_raw/`.
- ONS, [Regional GVA (production approach) QMI](https://www.ons.gov.uk/economy/grossvalueaddedgva/methodologies/regionalgrossvalueaddedproductionapproachqmi), last revised 31 March 2017. It lists the ABS as the main regional indicator, at NUTS1 and NUTS2.
- ONS, [Analysis of the extent of modelling and estimation in regional gross value added](https://www.ons.gov.uk/economy/grossvalueaddedgva/articles/analysisoftheextentofmodellingandestimationinregionalgrossvalueadded/2018-03-28), 28 March 2018, for 2014 data. Tables 1 and 2 give the observed, estimated and modelled shares used in the summary, by region and by industry. Annex A splits each region by industry.
- ONS, [Regional firm-level productivity analysis for the non-financial business economy, Great Britain: April 2018](https://www.ons.gov.uk/economy/nationalaccounts/uksectoraccounts/compendium/economicreview/april2018/regionalfirmlevelproductivityanalysisforthenonfinancialbusinesseconomygreatbritainapril2018). It says the site-level ABS "is the dataset used for compiling regional accounts data by ONS".
- Own checks: the section 5 ratios and the national-vs-regional SE comparison in section 4 come from [code/ABS_direct_correlation_test.R](../../../code/ABS_direct_correlation_test.R), run on `data/abs_itl1_long.csv` and the national quality file. The other numbers come from [abs_direct_uncertainty_planner.md](../../../llm_output/abs_direct_uncertainty_planner.md) and [abs_firstpass.qmd](abs_firstpass.qmd).
