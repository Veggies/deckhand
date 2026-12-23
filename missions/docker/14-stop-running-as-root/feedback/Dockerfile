FROM busybox:1.37
RUN adduser -D -u 1000 app
COPY app /app
CMD ["sh", "/app/start.sh"]
