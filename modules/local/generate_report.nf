process GENERATE_REPORT {

    label 'plotting'
    publishDir params.output, mode: 'copy', pattern: "imputation_qc_report.html"

    input:
    path(summary)
    path(r2_dist_plot)
    path(maf_plot)
    path(filtered_vcfs)

    output:
    path("imputation_qc_report.html"), emit: report

    script:
    def filtered_list = filtered_vcfs ? filtered_vcfs.join(',') : ''
    """
    generate_report.py \\
        --summary ${summary} \\
        --r2-plot ${r2_dist_plot} \\
        --maf-plot ${maf_plot} \\
        --filtered-vcfs '${filtered_list}' \\
        --project '${params.project}' \\
        --output imputation_qc_report.html
    """
}
