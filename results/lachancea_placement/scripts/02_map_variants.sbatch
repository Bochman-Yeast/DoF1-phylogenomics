#!/bin/bash
#SBATCH --job-name=lachancea_variants
#SBATCH --output=logs/02_variants_%x_%j.out
#SBATCH --error=logs/02_variants_%x_%j.err
#SBATCH --time=04:00:00
#SBATCH --cpus-per-task=16
#SBATCH --mem=32G
#SBATCH --partition=TODO_PARTITION
#SBATCH --account=TODO_ACCOUNT

# Usage: sbatch 02_map_variants.sbatch <ISOLATE>
# Step 2 (Route A): map isolate ONT reads to CBS 6340 with minimap2 map-ont,
# call variants with Clair3 --include_all_ctgs (ONT sup model — must match
# the model used in the upstream YH26/YH72 species-ID pipeline), and compute
# per-site depth for later hom-ref confirmation at panel SNP sites.

set -euo pipefail
ISOLATE="${1:?Usage: sbatch 02_map_variants.sbatch <ISOLATE>}"

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate lachancea-placement

WORKDIR="$(dirname "$0")/.."
cd "$WORKDIR"
mkdir -p logs mapping variants

# TODO: point at the actual upstream filtered-reads paths (species-ID pipeline outputs).
case "$ISOLATE" in
  YH26) READS="../YH26/TODO_PATH_TO_FILTERED_READS.fastq.gz" ;;
  YH72) READS="../YH72/TODO_PATH_TO_FILTERED_READS.fastq.gz" ;;
  YH140)
    echo "NOTE: YH140 is a co-culture bin — confirm read partitioning/binning" \
         "already separated Lt reads before mapping. See mixed_investigation/ notes." ;;
  *) echo "Unknown isolate: $ISOLATE" >&2; exit 1 ;;
esac
: "${READS:?Set READS for $ISOLATE}"

REF_FASTA=$(find references/CBS6340_*/ncbi_dataset/data -name "*.fna" | head -n1)
if [ -z "$REF_FASTA" ] || [ ! -f "$READS" ]; then
  echo "ERROR: reference or reads not found — check paths above and run 00_fetch_references.sbatch." >&2
  exit 1
fi

# TODO: confirm this matches the Clair3 model dir used upstream.
CLAIR3_MODEL="TODO_PATH_TO_ONT_SUP_MODEL"

THREADS="${SLURM_CPUS_PER_TASK:-16}"
BAM="mapping/${ISOLATE}_vs_CBS6340.sorted.bam"

echo "=== minimap2 map-ont: ${ISOLATE} -> CBS 6340 ==="
minimap2 -ax map-ont -t "$THREADS" "$REF_FASTA" "$READS" \
  | samtools sort -@ "$THREADS" -o "$BAM" -
samtools index "$BAM"

echo "=== Clair3: ${ISOLATE} ==="
run_clair3.sh \
  --bam_fn="$BAM" \
  --ref_fn="$REF_FASTA" \
  --threads="$THREADS" \
  --platform="ont" \
  --model_path="$CLAIR3_MODEL" \
  --include_all_ctgs \
  --output="variants/${ISOLATE}_clair3"

echo "=== mosdepth (per-base depth, for hom-ref confirmation) ==="
mosdepth -t "$THREADS" -x "mapping/${ISOLATE}_vs_CBS6340" "$BAM"

echo "Done: variants/${ISOLATE}_clair3/merge_output.vcf.gz, mapping/${ISOLATE}_vs_CBS6340.per-base.bed.gz"
