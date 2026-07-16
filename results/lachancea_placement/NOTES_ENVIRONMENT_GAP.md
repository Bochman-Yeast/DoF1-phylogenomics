# Why this directory is scripts/templates, not results

This scaffolding was built in a cloud Claude Code session that has git access
to this repo only — no HPC/SLURM, no `yeast-id` (or any) conda environment,
none of the `results/YH26`, `results/YH72`, `results/YH140/mixed_investigation`
data on disk, and outbound network to NCBI blocked by the session's egress
policy (confirmed live: `api.ncbi.nlm.nih.gov` → 403 policy denial). None of
the actual analysis in the task description could be executed there.

Everything under `lachancea_placement/` was therefore written as scripts and
templates for you to run on the cluster where the real pipeline, envs, and
upstream results live. Nothing here should be read as a result.

## What you need to do before/while running

1. **Verify accessions yourself.** `metadata/reference_accessions.tsv` has a
   candidate CBS 6340 accession marked `UNVERIFIED` — I recalled it from
   training data, not from a live NCBI lookup, so treat it as a lead, not a
   fact. Run `datasets summary genome accession <ACC>` per the task
   instructions and correct the row before anything downstream uses it.

2. **Locate the panel data yourself.** I could not fetch the Vicente et al.
   2025 (Mol Ecol, doi 10.1111/mec.17667) supplement, the bioRxiv preprint,
   PRJNA1111406/PRJEB29656 metadata, or check Zenodo for a joint SNP catalog —
   all of that requires network access this session doesn't have. Table S1
   (strain → group → accession) needs to be pulled from the paper directly and
   dropped into `metadata/panel_table_s1_template.tsv`. Whether a joint
   catalog exists (Route A below) or not (Route B) determines which script
   path to run — check the paper's Data Availability section and its Zenodo
   link first.

3. **Point scripts at your actual paths.** `results/YH26/...`,
   `results/YH72/...`, `results/YH140/mixed_investigation/...`, the
   `yeast-id` env (or a new `lachancea-placement` env — see `envs/`), your
   SLURM account/partition, and the Clair3 ONT model path used for the
   upstream species-ID pipeline are all placeholders (`TODO:` comments) in
   the scripts below. Fill them in from your cluster's actual layout.

4. **Run Step 1 + Step 2 for YH26 only first** (`scripts/run_gate_YH26.sh`
   orchestrates this), then paste me the ANI number, the tree/placement
   output, and any errors. I'll review before you scale to YH72 and the
   YH140 bin.
