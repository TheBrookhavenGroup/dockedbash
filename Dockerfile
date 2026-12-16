FROM ghcr.io/astral-sh/uv:latest AS uv
FROM node:24-bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bubblewrap ca-certificates curl emacs-gtk fonts-dejavu-core git less openssh-client \
        pre-commit procps python3 socat unzip \
    && rm -rf /var/lib/apt/lists/* \
    && ln -s /usr/bin/python3 /usr/local/bin/python

RUN set -eu; \
    case "$(dpkg --print-architecture)" in \
        amd64) aws_arch=x86_64 ;; \
        arm64) aws_arch=aarch64 ;; \
        *) echo "Unsupported AWS CLI architecture" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-${aws_arch}.zip" -o /tmp/aws.zip; \
    unzip -q /tmp/aws.zip -d /tmp; \
    /tmp/aws/install; \
    rm -rf /tmp/aws /tmp/aws.zip

RUN set -eu; \
    version=1.17.3; \
    arch="$(dpkg --print-architecture)"; \
    case "$arch" in \
        amd64) sha256=c020da3e2b9e6ab1484119034bfe4233aa2b1669fc10e2455edded020ccd0510 ;; \
        arm64) sha256=f776c79bfd8ab9c2ddef36a2a2c27b8b44f9cd0ab56f7e6ce1e39e5884a985db ;; \
        *) echo "Unsupported Terraform architecture" >&2; exit 1 ;; \
    esac; \
    curl -fsSL "https://releases.hashicorp.com/terraform/${version}/terraform_${version}_linux_${arch}.zip" -o /tmp/terraform.zip; \
    echo "$sha256  /tmp/terraform.zip" | sha256sum -c -; \
    unzip -q /tmp/terraform.zip terraform -d /usr/local/bin; \
    rm /tmp/terraform.zip

RUN npm install --global @openai/codex && npm cache clean --force && userdel node

COPY --from=uv /uv /uvx /usr/local/bin/
COPY entrypoint.sh /usr/local/bin/dockedbash-entrypoint
COPY browser-open /usr/local/bin/dockedbash-open
COPY bashrc /etc/dockedbash/bashrc
RUN ln -s dockedbash-open /usr/local/bin/xdg-open \
    && ln -s dockedbash-open /usr/local/bin/open

ENV BROWSER=/usr/local/bin/dockedbash-open
WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/dockedbash-entrypoint"]
CMD ["/bin/bash", "--rcfile", "/etc/dockedbash/bashrc", "-i"]
