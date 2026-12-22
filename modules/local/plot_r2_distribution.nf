process PLOT_R2_DISTRIBUTION {

    label 'plotting'
    container params.plot_container
    publishDir params.output, mode: 'copy', pattern: "r2_distribution.png"

    input:
    path(metrics_tsv)

    output:
    path("r2_distribution.png"), emit: plot

    script:
    """
    plot_r2_distribution.py \\
        --metrics ${metrics_tsv} \\
        --threshold ${params.r2_threshold_show} \\
        --output r2_distribution.png
    """
}
