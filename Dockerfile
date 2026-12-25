FROM php:8.3-apache
RUN docker-php-ext-install pdo_mysql
# Application code and the response delay (in seconds) used by the home page
COPY app/ /var/www/html/
COPY RESPONSE_DELAY /var/www/RESPONSE_DELAY
RUN chown -R root:www-data /var/www/html \
 && find /var/www/html -type d -exec chmod 755 {} + \
 && find /var/www/html -type f -exec chmod 644 {} + \
 && chmod 644 /var/www/RESPONSE_DELAY
EXPOSE 80
