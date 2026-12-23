FROM busybox:1.37
ARG VERSION
ENV VERSION=$VERSION
COPY start.sh /guestbook/
COPY index.cgi /guestbook/www/cgi-bin/
CMD ["sh", "/guestbook/start.sh"]
