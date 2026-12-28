# syntax=docker/dockerfile:1
# Ubuntu 24.04 is the current Ubuntu LTS recommended by DigitalOcean for
# Droplets. Update this tag during the regular image-rebuild process.
FROM ubuntu:24.04 AS builder

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV DEBIAN_FRONTEND=noninteractive \
    APP_HOME=/app \
    PATH="/opt/rakudo-pkg/bin:/app/.raku/bin:${PATH}"

# rakudo-pkg follows upstream Rakudo releases more closely than Ubuntu's
# archive. Its setup script installs a signed APT repository.
RUN apt-get update \
    && apt-get upgrade --yes \
    && apt-get install --yes --no-install-recommends \
       ca-certificates curl git zsh build-essential pkg-config \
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

WORKDIR ${APP_HOME}
COPY --chown=app:app . ${APP_HOME}

# The repository scripts intentionally install the broader DSL ecosystem.
# Install the local checkout last, so the image runs precisely this revision.
USER app
RUN /opt/rakudo-pkg/bin/install-zef \
    && zsh resources/zsh-nuke-and-install.sh \
    && zef install --/test . \
    && raku -Ilib -c bin/dsl-web-translation-service \
    && rm -rf ${APP_HOME}/.zef ${APP_HOME}/.cache/zef

# The runtime image has no compiler, headers, Git, Zsh, Zef download cache, or
# repository checkout. It receives only Rakudo, installed Raku modules, and the
# service executables from the builder stage.
FROM ubuntu:24.04 AS runtime

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV DEBIAN_FRONTEND=noninteractive \
    APP_HOME=/app \
    PATH="/opt/rakudo-pkg/bin:/app/.raku/bin:${PATH}"

# Cro's NativeCall bindings request the unversioned OpenSSL SONAME. The
# runtime package provides the versioned library; add only these tiny
# compatibility links instead of retaining the libssl-dev headers.
RUN apt-get update \
    && apt-get upgrade --yes \
    && apt-get install --yes --no-install-recommends \
       ca-certificates curl nginx libssl3 libzstd1 zlib1g \
    && rm -rf /var/lib/apt/lists/* \
    && ssl_library="$(ldconfig -p | awk '$1 == "libssl.so.3" { print $NF; exit }')" \
    && crypto_library="$(ldconfig -p | awk '$1 == "libcrypto.so.3" { print $NF; exit }')" \
    && test -n "${ssl_library}" \
    && test -n "${crypto_library}" \
    && ln -s "${ssl_library}" /usr/local/lib/libssl.so \
    && ln -s "${crypto_library}" /usr/local/lib/libcrypto.so \
    && ldconfig \
    && groupadd --system app \
    && useradd --system --gid app --home-dir ${APP_HOME} --create-home --shell /usr/sbin/nologin app

WORKDIR ${APP_HOME}
COPY --from=builder --chown=app:app /opt/rakudo-pkg /opt/rakudo-pkg
COPY --from=builder --chown=app:app ${APP_HOME}/.raku ${APP_HOME}/.raku
COPY --from=builder --chown=app:app ${APP_HOME}/bin ${APP_HOME}/bin
COPY DigitalOcean/nginx.conf /etc/nginx/nginx.conf
COPY DigitalOcean/entrypoint.sh /usr/local/bin/dsl-translators-entrypoint

RUN chmod 0555 /usr/local/bin/dsl-translators-entrypoint

USER app
EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=45s --retries=3 \
    CMD curl --fail --silent http://127.0.0.1:8080/is_ready || exit 1

ENTRYPOINT ["/usr/local/bin/dsl-translators-entrypoint"]
