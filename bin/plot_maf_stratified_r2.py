#!/usr/bin/env python3
"""R² by MAF bin (singletons / rare / low-freq / common)."""

import argparse
import sys
import numpy as np
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def maf(af):
    """Convert allele frequency to minor allele frequency."""
    return np.minimum(af, 1.0 - af)


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--metrics", required=True)
    p.add_argument("--bins", default="0.001,0.01,0.05",
                   help="Comma-separated MAF break points (excl. 0 and 0.5)")
    p.add_argument("--output-plot", required=True)
    p.add_argument("--output-stats", required=True)
    args = p.parse_args()

    df = pd.read_csv(args.metrics, sep="\t")
    df["AF"] = pd.to_numeric(df["AF"], errors="coerce")
    df["R2"] = pd.to_numeric(df["R2"], errors="coerce")
    df = df.dropna(subset=["AF", "R2"])
    if df.empty:
        sys.exit("No usable AF/R2 rows")

    df["MAF"] = maf(df["AF"])

    breaks = [0.0] + sorted(float(b) for b in args.bins.split(",")) + [0.5]
    labels = [f"({breaks[i]:g}, {breaks[i+1]:g}]" for i in range(len(breaks) - 1)]
    df["bin"] = pd.cut(df["MAF"], bins=breaks, labels=labels, include_lowest=True)

    grouped = df.groupby("bin", observed=True)["R2"]
    stats = grouped.agg(["count", "median", "mean", "std"]).round(4).reset_index()
    stats.columns = ["MAF_bin", "n", "median_R2", "mean_R2", "std_R2"]
    stats.to_csv(args.output_stats, sep="\t", index=False)

    data = [g.values for _, g in grouped if len(g) > 0]
    bin_labels = [str(name) for name, g in grouped if len(g) > 0]

    fig, ax = plt.subplots(figsize=(9, 5), dpi=120)
    bp = ax.boxplot(data, tick_labels=bin_labels, showfliers=False, patch_artist=True)
    for patch in bp["boxes"]:
        patch.set_facecolor("#1a6e1a")
        patch.set_alpha(0.7)
    ax.axhline(0.3, color="#d23f31", linestyle="--", linewidth=1.5, alpha=0.7,
               label="R² = 0.3 cutoff")
    ax.set_title(f"Imputation R² by MAF Bin\n"
                 f"n = {len(df):,} variants across {len(data)} bins")
    ax.set_xlabel("MAF bin")
    ax.set_ylabel("Imputation R²")
    ax.set_ylim(0, 1.05)
    ax.legend(loc="lower right")
    ax.grid(axis="y", linestyle=":", alpha=0.5)
    fig.tight_layout()
    fig.savefig(args.output_plot)


if __name__ == "__main__":
    main()
