FROM busybox:1.37
COPY --chmod=755 server.sh /app/
COPY --chmod=755 www /app/www
WORKDIR /app
CMD ["/app/server.sh"]
