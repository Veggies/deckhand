FROM busybox:1.37
COPY --chmod=755 . /app
COPY --chmod=755 db-ready /bin/db-ready
CMD ["/app/start.sh"]
