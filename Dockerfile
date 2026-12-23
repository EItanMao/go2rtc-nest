# go2rtc 1.9.14 with nest-fix.patch, serving only the two Nest doorbells.
FROM golang:1.27 AS build
WORKDIR /src
RUN git clone --quiet --depth 1 --branch v1.9.14 https://github.com/AlexxIT/go2rtc . \
 && test "$(git rev-parse HEAD)" = b5948cfb25404cc5cb37b166ecaa2dca20b11d4b
COPY nest-fix.patch /
RUN git apply /nest-fix.patch
RUN go test ./pkg/nest
RUN CGO_ENABLED=0 go build -trimpath -ldflags "-s -w" -o /go2rtc .

FROM alpine:3.22
COPY --from=build /go2rtc /usr/local/bin/go2rtc
COPY nest.yaml LICENSE /etc/nest-doorbells/
USER 65534:65534
ENTRYPOINT ["go2rtc", "-config", "/etc/nest-doorbells/nest.yaml"]
