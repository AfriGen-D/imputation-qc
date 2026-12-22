process EXTRACT_METRICS {

    label 'preprocessing'
    publishDir params.output, mode: 'copy', pattern: "metrics.tsv"
    publishDir params.output, mode: 'copy', pattern: "qc_summary.txt"

    input:
    tuple path(input_file), val(input_type)

    output:
    path("metrics.tsv"),     emit: metrics_tsv
    path("qc_summary.txt"),  emit: summary

    script:
    if (input_type == 'vcf')
        """
        set -o pipefail
        bcftools query \\
            -f '%CHROM\\t%POS\\t%REF\\t%ALT\\t%INFO/AF\\t%INFO/R2\\t%INFO\\n' \\
            "${input_file}" \\
            | extract_metrics.py --query
        cat qc_summary.txt
        """
    else
        """
        extract_metrics.py --info "${input_file}"
        cat qc_summary.txt
        """
}
