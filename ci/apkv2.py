#!/usr/bin/env python3
"""Strict APK v2 gzip-member reader; never extracts payload paths to disk."""
import io
import tarfile
import zlib
from pathlib import Path


def members(data):
    result = []
    while data:
        z = zlib.decompressobj(31)
        try:
            plain = z.decompress(data, 1024 * 1024 * 1024)
        except zlib.error as exc:
            raise ValueError("invalid gzip member") from exc
        if not z.eof or z.unconsumed_tail:
            raise ValueError('invalid or oversized gzip member')
        consumed = len(data) - len(z.unused_data)
        if consumed <= 0:
            raise ValueError('empty gzip member')
        result.append((data[:consumed], plain))
        data = z.unused_data
        if len(result) > 3:
            raise ValueError('expected APK v2, at most three gzip streams')
    return result


def read(path):
    streams = members(Path(path).read_bytes())
    if len(streams) == 3:
        with tarfile.open(fileobj=io.BytesIO(streams[0][1]), mode='r:') as t:
            names = t.getnames()
            if len(names) != 1 or not names[0].startswith('.SIGN.RSA.'):
                raise ValueError('unsupported APK signature')
        streams = streams[1:]
    if len(streams) != 2:
        raise ValueError('expected APK v2 control and data streams')
    with tarfile.open(fileobj=io.BytesIO(streams[0][1]), mode='r:') as t:
        f = t.getmember('.PKGINFO')
        if not f.isfile() or f.size > 1024 * 1024:
            raise ValueError('invalid PKGINFO')
        info = t.extractfile(f).read().decode()
    meta = {}
    for line in info.splitlines():
        if ' = ' in line:
            k, v = line.split(' = ', 1)
            if k in ('pkgname', 'pkgver', 'arch') and k in meta:
                raise ValueError('duplicate identity field')
            meta[k] = v
    if meta.get('arch') != 'armv7':
        raise ValueError('only armv7 packages may enter this repository')
    return meta, streams[0][0], streams[1][0]
