# syntax=docker/dockerfile:1
# Ubuntu 24.04 is the current Ubuntu LTS recommended by DigitalOcean for
# Droplets. Update this tag during the regular image-rebuild process.
FROM ubuntu:24.04

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV DEBIAN_FRONTEND=noninteractive \
    APP_HOME=/app

# rakudo-pkg follows upstream Rakudo releases more closely than Ubuntu's
# archive. Its setup script installs a signed APT repository.
RUN apt-get update \
    && apt-get upgrade --yes \
    && apt-get install --yes --no-install-recommends \
       ca-certificates curl git nginx zsh build-essential pkg-config \
       libssl-dev libz-dev \
    && curl --fail --show-error --silent --location \
       https://dl.cloudsmith.io/public/nxadm-pkgs/rakudo-pkg/setup.deb.sh \
       -o /tmp/rakudo-pkg-setup.sh \
    && bash /tmp/rakudo-pkg-setup.sh \
    && rm /tmp/rakudo-pkg-setup.sh \
    && apt-get update \
    && apt-get install --yes --no-install-recommends rakudo-pkg \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd --system app \
    && useradd --system --gid app --home-dir ${APP_HOME} --create-home --shell /usr/sbin/nologin app

# rakudo-pkg keeps the runtime under /opt and installs zef per user. Keeping
# zef and all Raku modules in the final application's home avoids root-owned
# modules that the non-root runtime process cannot load.
ENV PATH="/opt/rakudo-pkg/bin:/app/.raku/bin:${PATH}"

WORKDIR ${APP_HOME}
COPY --chown=app:app . ${APP_HOME}

# The repository scripts intentionally install the broader DSL ecosystem.
# Install the local checkout last, so the image runs precisely this revision.
USER app
RUN /opt/rakudo-pkg/bin/install-zef \
    && zsh resources/zsh-nuke-and-install.sh \
    && zsh resources/zsh-uninstall-and-reinstall-main-dsls.sh \
    && zsh resources/zsh-extra-install.sh \
    && zef install --/test . \
    && raku -Ilib -c bin/dsl-web-translation-service

USER root
COPY DigitalOcean/nginx.conf /etc/nginx/nginx.conf
COPY DigitalOcean/entrypoint.sh /usr/local/bin/dsl-translators-entrypoint

# A container does not need SSH or a login-capable root user. NGINX listens
# on an unprivileged port and the Raku service is reachable only on loopback.
RUN chmod 0555 /usr/local/bin/dsl-translators-entrypoint

USER app
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=45s --retries=3 \
    CMD curl --fail --silent http://127.0.0.1:8080/is_ready || exit 1

ENTRYPOINT ["/usr/local/bin/dsl-translators-entrypoint"]
