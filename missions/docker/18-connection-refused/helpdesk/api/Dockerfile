FROM busybox:1.37
ENV HOST=127.0.0.1 PORT=3000
COPY --chmod=755 start.sh /start.sh
COPY srv /srv
EXPOSE 3000
CMD ["/start.sh"]
