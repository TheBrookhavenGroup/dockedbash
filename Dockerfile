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
