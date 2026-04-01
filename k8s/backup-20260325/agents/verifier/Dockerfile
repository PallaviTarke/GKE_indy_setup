# Updated Verifier Agent with BBS+ Support
FROM ghcr.io/openwallet-foundation/acapy-agent:py3.12-1.2-lts

# Install BBS+ signatures and additional dependencies
RUN pip install 'aries-cloudagent[bbs]' pyld aiohttp

# Copy genesis files (will be mounted at runtime via ConfigMap)
WORKDIR /home/indy

# Set default command (will be overridden by K8s deployment args)
CMD ["aca-py", "start", "--help"]
