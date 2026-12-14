FROM alpine:3.20

LABEL org.opencontainers.image.source="https://github.com/cloud-9502/images" \
      org.opencontainers.image.description="smoke test image for ghcr pipeline"

COPY hello.sh /usr/local/bin/hello
RUN chmod +x /usr/local/bin/hello

ENTRYPOINT ["/usr/local/bin/hello"]
