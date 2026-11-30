# apk-tools 2 signs/verifies v2 APKs, which apk-tools 3 also supports.
# Base/dependencies are not a frozen Alpine snapshot: see ci/README.md.
FROM alpine:3.22
RUN apk add --no-cache abuild apk-tools openssl python3
ENTRYPOINT ["/bin/sh", "/src/ci/sign-repository.sh"]
