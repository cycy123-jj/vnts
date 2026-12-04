FROM rust:1.85.1-bookworm AS build
WORKDIR /src
COPY . .
RUN cargo build --locked --release --bin vnts

FROM debian:bookworm-slim
RUN groupadd -g 10001 vnts && useradd -u 10001 -g vnts -M -s /usr/sbin/nologin vnts \
    && install -d -o vnts -g vnts -m 0700 /opt/vnts /opt/vnts/key /opt/vnts/log
WORKDIR /opt/vnts
COPY --from=build /src/target/release/vnts /opt/vnts/vnts
COPY entrypoint.sh /opt/vnts/entrypoint.sh
COPY fly-log4rs.yaml /opt/vnts/log/log4rs.yaml
RUN chmod 0755 /opt/vnts/entrypoint.sh /opt/vnts/vnts
USER 10001:10001
EXPOSE 29872/tcp 29872/udp
ENTRYPOINT ["/opt/vnts/entrypoint.sh"]
