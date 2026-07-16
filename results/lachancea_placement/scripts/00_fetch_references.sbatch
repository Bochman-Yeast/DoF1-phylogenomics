#!/bin/bash
#SBATCH --job-name=lachancea_ref_fetch
#SBATCH --output=logs/00_fetch_references_%j.out
#SBATCH --error=logs/00_fetch_references_%j.err
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=2
#SBATCH --mem=4G
#SBATCH --partition=TODO_PARTITION
#SBATCH --account=TODO_ACCOUNT

set -euo pipefail
mkdir -p logs

# TODO: adjust to how this cluster loads conda (module load / source conda.sh / etc.)
source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate lachancea-placement   # or: conda activate yeast-id, if reused

WORKDIR="$(dirname "$0")/.."
cd "$WORKDIR"

REF_DIR="references"
mkdir -p "$REF_DIR"

# --- CBS 6340 reference -----------------------------------------------------
# TODO: replace with the verified accession from metadata/reference_accessions.tsv
# once you've confirmed it with `datasets summary genome accession <ACC>`.
CBS6340_ACC="TODO_VERIFY"

if [ "$CBS6340_ACC" = "TODO_VERIFY" ]; then
  echo "ERROR: set CBS6340_ACC to a verified accession before running." >&2
  exit 1
fi

echo "=== Verifying CBS 6340 accession ${CBS6340_ACC} ==="
datasets summary genome accession "$CBS6340_ACC" | tee "$REF_DIR/CBS6340_datasets_summary.json"

echo "=== Downloading CBS 6340 genome ==="
datasets download genome accession "$CBS6340_ACC" \
  --include genome,gff3,protein \
  --filename "$REF_DIR/CBS6340_${CBS6340_ACC}.zip"

unzip -o "$REF_DIR/CBS6340_${CBS6340_ACC}.zip" -d "$REF_DIR/CBS6340_${CBS6340_ACC}"

# --- Panel metadata / genomes (Route B only — see README) ------------------
# If a joint SNP catalog exists (Route A), skip this section — reads are
# aligned to CBS 6340 directly, panel genotypes come from the catalog/VCF,
# not from downloading each panel assembly.
#
# For Route B, populate metadata/panel_table_s1_template.tsv from the paper's
# Table S1 first, then loop over a representative subset (several per group)
# here, each verified with `datasets summary genome accession` before use.
echo "Route A/B decision + panel genome fetch: see README.md — requires"
echo "metadata/panel_table_s1_template.tsv to be filled in from the paper first."
