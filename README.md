# What carbon credits actually buy

A Power BI analysis of the Gold Standard voluntary carbon registry: 3,772 projects, 115 countries, 494 million credits issued.

Carbon projects market themselves as sustainable development, not just carbon. The average project claims 4.36 Sustainable Development Goals. This dashboard asks which goals, and finds that the answer is decided almost entirely by the technology rather than by intent.

**Four findings**

- **3,769 of 3,772 projects claim Climate Action. 23 claim Life Below Water.** The goals about nature sit at the bottom of the registry.
- **The goal profile follows the equipment.** Forestry projects claim Life on Land 92.8% of the time; wind projects claim it 1.1% of the time. Household energy efficiency claims Gender Equality 57.8% of the time; wind claims it 0% of the time.
- **Counting projects is a poor guide to scale.** Credits issued per project run from 36,005 (Rwanda) to 868,655 (Panama) among the same twenty countries. Ghana has a fifth of Rwanda's projects and twice its credits.
- **One market, two business models.** Household technologies register in bulk and deliver little each; industrial technologies do the reverse. Wind has 19% of the project count of domestic energy efficiency and 71% of its credits.

---

## The pages

### 1. Overview

![Four summary cards reading 115 countries, 3,772 projects, 494 million credits issued and 4.36 Sustainable Development Goals claimed per project, above a horizontal bar chart of the share of projects claiming each goal. Climate Action leads at 99.9 percent, followed by Affordable and Clean Energy 67.2 percent, Decent Work 59.2 percent and Good Health 54.1 percent. The three nature goals are highlighted and sit near the bottom: Life on Land 28.0 percent, Clean Water 24.5 percent and Life Below Water 0.6 percent.](exports/01-overview.png)

Every goal, ranked by how often projects claim it. The three nature goals are highlighted.

### 2. Goals by technology

![Heat map of the share of projects claiming each goal, broken down by technology. Forestry claims Life on Land in 92.8 percent of projects against 1.1 percent for wind. Household energy efficiency claims Gender Equality in 57.8 percent of projects against 0 percent for wind. Each technology has a near fixed goal profile.](exports/02-goals-by-technology.png)

The same claims split by project type. Tell me the technology and I can predict the goals.

Row labels abbreviate the registry's own type names for width: `EE` is Energy Efficiency, `Biofuel` is Biomass or Liquid Biofuel. Each row carries its project count, so a six-project rate can be weighted against a two-thousand-project one on sight.

### 3. Project economics

![Scatter plot of credits issued against project count by technology, both axes logarithmic, above a bar chart of credits issued per project. Energy Efficiency Domestic is highlighted as an outlier at 2,018 projects and 177 million credits. Wind reaches 125 million credits from 380 projects. On credits per project Energy Efficiency Domestic falls to 87,867, sixth from last of the nineteen technologies that have issued anything.](exports/03-project-economics.png)

Why the goal profile looks the way it does: the most numerous technology is close to the least productive per project.

### 4. Geography

![Three charts covering the top twenty countries by credits issued. Project counts split by status, credits issued by country, and credits issued per project. India leads with 648 projects of which 392 are certified. Panama produces 868,655 credits per project from five projects; Rwanda produces 36,005 from 193.](exports/04-geography.png)

Where the credits are made, and how little the project count tells you about it.

### 5. Ex-ante crediting

![Table of the fourteen projects that have issued credits while still awaiting certification, sorted by credits issued. Ten are afforestation or reforestation, concentrated in Colombia and Costa Rica. The largest issued 228,817 credits against vintages 2025 to 2029. An urban afforestation project in Canada, highlighted, issued 68,429 credits across 182 separate batches covering vintages 2012 to 2060.](exports/05-ex-ante.png)

The sharpest case of a claim running ahead of its evidence: credits sold against carbon that has not been sequestered yet.

---

## The data

**Source:** Voluntary Registry Offsets Database v2026-06, registry files, Berkeley Carbon Trading Project, UC Berkeley.

29 sheets covering six registries. This analysis uses Gold Standard only: `Gold Projects` (4,115 rows) and `Gold Issuances` (16,444 rows).

**Why one registry.** SDG co-benefits are stored four different ways across the six. Gold Standard uses a comma separated string; ACR and ART use seventeen yes/no columns; CAR uses free text; Verra uses a comma separated string but records it against credit batches rather than projects; Isometric has no SDG field at all. The Verra difference is the important one: a different grain, not a different format, so the same percentage cannot be computed across registries even after the formats are reconciled. Gold Standard was chosen for the largest project base, the only project level SDG field, and the heaviest African footprint.

## Method

All cleaning is done in Power Query and visible in the query steps. Nothing was edited in the source workbook.

