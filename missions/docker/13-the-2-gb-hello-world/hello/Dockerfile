FROM build-tools:1.4
COPY page.txt /src/page.txt
RUN build-page /src/page.txt /www/index.html
COPY start.sh /start.sh
CMD ["sh", "/start.sh"]
