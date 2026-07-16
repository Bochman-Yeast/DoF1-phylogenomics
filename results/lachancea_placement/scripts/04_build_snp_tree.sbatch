#!/bin/bash
#SBATCH --job-name=lachancea_tree
#SBATCH --output=logs/04_tree_%x_%j.out
#SBATCH --error=logs/04_tree_%x_%j.err
#SBATCH --time=02:00:00
#SBATCH --cpus-per-task=8
#SBATCH --mem=16G
#SBATCH --partition=TODO_PARTITION
#SBATCH --account=TODO_ACCOUNT

# Usage: sbatch 04_build_snp_tree.sbatch <ISOLATE> [<ISOLATE2> ...]
# Genotypes each isolate at the panel's SNP sites (03_genotype_and_alignment.py),
# extracts the panel's own IUPAC-coded alignment at the same sites, concatenates
# everything into one multi-FASTA, and infers a tree (FastTree JC by default).

set -euo pipefail
ISOLATES=("$@")
if [ "${#ISOLATES[@]}" -eq 0 ]; then
  echo "Usage: sbatch 04_build_snp_tree.sbatch <ISOLATE> [<ISOLATE2> ...]" >&2
  exit 1
fi

source "$(conda info --base)/etc/profile.d/conda.sh"
conda activate lachancea-placement

WORKDIR="$(dirname "$0")/.."
cd "$WORKDIR"
mkdir -p logs alignment tree

# TODO: point at the joint panel SNP catalog/VCF once located (Route A —
# see README + NOTES_ENVIRONMENT_GAP.md). Must be bgzipped + tabix-indexed,
# biallelic SNPs only (or let 03_genotype_and_alignment.py's bcftools filter
# handle that).
PANEL_VCF="TODO_PATH_TO_PANEL_JOINT_VCF.vcf.gz"
if [ ! -f "$PANEL_VCF" ]; then
  echo "ERROR: panel joint VCF not found at $PANEL_VCF." \
       "If no joint catalog exists for this panel, use Route B instead (see README)." >&2
  exit 1
fi

# --- panel's own IUPAC-coded alignment at the biallelic SNP site set -------
bcftools view -m2 -M2 -v snps "$PANEL_VCF" -Oz -o alignment/panel_biallelic_snps.vcf.gz
tabix -p vcf alignment/panel_biallelic_snps.vcf.gz

bcftools query -f '%CHROM\t%POS\t%REF\t%ALT[\t%GT]\n' alignment/panel_biallelic_snps.vcf.gz \
  > alignment/panel_sites_gt.tsv
bcftools query -l alignment/panel_biallelic_snps.vcf.gz > alignment/panel_samples.txt

python3 - <<'PYEOF'
import csv
IUPAC = {frozenset("AG"):"R", frozenset("CT"):"Y", frozenset("GC"):"S",
         frozenset("AT"):"W", frozenset("GT"):"K", frozenset("AC"):"M"}
def code(ref, alt, gt):
    alleles = gt.replace("|", "/").split("/")
    if "." in alleles:
        return "N"
    bases = sorted({[ref, alt][int(a)] for a in alleles})
    return bases[0] if len(bases) == 1 else IUPAC.get(frozenset(bases), "N")

samples = [l.strip() for l in open("alignment/panel_samples.txt")]
seqs = {s: [] for s in samples}
with open("alignment/panel_sites_gt.tsv") as fh:
    for line in fh:
        f = line.rstrip("\n").split("\t")
        ref, alt, gts = f[2], f[3], f[4:]
        for s, gt in zip(samples, gts):
            seqs[s].append(code(ref, alt, gt))

with open("alignment/panel_block.fasta", "w") as out:
    for s in samples:
        out.write(f">{s}\n{''.join(seqs[s])}\n")
print(f"Panel alignment block: {len(samples)} samples")
PYEOF

# --- per-isolate genotyping at the same site set ----------------------------
cat alignment/panel_block.fasta > alignment/combined.fasta

for ISOLATE in "${ISOLATES[@]}"; do
  echo "=== Genotyping ${ISOLATE} at panel sites ==="
  python3 scripts/03_genotype_and_alignment.py \
    --panel-vcf alignment/panel_biallelic_snps.vcf.gz \
    --isolate-name "$ISOLATE" \
    --isolate-vcf "variants/${ISOLATE}_clair3/merge_output.vcf.gz" \
    --isolate-depth-bed "mapping/${ISOLATE}_vs_CBS6340.per-base.bed.gz" \
    --min-depth 5 \
    --out-fasta "alignment/${ISOLATE}_block.fasta" \
    --out-report "alignment/${ISOLATE}_genotyping_report.tsv"
  cat "alignment/${ISOLATE}_block.fasta" >> alignment/combined.fasta
done

echo "=== FastTree (JC) ==="
FastTree -nt -gtr < alignment/combined.fasta > tree/lachancea_placement.nwk

echo "Wrote tree/lachancea_placement.nwk"
echo "For stronger support, rerun with IQ-TREE instead:"
echo "  iqtree2 -s alignment/combined.fasta -m GTR+G -bb 1000 -nt AUTO -pre tree/lachancea_placement_iqtree"
