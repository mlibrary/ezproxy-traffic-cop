FROM php:8.5-apache@sha256:0110f2cd5f4d58417afc7340b22c4ddcce54e970b87c03a6c77259b07b47c325 AS base

RUN apt-get update \
 && apt-get upgrade -y \
 && apt-get install -y libapache2-mod-auth-openidc libldap-dev gettext-base\
 && apt-get autoremove -y \
 && apt-get clean \
 && (apt-get distclean || rm -rf /var/cache/apt/archives /var/lib/apt/lists/*) \
 && mkdir -p \
      /var/cache/apache2/mod_auth_openidc/oidc-sessions \
      /var/www/empty  \
      /var/www/config \
 && chown www-data:www-data \
      /var/cache/apache2/mod_auth_openidc/oidc-sessions \
 && a2enmod rewrite \
 && a2enmod remoteip \
 && docker-php-ext-install ldap \
 && echo "session.upload_progress.enabled = 0" \
      > /usr/local/etc/php/conf.d/99-upload-progress.ini

COPY apache/000-default.conf.initial /etc/apache2/sites-available/000-default.conf.initial
COPY apache/auth_openidc.conf /etc/apache2/conf-available/auth_openidc.conf
COPY apache/ports.conf /etc/apache2/ports.conf
COPY apache/001-server-status.conf /etc/apache2/sites-enabled/001-server-status.conf
COPY apache/002-server-remoteip.conf /etc/apache2/sites-enabled/002-server-remoteip.conf
COPY apache/upload_filesize.ini /usr/local/etc/php/conf.d/upload_filesize.ini

COPY src/html /var/www/html
COPY src/lib /var/www/lib
COPY src/receiver /var/www/receiver

RUN  php \
      -d phar.readonly=0 \
      ../lib/transmission/phar_builder.php \
      /usr/local/bin/sender

COPY bin/docker-envsubst-entrypoint /usr/local/bin/docker-envsubst-entrypoint
COPY bin/generate-transmission-keys /usr/local/bin/generate-transmission-keys

ENTRYPOINT ["docker-envsubst-entrypoint"]
CMD ["apache2-foreground"]
