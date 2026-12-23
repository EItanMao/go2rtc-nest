# Nest doorbells for Frigate

A small container that turns two Google Nest doorbells into RTSP streams for
Frigate. It runs go2rtc 1.9.14 with a fix for its Nest code.

## Why the fix

In go2rtc 1.9.14, all Nest cameras on one Google login share one stream session:

- a stream is extended only once, so it drops after a few minutes
- two cameras on the same login end each other's streams
- a reconnect can end the stream it has just opened

`nest-fix.patch` gives every stream its own session, keeps extending it, and
lets it renew the Google login. The patch includes tests, which run in the build.

## Use

Add this service and network to the Frigate stack:

```yaml
networks:
  doorbells:
    internal: true

services:
  nest-doorbells:
    image: ghcr.io/eitanmao/go2rtc-nest:1.9.14-nest1
    container_name: nest-doorbells
    restart: unless-stopped
    read_only: true
    security_opt:
      - no-new-privileges:true
    environment:
      NEST_FRONT_DOOR: ${NEST_FRONT_DOOR:?set NEST_FRONT_DOOR}
      NEST_FRONT_GATE: ${NEST_FRONT_GATE:?set NEST_FRONT_GATE}
    networks:
      - default
      - doorbells
```

Then add `doorbells` to the networks of the `frigate` service, next to the ones
it has. The network is internal, so it carries only the streams and leaves
Frigate's default route alone. The `default` network gives this container its
way out to Google. Publish no ports: the streams have no password.

Set both variables in the stack's environment, never in this repository. Each is
a go2rtc Nest source:

```
nest:?client_id=...&client_secret=...&refresh_token=...&project_id=...&device_id=...&protocols=RTSP
```

Frigate's own go2rtc then reads the streams:

```yaml
go2rtc:
  streams:
    front_door:
      - rtsp://nest-doorbells:18554/front_door
    front_gate:
      - rtsp://nest-doorbells:18554/front_gate
```

The image is for amd64.

## Credits

- [go2rtc](https://github.com/AlexxIT/go2rtc) by Alexey Khit, MIT license (see `LICENSE`).
- The per-stream session and keep-alive are Ben Hamilton's work, from commit
  [269822f](https://github.com/bhamiltoncx/go2rtc/commit/269822f1d17995cddce53f5d2c7797657e06e0c9)
  of [bhamiltoncx/go2rtc](https://github.com/bhamiltoncx/go2rtc), ported to 1.9.14.
  The login renewal between cameras, the start and stop handling and the tests
  in `google_test.go` were added here.
