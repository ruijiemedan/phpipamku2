FROM php:8.2-apache

LABEL maintainer="phpipam-docker"
LABEL description="phpipam - IP Address Management"

# Install system dependencies
RUN apt-get update && apt-get install -y \
    libldap2-dev \
    libgmp-dev \
    libpcre3-dev \
    libsqlite3-dev \
    fping \
    iputils-ping \
    unzip \
    git \
    curl \
    libfreetype6-dev \
    libpng-dev \
    libjpeg-dev \
    libxml2-dev \
    libonig-dev \
    libzip-dev \
    && rm -rf /var/lib/apt/lists/*

# Install PHP extensions
RUN docker-php-ext-configure ldap --with-libdir=lib/x86_64-linux-gnu/ \
    && docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install \
        pdo \
        pdo_mysql \
        mysqli \
        ldap \
        gmp \
        gd \
        mbstring \
        xml \
        zip \
        pcntl \
        sockets

# Enable Apache modules
RUN a2enmod rewrite headers

# Install Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

# Set working directory
WORKDIR /var/www/html

# Copy source code
COPY . /var/www/html/

# Install PHP dependencies via Composer
RUN cd /var/www/html/functions && \
    composer install --no-dev --optimize-autoloader --no-interaction

# Setup config: use Docker config
RUN ln -sf /var/www/html/config.docker.php /var/www/html/config.php

# Set permissions
RUN chown -R www-data:www-data /var/www/html \
    && chmod -R 755 /var/www/html \
    && chmod -R 775 /var/www/html/app/admin/import-export/upload \
    && chmod -R 775 /var/www/html/app/subnets/import-subnet/uploads

# Apache virtual host config
COPY docker/apache-phpipam.conf /etc/apache2/sites-available/000-default.conf

# PHP config tuning
COPY docker/php-custom.ini /usr/local/etc/php/conf.d/phpipam.ini

# Entrypoint script
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 80

ENTRYPOINT ["/entrypoint.sh"]
CMD ["apache2-foreground"]
