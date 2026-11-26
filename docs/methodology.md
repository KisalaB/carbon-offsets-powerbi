# Methodology and data profile

Companion to the [README](../README.md). Every figure below was measured directly against the source workbook rather than estimated, so any of it can be checked.

Source: `VROD-registry-files--2026-06.xlsx`, Voluntary Registry Offsets Database v2026-06, registry files, Berkeley Carbon Trading Project, UC Berkeley. 56 MB, 29 sheets, CC BY 4.0. Profiled with `openpyxl` over the full table, not a sample.

---

## 1. Scope

The workbook holds six registries (Gold Standard, Verra, CAR, ACR, ART, Isometric) plus three compliance programme tables (California ARB, Washington State, and a VCS to ARB crosswalk). Each registry follows the same five part pattern: Projects, Issuances, Retirements, Cancellations, Buffer.

This analysis uses two sheets:

| Sheet | Rows | Columns | Grain |
|---|---|---|---|
| `Gold Projects` | 4,115 | 13 | one registry record |
| `Gold Issuances` | 16,444 | 18 | one minting event |

`Gold Retirements` (163,382 rows) is out of scope. Retirement is the consumption of a credit by a buyer and answers a different question from the one asked here.

### Why a single registry

SDG co-benefits are recorded four different ways across the six registries:

| Registry | Storage |
|---|---|
| Gold Standard | one comma separated string per project, for example `13,15,12,14,8` |
| ACR and ART | seventeen separate yes/no columns, `SDG-1` through `SDG-17` |
| CAR | a single free text field, `SDG Impact` |
| Verra | comma separated, but on the credit issuance table rather than the project table |
| Isometric | no SDG field |

The first three differences are formatting. The Verra difference is grain: its SDG data describes credit batches, not projects, so "percentage of projects claiming goal X" is not computable the same way even after formats are reconciled. Isometric's absence is a third category again, since durable removal projects do not market co-benefits at all.

Gold Standard was selected for the largest project base with a project level SDG field, and the heaviest African footprint of any registry.

---

## 2. Gold Projects: column profile

4,115 rows, header on row 1, zero fully blank rows.

| Column | Nulls | Distinct | Notes |
|---|---|---|---|
| GSID | 0 | 4,115 | Integer primary key, no duplicates |
| Project Name | 0 | 4,097 | 14 names reused across 32 rows |
| Project Developer Name | 0 | 749 | |
| Status | 0 | 3 | Certified Project 2,248, Listed 1,010, Certified Design 857 |
| Sustainable Development Goals | 0 | 376 | Mixed type: 4,041 text, 74 numeric |
| Project Type | 0 | 20 | |
| Country | 0 | 116 | |
| Description | 0 | 3,106 | 76% of the sheet's character volume; dropped from the model |
| Estimated Annual Credits | 0 | 2,200 | |
| Methodology | 1,607 | 82 | Nulls concentrate in Listed projects |
| Size | 0 | 6 | Three real values, six spellings |
| Programme of Activities | 22 | 5 | VPA 2,158, Standalone 1,587, PoA 343, No PoA 5 |
| POA GSID | 1,941 | 347 | Parent pointer |

### Project Name is not a key

4,097 distinct names across 4,115 rows. Fourteen names repeat. The clearest case is `Deactivated Projects`, used by six different projects (GSIDs 6061, 6057, 4443, 3957, 2563, 1205). `GSID` is the only viable key, and it is an integer, which also keeps the model's dictionaries small.

---

## 3. Gold Issuances: column profile

16,444 rows. Nine columns retained, nine dropped.

- `Quantity`: no nulls, no non numeric values, total **494,128,300**
- `Credit Status`: a single value, `Issued`, on all 16,444 rows, so it cannot filter or explain anything
- `GSID`: 2,155 distinct, so 57% of projects have never issued
- `Issuance Date`: stored as text in three ISO formats, 12,754 distinct timestamps collapsing to 2,095 distinct dates once the time component is discarded
- `Vintage`: integer, range 1996 to 2061
- `Serial Number`: 16,443 distinct values across 16,444 rows, uniquely identifying almost every row and therefore dropped as pure cardinality with no analytical use

### Seven columns were exact duplicates

`Project Name`, `Project Developer`, `Country`, `Project Type`, `Methodology`, `Programme of Activities` and `POA GSID` all appear in both sheets. Compared row by row on GSID they agree on **16,443 of 16,443** matched rows, with zero disagreements. They are removed from the fact table and reached through the relationship instead.

Note also that the two sheets name the same field differently: `Project Developer Name` in Projects, `Project Developer` in Issuances.

---

## 4. Data quality findings

### 4.1 Character encoding

The export decoded UTF-8 text as Mac Roman. `Water for People – Clean Water` reads as `Water for People ‚Äì Clean Water`.

| Field | Rows affected |
|---|---|
| Project Name | 552 of 4,115 |
| Project Developer Name | 116 |
| Methodology | 71 |
| Country | 8 |

