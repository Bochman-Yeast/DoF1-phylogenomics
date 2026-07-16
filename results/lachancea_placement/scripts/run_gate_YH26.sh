#!/bin/bash
# Submits the Step 1 + Step 2 chain for YH26 only, per task instructions:
# "Before the full run, do Step 1 + Step 2 for one isolate (YH26) end-to-end,
# show me the placement result, and wait for go-ahead."
#
# Each job depends on the previous via --dependency=afterok. Fill in every
# TODO in scripts/00-04 before running this — see NOTES_ENVIRONMENT_GAP.md.

set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p logs

JID0=$(sbatch --parsable scripts/00_fetch_references.sbatch)
echo "00_fetch_references: job $JID0"

JID1=$(sbatch --parsable --dependency=afterok:"$JID0" scripts/01_ani_gate.sbatch YH26)
echo "01_ani_gate YH26: job $JID1"

JID2=$(sbatch --parsable --dependency=afterok:"$JID0" scripts/02_map_variants.sbatch YH26)
echo "02_map_variants YH26: job $JID2"

JID3=$(sbatch --parsable --dependency=afterok:"$JID0:$JID2" scripts/04_build_snp_tree.sbatch YH26)
echo "04_build_snp_tree YH26: job $JID3"

cat <<EOF

Submitted chain: $JID0 -> {$JID1, $JID2} -> $JID3
Note: $JID1 (ANI) depends only on $JID0 (reference fetch); $JID3 (tree) depends
on both $JID0 (panel VCF location) and $JID2 (isolate mapping/variants). Check with:
  squeue -u \$USER
Once complete, review:
  ani/YH26_vs_CBS6340.skani.tsv
  alignment/YH26_genotyping_report.tsv
  tree/lachancea_placement.nwk
before scaling to YH72 and the YH140 bin.
EOF
