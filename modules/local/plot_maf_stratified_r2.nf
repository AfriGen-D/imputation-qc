process PLOT_MAF_STRATIFIED_R2 {

    label 'plotting'
    container params.plot_container
    publishDir params.output, mode: 'copy', pattern: "maf_stratified_r2.png"
    publishDir params.output, mode: 'copy', pattern: "maf_stratified_r2.tsv"

    input:
    path(metrics_tsv)

    output:
    path("maf_stratified_r2.png"), emit: plot
    path("maf_stratified_r2.tsv"), emit: stats

    script:
    """
    plot_maf_stratified_r2.py \\
        --metrics ${metrics_tsv} \\
        --bins ${params.maf_bins} \\
        --output-plot maf_stratified_r2.png \\
        --output-stats maf_stratified_r2.tsv
    """
}