54 distinct damaged sequences, 1,142 occurrences in the retained columns. Turkish characters account for the largest share, which matters because Türkiye is second in the world by credits issued.

No characters were lost. The damage is a reversible mis-decoding, so each sequence was repaired exactly by re-encoding to Mac Roman and decoding as UTF-8. The generated mapping is applied by [`FixText.m`](FixText.m). One row retains a residual artefact from a doubly mis-encoded string.

The only country name affected is `C√¥te d'Ivoire`, which matters disproportionately because country is a visual dimension and drives geocoding.

### 4.2 Mixed data types in the SDG field

74 projects claiming a single goal are stored as numbers; the other 4,041 as text. Power BI's type detection reads `13,15,12,14,8` as a thousands separated number and returns `131512148`, silently destroying the field. The column is cast to text before the split.

### 4.3 Inconsistent categorical values

`Size` holds six spellings of three values:

| Normalised | Variants found | Total |
|---|---|---|
| Micro Scale | `Micro Scale` 709, `Micro scale` 217, `Microscale` 205 | 1,131 |
| Large Scale | `Large Scale` 1,021, `Large scale` 125 | 1,146 |
| Small Scale | `Small Scale` 1,838 | 1,838 |

### 4.4 Whitespace

359 untrimmed project names, 132 with repeated internal spaces, plus 42 non breaking spaces and 28 narrow no break spaces left behind by the encoding repair. Power Query's `Trim` handles none of the last three cases, so [`TidyText.m`](TidyText.m) normalises all of them in one pass.

### 4.5 What was not wrong

Zero fully blank rows. Zero duplicate keys. Zero nulls in eleven of thirteen columns. Perfect agreement between the two sheets on all seven shared columns.

---

## 5. Structure: programmes and activities

Gold Standard registers two kinds of thing in one table.

A **Programme of Activities (PoA)** is an umbrella registration. A **Voluntary Project Activity (VPA)** is one deployment under that umbrella. Both receive a GSID and both appear as rows. The only link is the `POA GSID` column on the child, which points upward; a parent's own `POA GSID` is blank.

2,174 of 4,115 rows carry a parent pointer, and 344 of the 346 referenced parents are themselves rows in the sheet.

### Worked example

```
GSID 1247   "GS1247 Improved Kitchen Regimes Multi-Country PoA", Zimbabwe
            Estimated Annual Credits 0, 319 children, 0 credits issued
            children include GSID 12177, 12179, 12180, 12181,
            "GS1247 VPA 316/318/319/320 Guatemala Improved Cookstoves",
            each claiming the same goals, 13,1,7,3
            children issued 8,890,687 credits between them
```

One programme occupies 320 rows, or 8% of the table.

### Structural irregularities

- 32 rows carry a `Programme of Activities` label that contradicts their parent pointer
- One row (GSID 23360) lists its own GSID as its parent
- Two parent pointers (11542, 11649) name GSIDs that are not rows in the sheet
- Two rows (2500, 23360) are both child and parent, so the hierarchy is three levels deep in places rather than the two the PoA/VPA vocabulary implies

All are retained and disclosed rather than corrected.

---

## 6. Counting decisions

### Projects

Umbrella records are excluded. `Total Projects` counts rows where `Programme of Activities` is not `POA`, giving **3,772**.

Justification: a PoA is a registration wrapper rather than an intervention; the 343 excluded rows issued **zero** credits between them; and the exclusion removes 50,094,360 of double counted Estimated Annual Credits, taking that column from 378,186,808 to 328,092,448.

One consequence: Croatia leaves the dataset. Its only row, GSID 12480 `BlackSoil`, is a programme with no activities registered under it. Country count is therefore 115.

### Why deployments are kept

A VPA is a physical installation in a specific place. 319 Guatemalan cookstove deployments are 319 interventions, not one.

The sensitivity is material and is stated rather than hidden:

| Goal | All 4,115 rows | Umbrellas excluded (3,772) | Umbrellas and deployments excluded (1,941) |
|---|---|---|---|
| Good Health | 54.5% | 54.1% | 31.6% |
| Gender Equality | 38.7% | 37.8% | 18.5% |
| Clean Water | 24.7% | 24.5% | 10.5% |
| Life on Land | 29.2% | 28.0% | 21.5% |
| Climate Action | 99.9% | 99.9% | 99.8% |
| Life Below Water | 0.7% | 0.6% | 0.6% |
| Mean goals per project | 4.42 | 4.36 | 3.82 |

The ranking and the nature gap hold under all three denominators. The individual percentages do not.

### Credits

