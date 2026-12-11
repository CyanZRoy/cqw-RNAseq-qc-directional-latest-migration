FROM quay.io/biocontainers/samtools:1.3.1--2@sha256:645b7f8da98fdcb29c472707e5c3406fa75e0055a6822f0143e568cfe1edc482 AS samtools

# Keep SAMtools' libraries beside its executable without changing HISAT2's libraries.
RUN mkdir -p /samtools/bin /samtools/lib \
    && cp /usr/local/bin/samtools /samtools/bin/ \
    && cd /usr/local/lib \
    && cp -L libncursesw.so.5 libz.so.1 libcurl.so.4 libssl.so.1.0.0 libcrypto.so.1.0.0 /samtools/lib/

FROM quay.io/biocontainers/hisat2:2.1.0--py27h2d50403_2@sha256:26e25b617cb8f356a236e988e6e610f0f2bca0fc75d0c9e60d6b2183bb1417d6
COPY --from=samtools /samtools/ /opt/samtools/
ENV PATH="/opt/samtools/bin:${PATH}"
RUN hisat2 --version | grep -Eq ' version 2\.1\.0$' \
    && samtools --version | grep -qx 'samtools 1.3.1'
