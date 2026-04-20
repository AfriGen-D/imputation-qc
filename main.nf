#!/usr/bin/env nextflow

nextflow.enable.dsl = 2

include { IMPUTATION_QC } from './workflows/imputation_qc'

workflow {
    if (!params.vcf && !params.info_file) {
        exit 1, "Provide either --vcf <file.vcf.gz> (with INFO/R2) or --info_file <file.info.gz>"
    }
    if (params.vcf && !file(params.vcf).exists()) {
        exit 1, "VCF not found: ${params.vcf}"
    }
    if (params.info_file && !file(params.info_file).exists()) {
        exit 1, "Info file not found: ${params.info_file}"
    }

    println "============================================="
    println "  AfriGen-D Imputation QC v${workflow.manifest.version}"
    println "  vcf:           ${params.vcf ?: '(not provided -- using info_file)'}"
    println "  info_file:     ${params.info_file ?: '(not provided -- extracting from VCF)'}"
    println "  r2_thresholds: ${params.r2_thresholds}"
    println "  maf_bins:      ${params.maf_bins}"
    println "  output:        ${params.output}"
    println "============================================="

    IMPUTATION_QC()
}

workflow.onComplete {
    if (workflow.success) {
        println "::message:: Imputation QC completed. Results in ${params.output}"
    } else {
        def err = workflow.errorReport ?: 'Unknown error'
        println "::error:: Imputation QC failed: ${err}"
    }
}
