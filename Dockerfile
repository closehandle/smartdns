FROM alpine:latest
COPY 0001-feat-shuffle-DNS-answers-and-HTTPS-hints.patch /0001-feat-shuffle-DNS-answers-and-HTTPS-hints.patch

RUN apk add --no-cache openssl-libs-static linux-headers openssl-dev build-base zlib-dev zlib-static patch bash curl wget git

ADD smartdns-rules.sh smartdns-rules.sh
RUN bash smartdns-rules.sh && \
    mkdir /etc/smartdns && \
    mv -f ads.list /etc/smartdns/ads.list && \
    mv -f chinadns.list /etc/smartdns/chinadns.list && \
    mv -f otherdns.list /etc/smartdns/otherdns.list && \
    rm -f smartdns-rules.sh

RUN git clone https://github.com/pymumu/smartdns --single-branch smartdns && cd smartdns && \
    git checkout f37852620797f7a37544dedf677879f849f4ca2b && \
    patch -p1 < /0001-feat-shuffle-DNS-answers-and-HTTPS-hints.patch && \
    make -j$(nproc) STATIC=1 && \
    cd src && mv -f smartdns /usr/bin/smartdns && cd .. && \
    cd .. && rm -fr smartdns

FROM alpine:latest
COPY --from=0 /etc/smartdns/ads.list /etc/smartdns/ads.list
COPY --from=0 /etc/smartdns/chinadns.list /etc/smartdns/chinadns.list
COPY --from=0 /etc/smartdns/otherdns.list /etc/smartdns/otherdns.list
COPY --from=0 /usr/bin/smartdns /usr/bin/smartdns

ADD smartdns.conf /etc/smartdns/smartdns.conf
ADD docker-entrypoint.sh /usr/bin/docker-entrypoint.sh

RUN apk add --no-cache ca-certificates bash

FROM scratch
COPY --from=1 / /
ENTRYPOINT ["docker-entrypoint.sh"]
CMD []
