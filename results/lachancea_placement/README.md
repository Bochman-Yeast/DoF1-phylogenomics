# Lachancea thermotolerans placement — YH26, YH72, YH140(bin)

Placement of three wild, bark-associated *L. thermotolerans* isolates
(YH26, YH72, and the YH140 metagenomic bin) within the ecological population
structure described by Vicente, Friedrich, Schacherer, Freel, Marquina &
Santos, *Mol Ecol* 2025 (doi 10.1111/mec.17667; 145 strains, six ecological
groups). Mirrors the approach used for the *S. cerevisiae* DoF1 placement in
this repo's root notebook, adapted for read-based (ONT) placement against a
short-read reference panel.

**Read `NOTES_ENVIRONMENT_GAP.md` first.** This directory currently contains
only scripts/templates — no isolate data, reference genomes, or panel
metadata exist in the session that built it. Run everything below on your
HPC where `results/YH26`, `results/YH72`, `results/YH140/mixed_investigation`,
and the `yeast-id` environment actually live.

## Gate: YH26 only, then stop

Per the task instructions, run Step 1 + Step 2 for **YH26 only** first and
share the result before scaling to YH72 and the YH140 bin.
`scripts/run_gate_YH26.sh` runs exactly that slice.

```
cd results/lachancea_placement
bash scripts/run_gate_YH26.sh          # submits the YH26-only sbatch chain
```

It submits, in order (each depends on the previous via `--dependency=afterok`):
1. `00_fetch_references.sbatch` — CBS 6340 + panel genomes/metadata via
   `datasets`, each verified with `datasets summary genome accession`
2. `01_ani_gate.sbatch YH26` — skani ANI, YH26 vs CBS 6340
3. `02_map_variants.sbatch YH26` — minimap2 `map-ont` + Clair3
   `--include_all_ctgs`, YH26 reads vs CBS 6340
4. `03_genotype_and_alignment.py` (via `04_build_snp_tree.sbatch YH26`) —
   genotype YH26 at panel SNP sites (Clair3 calls + depth-confirmed hom-ref),
   build the combined IUPAC alignment, infer a tree (FastTree by default)

## Full run (after go-ahead)

Once YH26's gate result is reviewed and approved, extend the same chain to
YH72 and the YH140 bin:

```
for ISO in YH26 YH72 YH140; do
  sbatch scripts/01_ani_gate.sbatch $ISO
done
# then the mapping/genotyping/tree chain per isolate — see run_gate_YH26.sh
# for the exact dependency pattern to replicate.
```

**YH140 caveat:** it is a ~10.6 Mb / 15-contig metagenomic bin (co-culture
with *T. delbrueckii*), not a clonal assembly. Lower completeness/contiguity
than YH26/YH72 is expected. If Clair3/genotyping coverage over panel sites is
too sparse for confident tree placement, fall back to ANI-only for YH140 and
say so explicitly in the summary — do not force a SNP-tree placement on
thin data.

## Two placement routes (Step 2)

- **Route A — joint catalog** (`03_genotype_and_alignment.py`): use if the
  paper/Zenodo provides a joint SNP catalog or VCF for the 145-strain panel.
  Genotype each isolate's Clair3 calls at the panel's sites, combine with
  depth-confirmed homozygous-reference calls, build an IUPAC-coded alignment,
  infer a tree. This is the preferred/decisive path per the task.
- **Route B — representative genomes, no catalog**: if no joint catalog
  exists, download several representative assemblies per ecological group
  from PRJNA1111406/PRJEB29656, and reuse the BUSCO → MAFFT → trimAl →
  IQ-TREE approach already implemented in
  `../../DoF1_phylogenomics_pipeline.ipynb` at repo root, substituting the
  Lachancea genomes/isolates for the *S. cerevisiae* set. skani all-vs-all
  ANI (`01_ani_gate.sbatch`, extended to the representative set) supplements
  the tree with nearest-neighbor identity.

Check the paper's Data Availability section and Zenodo (Schacherer group) for
Route A before defaulting to Route B.

## Outputs expected here once runs complete

- `LACHANCEA_PLACEMENT_SUMMARY.md` — filled in from actual results (currently
  a template with `TODO` placeholders — do not treat current contents as
  findings)
- `metadata/reference_accessions.tsv` — accessions actually used, each
  `datasets summary`-confirmed
- `metadata/panel_table_s1.tsv` — strain → group → ecological origin, pulled
  from the paper's Table S1
- `figures/` — tree (three isolates among six panel groups, colored by
  ecological origin) and ANI table/heatmap
