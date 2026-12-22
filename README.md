# imputation-qc

Post-imputation quality assessment as a Nextflow pipeline. Built to run as a service through FedImpute / WES — same form-driven UX as Genotype Imputation, no Jupyter notebook required.

## What it does

For an imputed VCF (`*.dose.vcf.gz` from Minimac4, with `INFO/R2`) it produces:

- **R² distribution histogram** with the standard 0.3 quality cutoff line
- **MAF-stratified R² boxplot** (singletons / rare / low-freq / common)
- **Filtered VCFs** at R² ≥ 0.3 and R² ≥ 0.8 (configurable)
- **One-page HTML report** with both plots inlined and a summary table

The report is the same HTML format users already see for `quality-control.html` in the imputation server output — feels like a native part of the platform.

## Inputs

| Param | Type | Required | Default |
|---|---|---|---|
| `--vcf` | path to `*.vcf.gz` with `INFO/R2` | one of `vcf`/`info_file` | — |
| `--info_file` | path to legacy `*.info.gz` sidecar | one of `vcf`/`info_file` | — |
| `--r2_thresholds` | list of cutoffs (one filtered VCF each) | no | `[0.3, 0.8]` |
| `--maf_bins` | comma-separated MAF break points | no | `0.001,0.01,0.05` |
| `--output` | output directory | no | `./results` |

Either `--vcf` or `--info_file` is required. With `--info_file` you get plots + summary but no filtered VCFs (we don't have the genotypes to filter).

## Run

### Locally (with Docker)

```bash
nextflow run AfriGen-D/imputation-qc \
    --vcf chr22.dose.vcf.gz \
    --output qc-out \
    -profile docker
```

### On the AfriGen-D cluster (k8s)

```bash
nextflow run AfriGen-D/imputation-qc \
    --vcf /mnt/impute-storage/.../chr22.dose.vcf.gz \
    --output /mnt/impute-storage/workspace/wes-data/output/<run-id> \
    -profile k8s
```

### Unit tests

```bash
python3 -m unittest discover -s tests
```

### Smoke test

```bash
nextflow run main.nf -profile test,docker
```

## Output

```
results/
├── metrics.tsv                    # CHROM/POS/REF/ALT/AF/R2/IMPUTED (1 = not genotyped)
├── qc_summary.txt                 # mean R², counts at each cutoff
├── r2_distribution.png            # histogram + 0.3 cutoff line
├── maf_stratified_r2.png          # boxplot per MAF bin
├── maf_stratified_r2.tsv          # n / median / mean / std per bin
├── chr22.dose.r2gt03.vcf.gz       # filtered: R² ≥ 0.3
├── chr22.dose.r2gt03.vcf.gz.tbi
├── chr22.dose.r2gt08.vcf.gz       # filtered: R² ≥ 0.8
├── chr22.dose.r2gt08.vcf.gz.tbi
└── imputation_qc_report.html      # one-page interactive report
```

## Container

The default container is the imputation server's own image (`quay.io/genepi/imputationserver2:v2.0.12`) so the cluster image cache is reused. The pipeline only needs `bcftools`, `tabix`, and `python3 + pandas + matplotlib + numpy` — see `Dockerfile` for the slim layered image.

## Stages (for service-side display)

```
EXTRACT_METRICS → PLOT_R2_DISTRIBUTION ┐
               → PLOT_MAF_STRATIFIED_R2 ├→ GENERATE_REPORT
               → FILTER_BY_R2 (×N)      ┘
```

Stage labels for the FedImpute pipeline_steps display are in `workflow.yaml`.

## Tutorial / hands-on companion

For workshop and teaching use, a Jupyter notebook walks through the same R² distribution analysis step-by-step:

```
notebooks/plot_r2_distribution.ipynb
```

Same data, same output figure, same defaults — but executed cell-by-cell so students can see exactly what's happening. Use the pipeline for production runs; use the notebook for learning.

## License

MIT (placeholder — match the parent AfriGen-D org policy).
