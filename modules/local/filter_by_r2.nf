process FILTER_BY_R2 {

    label 'preprocessing'
    tag "R2>=${threshold}"
    publishDir params.output, mode: 'copy', pattern: "*.r2*.vcf.gz*"

    input:
    tuple path(vcf), val(threshold)

    output:
    tuple val(threshold), path("*.r2*.vcf.gz"), path("*.r2*.vcf.gz.tbi"), emit: filtered_vcf

    script:
    // Slug like "r2gt03" / "r2gt08" so the filename is shell-safe + sortable
    def slug = "r2gt" + (threshold.toString().replace('.', ''))
    def base = vcf.getName().replaceAll(/\.vcf(\.gz)?$/, '')
    """
    bcftools view \\
        -e 'INFO/R2<${threshold}' \\
        -Oz -o ${base}.${slug}.vcf.gz \\
        ${vcf}
    bcftools index -t ${base}.${slug}.vcf.gz
    """
}
