# Default container for AfriGen-D imputation-qc.
# Reuses the imputationserver2 base (which already ships bcftools + tabix +
# python3) so no extra image is needed in the cluster's image cache.
#
# We layer matplotlib + pandas + numpy on top -- these aren't in the base
# imputationserver2 image. Build with:
#   docker build -t ghcr.io/afrigen-d/imputation-qc:0.1.0 .

FROM quay.io/genepi/imputationserver2:v2.0.12

USER root

RUN pip3 install --no-cache-dir \
        pandas==2.2.* \
        matplotlib==3.9.* \
        numpy==2.0.*

WORKDIR /work
