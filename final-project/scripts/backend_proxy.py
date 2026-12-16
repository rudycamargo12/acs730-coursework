#!/usr/bin/env python3

import argparse
import asyncio
import logging

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(message)s"
)


async def relay(reader, writer):
    while True:
        data = await reader.read(65536)
        if not data:
            if writer.can_write_eof():
                writer.write_eof()
            break
        writer.write(data)
        await writer.drain()


async def handle_client(reader, writer, host, port):
    upstream_writer = None

    try:
        upstream_reader, upstream_writer = await asyncio.wait_for(
            asyncio.open_connection(host, port),
            timeout=5
        )

        await asyncio.wait_for(
            asyncio.gather(
                relay(reader, upstream_writer),
                relay(upstream_reader, writer)
            ),
            timeout=60
        )

    except (OSError, asyncio.TimeoutError) as error:
        logging.warning("Proxy connection error: %s", error)

    finally:
        writer.close()
        if upstream_writer:
            upstream_writer.close()


async def main(args):
    server = await asyncio.start_server(
        lambda reader, writer: handle_client(
            reader, writer, args.target_host, args.target_port
        ),
        args.listen_host,
        args.listen_port
    )

    logging.info(
        "Listening on %s:%s -> %s:%s",
        args.listen_host,
        args.listen_port,
        args.target_host,
        args.target_port
    )

    async with server:
        await server.serve_forever()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--listen-host", required=True)
    parser.add_argument("--listen-port", type=int, required=True)
    parser.add_argument("--target-host", required=True)
    parser.add_argument("--target-port", type=int, required=True)

    asyncio.run(main(parser.parse_args()))