**Encoding repair.** The export decoded UTF-8 text as Mac Roman, affecting 552 project names, 116 developer names, 71 methodologies and one country. 1,142 occurrences across 54 distinct byte sequences. Because the damage is a reversible mis-decoding rather than data loss, every occurrence was repaired exactly by a custom M function ([`docs/FixText.m`](docs/FixText.m)). Nothing was inferred and nothing was dropped.

**Mixed types.** The SDG field stores 74 single goal projects as numbers and 4,041 multi goal projects as text. Left unresolved, splitting the column reads `13,15,12,14,8` as the number 131512148. The column is forced to text before the split.

**Normalisation.** `Size` held six spellings of three values (`Micro Scale`, `Micro scale`, `Microscale`). A second M function ([`docs/TidyText.m`](docs/TidyText.m)) handles trimming, control characters, non breaking spaces and repeated internal spaces in one pass.

**Model.** Star schema. `Projects` is the dimension and holds every descriptive attribute. `Issuances` is the fact table, reduced from eighteen columns to the key, the measure and the dates; seven of the columns removed were exact duplicates of columns in `Projects`, verified as identical on all 16,443 matched rows. `ProjectSDG` is derived by splitting and unpivoting the comma separated SDG field into 16,459 project to goal rows, joined to a hand built goal lookup.

## Counting decisions

**Projects means 3,772, not 4,115.** Gold Standard registers two things in one table. A Programme of Activities is an umbrella registration; a Voluntary Project Activity is one deployment under it. Both receive an ID and both appear as rows, so one programme in this file occupies 320 rows. The 343 umbrella records are excluded: they are registration wrappers, they have issued zero credits between them, and including them double counts 50,094,360 of estimated annual credits. Individual deployments are retained, because a deployment is a real installation in a real place.

This matters to the headline figures and the sensitivity is worth stating. Excluding the deployments as well, not just the umbrellas, would move Good Health from 54.1% to 31.6% and Gender Equality from 37.8% to 18.5%. The shape of the finding survives either choice; the specific percentages do not.

**Estimated Annual Credits is never used as a headline**, because umbrella records carry a programme level forecast while their children carry their own, so the column double counts across the hierarchy. Credits issued is clean: only one of the 2,155 project IDs that has ever issued is referenced as a parent.

**No minimum project count is applied.** This is a census of a registry, not a sample of a population, so a six project category is an exact fact rather than an unreliable estimate. Project counts are shown on the labels of every ratio chart so each figure can be weighted on sight.

## Limitations

- **These are claims, not outcomes.** SDG figures are self reported by project developers at listing. They are not verified impact. The dashboard shows what projects say they will deliver.
- **Status explains most of the delivery gap.** 2,155 of 3,772 projects have ever issued a credit, but 95.2% of *certified* projects have. Listed and Certified Design projects are not yet entitled to issue. Any claim about non delivery has to control for status.
- **Project count does predict credits.** Spearman rank correlation is 0.73 across all 84 issuing countries and 0.81 within the top twenty. The claim in this analysis is about scale, not about rank.
- **Fourteen projects have issued credits while not certified**, 1,050,897 between them. Ten are afforestation or reforestation and an eleventh is urban afforestation filed under Other, minting against sequestration that has not happened yet: six carry vintages past 2035, and one has 182 separate batches covering 2012 to 2060. Thirteen hold Certified Design status, which does not entitle issuance. The fourteenth is Listed and issued on the final day of the extract, a reporting lag rather than ex ante crediting.
- **Known source defects, retained and disclosed.** One record is its own parent. Two parent references point to IDs absent from the sheet. One issuance has no matching project and appears against a blank. One serial number repeats. Six records have no SDG tagging completed, which is why Climate Action reads 99.9% rather than 100%. None of these were deleted.
- **Country names** are the registry's ISO long forms with commas removed, for example `Tanzania United Republic of`. Six of the 115 are territories or disputed entities rather than UN member states. `Congo` and `Congo the Democratic Republic of the` are different countries.
- **Extract date.** Data runs to 2026-06-30.

## Contents

| Path | What it is |
|---|---|
| `carbon-offsets.pbix` | The report |
| `exports/` | PDF and page images |
| `theme/carbon-offsets-theme.json` | Custom theme. Palette validated for colour vision deficiency separation and contrast against the page surface |
| `docs/FixText.m` | Power Query function, encoding repair |
| `docs/TidyText.m` | Power Query function, text normalisation |
| `docs/methodology.md` | Full data profile with measured defect counts |

The `.pbix` contains two custom Power Query M functions, sort by column ordering on status and goal, a calculated colour measure driving the highlight rule, conditional formatting on the technology matrix, and the custom theme.

## Citation and licence

Quartson, Haya, Bernard, Abayo, Rong, So, Elias (2026). *Voluntary Registry Offsets Database v2026-06, registry files*. Berkeley Carbon Trading Project, University of California, Berkeley. Licensed CC BY 4.0.

Analysis and visualisation by Brian Kisala.
