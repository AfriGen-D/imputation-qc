#!/usr/bin/env python3
"""Build metrics.tsv and qc_summary.txt from a VCF query or a Minimac .info file.

Standard library only: this runs in the preprocessing container.
"""

import argparse
import gzip
import sys

COLUMNS = ["CHROM", "POS", "REF", "ALT", "AF", "R2", "IMPUTED"]


def rows_from_query(lines):
    """Rows of `bcftools query -f '%CHROM %POS %REF %ALT %INFO/AF %INFO/R2 %INFO'` (tabs).

    Minimac4 flags a genotyped marker TYPED (or TYPED_ONLY). It flags it
    IMPUTED as well when it was also imputed, so IMPUTED alone cannot tell
    the two apart. "Imputed" here means "not genotyped".
    """
    for line in lines:
        chrom, pos, ref, alt, af, r2, info = line.rstrip("\n").split("\t", 6)
        flags = {item for item in info.split(";") if "=" not in item}
        imputed = 0 if flags & {"TYPED", "TYPED_ONLY"} else 1
        yield [chrom, pos, ref, alt, af, r2, imputed]


def rows_from_info(lines):
    """Rows of a Minimac3 / early Minimac4 tab-separated .info file."""
    lines = iter(lines)
    header = next(lines, "").rstrip("\n").split("\t")
    missing = [name for name in ("SNP", "Rsq") if name not in header]
    if missing:
        sys.exit(f"ERROR: column(s) not found in info file: {', '.join(missing)}")
    for line in lines:
        rec = dict(zip(header, line.rstrip("\n").split("\t")))
        parts = rec["SNP"].split(":")
        chrom, pos = parts[:2] if len(parts) >= 2 else (".", ".")
        if len(parts) >= 4:
            ref, alt = parts[2], parts[3]
        else:
            ref, alt = rec.get("REF(0)", "."), rec.get("ALT(1)", ".")
        af = rec.get("ALT_Frq") or rec.get("MAF") or "."
        imputed = 0 if rec.get("Genotyped") in ("Genotyped", "Typed_Only") else 1
        yield [chrom, pos, ref, alt, af, rec["Rsq"], imputed]


def write_outputs(rows, metrics_path, summary_path):
    n = imputed = pass03 = pass08 = 0
    total = 0.0
    with open(metrics_path, "w") as out:
        out.write("\t".join(COLUMNS) + "\n")
        for row in rows:
            out.write("\t".join(str(v) for v in row) + "\n")
            try:
                r2 = float(row[5])
            except ValueError:
                continue
            n += 1
            total += r2
            imputed += row[6]
            pass03 += r2 >= 0.3
            pass08 += r2 >= 0.8

    def share(count):
        return f"{count} ({(count * 100 / n if n else 0):.1f}%)"

    with open(summary_path, "w") as out:
        out.write(
            f"Total variants: {n}\n"
            f"Imputed variants: {imputed}\n"
            f"Genotyped variants: {n - imputed}\n"
            f"Mean R2: {(total / n if n else 0):.3f}\n"
            f"Variants R2 >= 0.3: {share(pass03)}\n"
            f"Variants R2 >= 0.8: {share(pass08)}\n"
        )


def main():
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    source = p.add_mutually_exclusive_group(required=True)
    source.add_argument("--query", action="store_true", help="read bcftools query output on stdin")
    source.add_argument("--info", help="path to a .info.gz file")
    p.add_argument("--metrics", default="metrics.tsv")
    p.add_argument("--summary", default="qc_summary.txt")
    args = p.parse_args()

    if args.query:
        write_outputs(rows_from_query(sys.stdin), args.metrics, args.summary)
    else:
        with gzip.open(args.info, "rt") as fh:
            write_outputs(rows_from_info(fh), args.metrics, args.summary)


if __name__ == "__main__":
    main()
