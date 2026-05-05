FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Install Open vSwitch and networking tools
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
    openvswitch-switch \
    iproute2 \
    util-linux \
    ca-certificates \
 && rm -rf /var/lib/apt/lists/*

# Copy the init script (kept in the repo) and make it executable
COPY init_ovs.sh /usr/local/bin/init_ovs.sh
RUN chmod +x /usr/local/bin/init_ovs.sh

ENTRYPOINT ["/bin/bash", "/usr/local/bin/init_ovs.sh"]
