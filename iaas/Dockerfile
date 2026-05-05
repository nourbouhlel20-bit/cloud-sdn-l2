FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Install minimal networking tools required by provisioning
RUN apt-get update \
 && apt-get install -y --no-install-recommends iproute2 util-linux ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Default command sleeps; provisioner will run the intended command
CMD ["sleep", "infinity"]
