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
    """
    if [[ "${input_type}" == "vcf" ]]; then
        # Pull CHROM, POS, REF, ALT, AF, R2, IMPUTED flag from Minimac4 VCF.
        # IMPUTED=1 means imputed (not directly typed in input).
        echo -e "CHROM\\tPOS\\tREF\\tALT\\tAF\\tR2\\tIMPUTED" > metrics.tsv
        bcftools query \\
            -f '%CHROM\\t%POS\\t%REF\\t%ALT\\t%INFO/AF\\t%INFO/R2\\t%INFO/IMPUTED\\n' \\
            "${input_file}" \\
            | awk 'BEGIN{OFS="\\t"} {imp=(\$7=="1"||\$7=="."); print \$1,\$2,\$3,\$4,\$5,\$6,(imp?1:0)}' \\
            >> metrics.tsv
    else
        # info.gz sidecar (Michigan/Minimac legacy format).
        # Header columns vary; compute positions of MAF and Rsq dynamically.
        zcat "${input_file}" | awk -F'\\t' '
            NR==1 {
                for(i=1;i<=NF;i++){h[\$i]=i}
                if(!("Rsq" in h)){print "ERROR: Rsq column not found in info file" > "/dev/stderr"; exit 2}
                print "CHROM\\tPOS\\tREF\\tALT\\tAF\\tR2\\tIMPUTED"
                next
            }
            NR>1 {
                # SNP id like chr22:16050075:A:C
                split(\$h["SNP"], s, ":")
                chrom = (length(s)>=2) ? s[1] : "."
                pos   = (length(s)>=2) ? s[2] : "."
                ref   = (length(s)>=4) ? s[3] : (\$h["REF(0)"] ? \$h["REF(0)"] : ".")
                alt   = (length(s)>=4) ? s[4] : (\$h["ALT(1)"] ? \$h["ALT(1)"] : ".")
                af    = (\$h["MAF"]) ? \$h[\$h["MAF"]] : "."
                r2    = \$h["Rsq"]
                imp   = (\$h["Genotyped"] && \$h[\$h["Genotyped"]]=="Genotyped") ? 0 : 1
                print chrom"\\t"pos"\\t"ref"\\t"alt"\\t"af"\\t"r2"\\t"imp
            }
        ' > metrics.tsv
    fi

    # Summary (used by the report process; same key:value format as
    # imputationserver2 qc_report.txt, so the same parser lights up).
    awk -F'\\t' 'NR>1 && \$6 != "." && \$6+0 == \$6 {
        n++
        sum_r2 += \$6
        if (\$6 >= 0.3) p3++
        if (\$6 >= 0.8) p8++
        if (\$7 == "1") {imp++} else {typed++}
    } END {
        printf "Total variants: %d\\n", n
        printf "Imputed variants: %d\\n", imp+0
        printf "Genotyped variants: %d\\n", typed+0
        printf "Mean R2: %.3f\\n", (n>0 ? sum_r2/n : 0)
        printf "Variants R2 >= 0.3: %d (%.1f%%)\\n", p3+0, (n>0 ? p3*100/n : 0)
        printf "Variants R2 >= 0.8: %d (%.1f%%)\\n", p8+0, (n>0 ? p8*100/n : 0)
    }' metrics.tsv > qc_summary.txt

    cat qc_summary.txt
    """
}
