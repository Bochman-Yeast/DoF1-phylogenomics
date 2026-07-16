#!/usr/bin/env python3
"""Route A genotyping: place one ONT isolate onto the panel's SNP site set.

For each panel site (biallelic SNP only — indels/multiallelics excluded
upstream), genotype the isolate two ways:
  1. If Clair3 called a PASS variant at that site, use its GT.
  2. Otherwise, check isolate read depth at that position (mosdepth per-base
     bed). If depth >= --min-depth, call homozygous reference (no variant
     evidence + adequate coverage). Below that, the site is missing (N).

This avoids full genotype-likelihood joint calling (prohibitive at ONT
coverage against a 145-strain short-read panel) at the cost of some
missingness at low-coverage sites — same tradeoff used for the S. cerevisiae
DoF1-panel placement.

Run once per isolate, then concatenate the per-isolate FASTA blocks emitted
here with the panel's own IUPAC-coded alignment (extracted separately from
the panel VCF with `bcftools query`) before tree inference.

Requires: bcftools, tabix, python3 (stdlib only).
"""
import argparse
import subprocess
import sys

IUPAC = {
    frozenset("AG"): "R", frozenset("CT"): "Y", frozenset("GC"): "S",
    frozenset("AT"): "W", frozenset("GT"): "K", frozenset("AC"): "M",
}


def iupac_code(ref: str, alt: str, gt: str) -> str:
    alleles = gt.replace("|", "/").split("/")
    if "." in alleles:
        return "N"
    bases = sorted({[ref, alt][int(a)] for a in alleles})
    if len(bases) == 1:
        return bases[0]
    return IUPAC.get(frozenset(bases), "N")


def load_panel_sites(panel_vcf: str):
    """Return list of (chrom, pos, ref, alt) for biallelic SNP sites only."""
    cmd = [
        "bcftools", "view", "-m2", "-M2", "-v", "snps", panel_vcf,
    ]
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, text=True)
    sites = []
    for line in p.stdout:
        if line.startswith("#"):
            continue
        f = line.rstrip("\n").split("\t")
        chrom, pos, ref, alt = f[0], f[1], f[3], f[4]
        if len(ref) == 1 and len(alt) == 1:
            sites.append((chrom, int(pos), ref, alt))
    p.wait()
    if p.returncode != 0:
        sys.exit(f"bcftools view failed on {panel_vcf}")
    return sites


def load_isolate_calls(isolate_vcf: str, sites):
    """chrom,pos -> GT string, for PASS biallelic SNP calls only."""
    site_set = {(c, p) for c, p, r, a in sites}
    cmd = [
        "bcftools", "view", "-f", "PASS", "-m2", "-M2", "-v", "snps",
        isolate_vcf,
    ]
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, text=True)
    calls = {}
    for line in p.stdout:
        if line.startswith("#"):
            continue
        f = line.rstrip("\n").split("\t")
        chrom, pos = f[0], int(f[1])
        if (chrom, pos) not in site_set:
            continue
        fmt = f[8].split(":")
        sample = f[9].split(":")
        gt = sample[fmt.index("GT")]
        calls[(chrom, pos)] = gt
    p.wait()
    if p.returncode != 0:
        sys.exit(f"bcftools view failed on {isolate_vcf}")
    return calls


def depth_at_sites(depth_bed: str, sites, min_depth: int):
    """chrom,pos -> bool(depth >= min_depth), via a single tabix batch query."""
    bed_lines = "\n".join(f"{c}\t{p-1}\t{p}" for c, p, r, a in sites)
    regions_file = "/tmp/_panel_sites_query.bed"
    with open(regions_file, "w") as fh:
        fh.write(bed_lines + "\n")

    cmd = ["tabix", "-R", regions_file, depth_bed]
    p = subprocess.Popen(cmd, stdout=subprocess.PIPE, text=True)
    covered = {}
    for line in p.stdout:
        c, start, end, depth = line.rstrip("\n").split("\t")
        pos = int(start) + 1  # mosdepth per-base bed is 0-based half-open
        covered[(c, pos)] = int(depth) >= min_depth
    p.wait()
    if p.returncode != 0:
        sys.exit(f"tabix failed on {depth_bed} (is it bgzipped + .csi indexed?)")
    return covered


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--panel-vcf", required=True,
                     help="joint panel VCF (bgzipped+indexed); used only to fix the site set")
    ap.add_argument("--isolate-name", required=True)
    ap.add_argument("--isolate-vcf", required=True, help="Clair3 merge_output.vcf.gz")
    ap.add_argument("--isolate-depth-bed", required=True,
                     help="mosdepth *.per-base.bed.gz (bgzipped+tabix-indexed)")
    ap.add_argument("--min-depth", type=int, default=5)
    ap.add_argument("--out-fasta", required=True,
                     help="single-record FASTA block for this isolate, in panel site order")
    ap.add_argument("--out-report", required=True)
    args = ap.parse_args()

    sites = load_panel_sites(args.panel_vcf)
    if not sites:
        sys.exit("No biallelic SNP sites found in panel VCF.")

    calls = load_isolate_calls(args.isolate_vcf, sites)
    depth_ok = depth_at_sites(args.isolate_depth_bed, sites, args.min_depth)

    seq, n_variant, n_homref, n_missing = [], 0, 0, 0
    for chrom, pos, ref, alt in sites:
        gt = calls.get((chrom, pos))
        if gt is not None:
            seq.append(iupac_code(ref, alt, gt))
            n_variant += 1
        elif depth_ok.get((chrom, pos), False):
            seq.append(ref)
            n_homref += 1
        else:
            seq.append("N")
            n_missing += 1

    with open(args.out_fasta, "w") as fh:
        fh.write(f">{args.isolate_name}\n{''.join(seq)}\n")

    with open(args.out_report, "w") as fh:
        total = len(sites)
        fh.write("isolate\tn_sites\tn_variant_calls\tn_homref_by_depth\tn_missing\tpct_missing\n")
        fh.write(f"{args.isolate_name}\t{total}\t{n_variant}\t{n_homref}\t{n_missing}\t"
                  f"{100*n_missing/total:.2f}\n")

    print(f"{args.isolate_name}: {total} sites | variant={n_variant} "
          f"homref={n_homref} missing={n_missing} ({100*n_missing/total:.1f}%)",
          file=sys.stderr)


if __name__ == "__main__":
    main()
