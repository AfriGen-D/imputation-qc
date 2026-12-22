"""Synthetic sites only; no participant data."""

import gzip
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "bin" / "extract_metrics.py"


def run(args, stdin=None):
    with tempfile.TemporaryDirectory() as tmp:
        subprocess.run([sys.executable, str(SCRIPT), *args], cwd=tmp, input=stdin, text=True, check=True)
        metrics = (Path(tmp) / "metrics.tsv").read_text().splitlines()
        summary = (Path(tmp) / "qc_summary.txt").read_text().splitlines()
    return [line.split("\t") for line in metrics[1:]], dict(line.split(": ", 1) for line in summary)


class QueryInput(unittest.TestCase):
    def test_typed_markers_are_not_counted_as_imputed(self):
        stdin = (
            "chr22\t100\tA\tC\t0.02\t0.50\tAF=0.02;R2=0.50;IMPUTED\n"
            "chr22\t200\tG\tT\t0.40\t0.90\tAF=0.40;R2=0.90;TYPED;IMPUTED\n"
            "chr22\t300\tC\tT\t0.10\t.\tAF=0.10;TYPED_ONLY\n"
        )
        rows, summary = run(["--query"], stdin)
        self.assertEqual([r[6] for r in rows], ["1", "0", "0"])
        self.assertEqual(summary["Total variants"], "2")
        self.assertEqual(summary["Imputed variants"], "1")
        self.assertEqual(summary["Genotyped variants"], "1")
        self.assertEqual(summary["Mean R2"], "0.700")


class InfoInput(unittest.TestCase):
    def test_frequency_and_genotyped_columns(self):
        text = (
            "SNP\tREF(0)\tALT(1)\tALT_Frq\tMAF\tRsq\tGenotyped\n"
            "chr22:100:A:C\tA\tC\t0.98\t0.02\t0.55\tImputed\n"
            "chr22:200:G:T\tG\tT\t0.40\t0.40\t0.99\tGenotyped\n"
            "chr22:300:C:T\tC\tT\t0.10\t0.10\t-\tTyped_Only\n"
        )
        with tempfile.TemporaryDirectory() as tmp:
            info = Path(tmp) / "x.info.gz"
            with gzip.open(info, "wt") as fh:
                fh.write(text)
            rows, summary = run(["--info", str(info)])
        self.assertEqual(rows[0], ["chr22", "100", "A", "C", "0.98", "0.55", "1"])
        self.assertEqual([r[6] for r in rows], ["1", "0", "0"])
        self.assertEqual(summary["Total variants"], "2")
        self.assertEqual(summary["Variants R2 >= 0.8"], "1 (50.0%)")


if __name__ == "__main__":
    unittest.main()
