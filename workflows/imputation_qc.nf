include { EXTRACT_METRICS         } from '../modules/local/extract_metrics'
include { PLOT_R2_DISTRIBUTION    } from '../modules/local/plot_r2_distribution'
include { PLOT_MAF_STRATIFIED_R2  } from '../modules/local/plot_maf_stratified_r2'
include { FILTER_BY_R2            } from '../modules/local/filter_by_r2'
include { GENERATE_REPORT         } from '../modules/local/generate_report'

workflow IMPUTATION_QC {

    // Input channel: prefer VCF (richer); fall back to .info.gz sidecar.
    if (params.vcf) {
        vcf_ch = Channel.fromPath(params.vcf, checkIfExists: true)
        metrics_in = vcf_ch.map { f -> [f, 'vcf'] }
    } else {
        info_ch = Channel.fromPath(params.info_file, checkIfExists: true)
        metrics_in = info_ch.map { f -> [f, 'info'] }
    }

    EXTRACT_METRICS(metrics_in)
    PLOT_R2_DISTRIBUTION(EXTRACT_METRICS.out.metrics_tsv)
    PLOT_MAF_STRATIFIED_R2(EXTRACT_METRICS.out.metrics_tsv)

    // Filtering only makes sense when we have the actual VCF
    if (params.vcf) {
        // A list from a config file, or a string such as '0.3,0.8' from the command line
        thresholds = params.r2_thresholds instanceof List
            ? params.r2_thresholds
            : params.r2_thresholds.toString().tokenize(', []').collect { it as BigDecimal }
        thresholds_ch = Channel.fromList(thresholds)
        FILTER_BY_R2(vcf_ch.combine(thresholds_ch))
        // Strip the threshold + tbi tuple components -- only emit VCF paths
        // (GENERATE_REPORT's `path(filtered_vcfs)` input rejects mixed types)
        filtered_ch = FILTER_BY_R2.out.filtered_vcf.map { it[1] }.collect()
    } else {
        filtered_ch = Channel.value([])
    }

    GENERATE_REPORT(
        EXTRACT_METRICS.out.summary,
        PLOT_R2_DISTRIBUTION.out.plot,
        PLOT_MAF_STRATIFIED_R2.out.plot,
        filtered_ch,
    )
}
