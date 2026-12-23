FROM bash:5.3
COPY deckhand-ready /usr/local/bin/
CMD ["sh", "-c", "sleep 2; touch /tmp/up; trap exit TERM; while :; do sleep 1; done"]
