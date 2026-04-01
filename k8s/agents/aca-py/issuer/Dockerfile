FROM ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.3-lts

# ACA-Py Issuer Agent Dockerfile

USER root

# Install curl, nano (optional, helpful for debugging)
RUN apt-get update && apt-get install -y curl nano && apt-get clean

# Switch to aries user for pip installs
USER aries

# Install postgres support + BBS+ for W3C VC selective disclosure
RUN pip install aries-askar[postgres]
RUN pip install 'aries-cloudagent[bbs]' pyld aiohttp
RUN pip install "python-json-logger>=3.0.0"

# Switch back to root for file operations
USER root

# Working directory
WORKDIR /home/indy

# Create folder where issuer will temporarily write tails files before upload
RUN mkdir -p /home/indy/tails

# Copy startup script
COPY start.sh /home/indy/start.sh
RUN chmod +x /home/indy/start.sh

# Expose ACA-Py ports:
EXPOSE 8030 8031

CMD ["bash", "/home/indy/start.sh"]
