FROM busybox:1.37
ARG VERSION
ENV SHOP_VERSION=$VERSION
COPY --chmod=755 shop.sh /app/shop.sh
WORKDIR /app
CMD ["/app/shop.sh"]