`Credits Issued` sums `Quantity` on the issuance table, giving **494,128,300**. This figure is free of hierarchy double counting: an issuance row records a minting event with its own serial range, and only one of the 2,155 GSIDs that has ever issued is referenced as a parent (GSID 2500, whose 136,154 credits and its child's 28,832 are separate batches).

`Estimated Annual Credits` is never used as a headline, because 160 umbrella rows carry a programme level forecast while their children carry their own. For example GSID 12904 `Plant For Planet` forecasts 9,000,000 while its single child forecasts 2,250,000.

### No minimum sample size

Ratio charts apply no minimum project count. This is a census of a registry, not a sample of a population, so there is no inference and small counts are exact rather than unreliable. 434,814 credits per project across six `Energy Efficiency - Public Sector` projects is a fact about six real projects and the most extreme answer to the question the page asks. Counts are instead disclosed on every ratio chart label.

Categories are removed only when they are not part of the question: the blank project type (an orphan record), and `Climate Action` and `Partnership for the Goals` from the technology matrix, both being near constant across every row and therefore carrying no variance.

Two of the twenty type names are abbreviated on the matrix row labels, for width only: `Energy Efficiency - X` is shown as `EE X` and `Biomass, or Liquid Biofuel - X` as `Biofuel X`. The underlying values are the registry's own. Every row label carries its project count in the form `(n=...)`, which is how a two-project category and a two-thousand-project category are told apart without either being deleted.

---

## 7. Referential integrity

- One issuance row carries a GSID with no matching project. It is retained and appears against a blank project. Measures that count distinct countries exclude blanks explicitly for this reason.
- One serial number repeats across 16,444 rows.
- 2,155 of 3,772 projects have ever issued a credit.

---

## 8. Country field

116 distinct values in Projects, 84 with at least one issued credit. No country issues credits without a project record.

Values are ISO 3166 long forms with commas removed, so `Tanzania, United Republic of` arrives as `Tanzania United Republic of`. The forms that do not geocode reliably as written are `Tanzania United Republic of` (65 projects), `Congo the Democratic Republic of the` (34), `Lao People's Democratic Republic` (23), `Bolivia Plurinational State of` (9), `North Macedonia Republic of` (3), `Korea Republic of` (1) and `Kosovo Republic of` (1).

Six values are territories or disputed entities rather than UN member states: Aruba, Guam, Mayotte, New Caledonia, Taiwan, Kosovo. "Countries" in this analysis therefore means registry entries.

`Congo` (4 projects) and `Congo the Democratic Republic of the` (34) are separate countries and must not be matched together.

Geographic visuals use sorted bars rather than a choropleth, which avoids geocoding these forms and decodes more accurately than shaded area.

---

## 9. Status and the delivery pipeline

Status is close to a record of whether a project has completed its first verification, which is the same event that unlocks issuance.

| Status | Projects | Ever issued |
|---|---|---|
| Gold Standard Certified Project | 2,248 | 2,140 (95.2%) |
| Gold Standard Certified Design | 857 | 13 (1.5%) |
| Listed | 1,010 | 1 (0.1%) |

Any statement about non delivery has to control for status. The 32 countries with no issued credits hold 62 projects between them, of which 41 are Listed, 20 are Certified Design and one is Certified.

That one is GSID 11563, Tutly Solar PV Plant, Uzbekistan, a 131 MWp plant in commercial operation since July 2022 with an estimated 152,058 credits a year and none issued. The asset is real; the gap is on the issuance side.

### Ex ante crediting

Fourteen projects have issued credits while still Certified Design or Listed, 1,050,897 credits between them. Ten are typed A/R and an eleventh (GSID 3667, Canada) is afforestation filed under Other; the remaining three are hydro, industrial energy efficiency and one further Other. Six have a latest vintage beyond 2035. GSID 3667 has 182 separate batches covering vintages 2012 to 2060. This also accounts for the vintage range extending to 2061 and monitoring periods to 2065.

The fourteenth, GSID 23271 in Switzerland, issued on 2026-06-30, the final day of the extract, and is a status reporting lag rather than ex ante crediting.

---

## 10. Relationship between project count and credits

Spearman rank correlation between project count and credits issued is **0.73** across all 84 issuing countries and **0.81** within the top twenty. Project count does predict credits in rank terms.

What it does not predict is scale. Credits issued per project across the same twenty countries:

| Country | Projects | Credits | Per project |
|---|---|---|---|
| Panama | 5 | 4,343,279 | 868,655 |
| Chile | 8 | 5,214,398 | 651,799 |
| Ghana | 36 | 13,275,489 | 368,763 |
| Türkiye | 309 | 90,684,648 | 293,477 |
| Kenya | 244 | 46,324,375 | 189,853 |
| India | 648 | 97,054,886 | 149,776 |
| Rwanda | 193 | 6,949,015 | 36,005 |

A 24 fold spread, all within the top twenty by volume.

---

## 11. Validation targets

Anyone reproducing this build should hit these exactly:

| Check | Expected |
|---|---|
| `Gold Projects` rows loaded | 4,115 |
| `Gold Issuances` rows loaded | 16,444 |
| `Quantity` total | 494,128,300 |
| Distinct `Size` values after normalisation | 3 |
| Rows containing U+FFFD or Mac Roman artefacts after repair | 0 |
| `ProjectSDG` rows after split and unpivot, umbrellas excluded | 16,459 |
| `Total Projects` | 3,772 |
| Distinct countries | 115 |
| Mean goals per project | 4.36 |
