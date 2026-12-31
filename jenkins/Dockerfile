# Official Jenkins LTS image (Debian-based, includes Java 17 and git)
FROM jenkins/jenkins:lts-jdk17

USER root

# docker CLI (uses the mounted host socket), Maven for tests, unzip for the AWS CLI
RUN apt-get update \
 && apt-get install -y --no-install-recommends docker-cli maven unzip \
 && rm -rf /var/lib/apt/lists/*

# kubectl
RUN curl -fsSLo /usr/local/bin/kubectl \
      "https://dl.k8s.io/release/$(curl -fsSL https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl" \
 && chmod +x /usr/local/bin/kubectl

# helm
RUN curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# AWS CLI v2 (needed for the EKS target)
RUN curl -fsSL https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip -o /tmp/awscli.zip \
 && unzip -q /tmp/awscli.zip -d /tmp \
 && /tmp/aws/install \
 && rm -rf /tmp/aws /tmp/awscli.zip
