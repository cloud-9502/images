#!/bin/sh
set -e
echo "hello from ghcr.io/cloud-9502/hello"
echo "arch: $(uname -m)"
echo "time: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
