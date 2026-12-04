############################
# Stage 1: Builder
############################
FROM alpine:3.24.4@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf AS builder

ARG APP_FILE_HASH
ARG APP_DL_PATH

SHELL ["/bin/ash", "-o", "pipefail", "-c"]

# Build dependencies (nur temporär)
RUN apk add --no-cache wget unzip ca-certificates

WORKDIR /tmp/selfoss

# Selfoss herunterladen + checksum prüfen
RUN wget -q ${APP_DL_PATH} -O selfoss.zip \
    && echo "${APP_FILE_HASH}  selfoss.zip" | sha256sum -c - \
    && unzip -q selfoss.zip -d . \
    && mv selfoss /selfoss \
    && rm -rf ./*

############################
# Stage 2: Runtime
############################
FROM alpine:3.24.4@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

############################
# Metadata
############################
LABEL maintainer="Daniel Wydler" \
      org.opencontainers.image.authors="Daniel Wydler" \
      org.opencontainers.image.description="Up-to-date Selfoss, a multipurpose RSS reader, live stream, mashup, aggregation web application." \
      org.opencontainers.image.documentation="https://github.com/wydler/selfoss-docker/blob/master/README.md" \
      org.opencontainers.image.source="https://github.com/wydler/selfoss-docker" \
      org.opencontainers.image.title="wydler/selfoss" \
      org.opencontainers.image.url="https://github.com/wydler/selfoss-docker"

############################
# Arguments & Environment
############################
ENV GID=991 \
    UID=991 \
    CRON_PERIOD=15m \
    UPLOAD_MAX_SIZE=25M \
    LOG_TO_STDOUT=false \
    MEMORY_LIMIT=128M \
    TIMEZONE=UTC \
    LOGROTATE_RETENTION=31

SHELL ["/bin/ash", "-o", "pipefail", "-c"]

############################
# Runtime dependencies
############################
# https://forums.docker.com/t/run-crond-as-non-root-user-on-alpine-linux/32644
# https://github.com/gliderlabs/docker-alpine/issues/381
# https://github.com/inter169/systs/blob/master/alpine/crond/README.md
RUN apk add --no-cache \
        logrotate \
        busybox-suid \
        libcap \
        ca-certificates \
        s6 \
        su-exec \
        nginx \
        php84 \
        php84-fpm \
        php84-gd \
        php84-curl \
        php84-mbstring \
        php84-tidy \
        php84-session \
        php84-xml \
        php84-simplexml \
        php84-xmlwriter \
        php84-dom \
        php84-pecl-imagick \
        php84-pdo_mysql \
        php84-pdo_pgsql \
        php84-pdo_sqlite \
        php84-iconv \
        php84-tokenizer \
        php84-xmlreader \
        php84-ctype

############################
# Selfoss kopieren
############################
COPY --from=builder /selfoss /selfoss
RUN mkdir -p /selfoss/data

############################
# Security adjustments
############################
RUN setcap cap_setgid=ep /bin/busybox \
    && rm -rf /etc/logrotate.d/* \
    && rm -f /etc/crontabs/root

############################
# RootFS & Permissions
############################
COPY rootfs /
RUN chmod +x /usr/local/bin/run.sh /services/*/run /services/.s6-svscan/*

############################
# Runtime
############################
VOLUME /selfoss/data
EXPOSE 8888

############################
# Entrypoint
############################
ENTRYPOINT ["/usr/local/bin/run.sh"]