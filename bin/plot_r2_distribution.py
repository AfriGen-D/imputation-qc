#!/usr/bin/env python3
"""Histogram of imputation R² with a quality-cutoff line."""

import argparse
import sys
import pandas as pd
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--metrics", required=True)
    p.add_argument("--threshold", type=float, default=0.3)
    p.add_argument("--output", required=True)
    args = p.parse_args()

    df = pd.read_csv(args.metrics, sep="\t")
    r2 = pd.to_numeric(df["R2"], errors="coerce").dropna()
    if r2.empty:
        sys.exit("No numeric R2 values found in metrics file")

    fig, ax = plt.subplots(figsize=(8, 5), dpi=120)
    ax.hist(r2, bins=50, range=(0, 1), color="#1a6e1a", edgecolor="white", alpha=0.85)
    ax.axvline(args.threshold, color="#d23f31", linestyle="--", linewidth=2,
               label=f"R² ≥ {args.threshold} (quality cutoff)")
    pct_above = (r2 >= args.threshold).mean() * 100
    ax.set_title(f"Imputation R² Distribution\n"
                 f"n = {len(r2):,} variants | mean R² = {r2.mean():.3f} | "
                 f"{pct_above:.1f}% pass cutoff")
    ax.set_xlabel("Imputation R² (Minimac4 INFO/R2)")
    ax.set_ylabel("Number of variants")
    ax.set_xlim(0, 1)
    ax.legend(loc="upper left")
    ax.grid(axis="y", linestyle=":", alpha=0.5)
    fig.tight_layout()
    fig.savefig(args.output)


if __name__ == "__main__":
    main()
