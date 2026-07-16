# Lachancea thermotolerans placement — summary

> **TEMPLATE — no results yet.** This file is a skeleton to be filled in
> after the HPC runs complete (see `README.md`, `NOTES_ENVIRONMENT_GAP.md`).
> Every value below is a placeholder; do not cite this file as findings until
> the `TODO`s are replaced with real numbers from actual runs.

## Reference and panel data used

| Item | Accession / source | Verified via `datasets summary`? |
|---|---|---|
| CBS 6340 reference | TODO | TODO |
| Panel (Vicente et al. 2025) | PRJNA1111406 / PRJEB29656, Table S1 | n/a (paper supplement, not `datasets`) |
| Joint SNP catalog | TODO — Route A only, confirm existence first | n/a |

Full accession table: `metadata/reference_accessions.tsv`
Full panel metadata: `metadata/panel_table_s1.tsv` (fill from `panel_table_s1_template.tsv`)

## Step 1 — ANI to CBS 6340

| Isolate | Source | ANI to CBS 6340 | Alignment fraction | Notes |
|---|---|---|---|---|
| YH26 | tulip poplar bark, New River Gorge, WV | TODO | TODO | |
| YH72 | ash bark, New Kensington, PA | TODO | TODO | |
| YH140 (Lt bin) | shagbark hickory bark, Bloomington, IN | TODO | TODO | metagenomic bin — lower contiguity/completeness than clonal assemblies; caveat applies to all downstream placement |

## Step 2/3 — Ecological group assignment

| Isolate | Route (A: joint catalog / B: representative genomes) | Assigned group | Confidence | Rationale |
|---|---|---|---|---|
| YH26 | TODO | TODO | TODO | TODO |
| YH72 | TODO | TODO | TODO | TODO |
| YH140 (Lt bin) | TODO | TODO | TODO | flag if ANI-only fallback was used due to bin completeness |

**Wild-vs-anthropised call:** TODO — explicit statement of whether each
isolate clusters with natural/wild-origin lineages (ecological expectation
for bark isolates) or with anthropised/wine-associated lineages. Flag any
isolate placing among wine/anthropised strains as a surprise finding
requiring discussion.

## Step 4 — Diversity context

TODO — per isolate: divergence relative to panel range, tree branch position,
whether it nests inside an existing group or represents novel/basal
diversity not captured by the 145-strain panel.

## Caveats

- Platform mismatch: panel is short-read (Illumina/GATK-type calling); these
  isolates are ONT/Clair3. Site intersection and the depth-based hom-ref
  fallback (see `scripts/03_genotype_and_alignment.py`) partially mitigate
  this but do not eliminate it — treat branch lengths with caution.
- YH140 is a metagenomic bin recovered by contig binning from a two-species
  co-culture (with *T. delbrueckii*), not a clonal assembly. If Clair3/depth
  coverage at panel sites was too sparse for confident tree placement, this
  isolate was placed by ANI only — state explicitly if that occurred.
- Scope: this is a placement analysis for the paper's Lachancea arm, not a
  full population-genomics or gene-content/anthropisation study.
