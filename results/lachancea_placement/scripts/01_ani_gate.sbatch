#!/bin/bash
#SBATCH --job-name=lachancea_ani
#SBATCH --output=logs/01_ani_%x_%j.out
#SBATCH --error=logs/01_ani_%x_%j.err
#SBATCH --time=00:20:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=8G
#SBATCH --partition=TODO_PARTITION
#SBATCH --account=TODO_ACCOUNT

# Usage: sbatch 01_ani_gate.sbatch <ISOLATE>
#   ISOLATE in {YH26, YH72, YH140}
# Step 1: ANI of the isolate assembly/bin to CBS 6340 with skani, per the
# task's `dist -s 70 --slow` spec. Confirms species ID and records baseline
# divergence before any variant-based placement.

set -euo pipefail
ISOLATE="${1:?Usage: sbatch 01_ani_gate.sbatch <ISOLATE>}"

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate lachancea-placement

WORKDIR="$(dirname "$0")/.."
cd "$WORKDIR"
mkdir -p logs ani

# TODO: point at the actual upstream assembly paths.
case "$ISOLATE" in
  YH26)
    QUERY_FASTA="../YH26/TODO_PATH_TO_ASSEMBLY.fasta" ;;
  YH72)
    QUERY_FASTA="../YH72/TODO_PATH_TO_ASSEMBLY.fasta" ;;
  YH140)
    # the ~10.6 Mb / 15-contig L. thermotolerans bin from the mixed-culture investigation
    QUERY_FASTA="../YH140/mixed_investigation/TODO_PATH_TO_LT_BIN.fasta" ;;
  *)
    echo "Unknown isolate: $ISOLATE" >&2; exit 1 ;;
esac

REF_FASTA=$(find references/CBS6340_*/ncbi_dataset/data -name "*.fna" | head -n1)
if [ -z "$REF_FASTA" ]; then
  echo "ERROR: CBS 6340 reference FASTA not found — run 00_fetch_references.sbatch first." >&2
  exit 1
fi
if [ ! -f "$QUERY_FASTA" ]; then
  echo "ERROR: $QUERY_FASTA not found — set the real path for $ISOLATE." >&2
  exit 1
fi

echo "=== skani dist: ${ISOLATE} vs CBS 6340 ==="
skani dist -s 70 --slow \
  -q "$QUERY_FASTA" \
  -r "$REF_FASTA" \
  -o "ani/${ISOLATE}_vs_CBS6340.skani.tsv" \
  -t "${SLURM_CPUS_PER_TASK:-4}"

cat "ani/${ISOLATE}_vs_CBS6340.skani.tsv"
echo "Wrote ani/${ISOLATE}_vs_CBS6340.skani.tsv"
