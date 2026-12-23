FROM busybox:1.37
ARG VERSION
COPY . /app
RUN mv /app/checkout-$VERSION.sh /app/checkout.sh && rm -f /app/checkout-* /app/Dockerfile && echo "$VERSION" > /app/VERSION
CMD ["sh", "/app/start.sh"]
