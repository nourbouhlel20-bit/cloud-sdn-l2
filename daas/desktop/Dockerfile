FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y --no-install-recommends xfce4 xfce4-goodies xrdp dbus-x11 x11-xserver-utils procps && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Create a user for RDP sessions
RUN useradd -m -s /bin/bash guac && echo 'guac:guacpass' | chpasswd

# Ensure XFCE starts on session
RUN printf '%s\n' 'startxfce4' > /home/guac/.xsession && chown guac:guac /home/guac/.xsession

COPY start.sh /usr/local/bin/start.sh
RUN chmod +x /usr/local/bin/start.sh

EXPOSE 3389

CMD ["/usr/local/bin/start.sh"]
