#!/usr/bin/env python3
"""Inline external weight buffers of a .tflite model into the flatbuffer.

Recent Ultralytics / LiteRT exports store large constant tensors *after* the
flatbuffer and reference them by `Buffer.offset/size`. TensorFlow Lite runtimes
up to at least 2.17 (the newest available for iOS via CocoaPods, used by
tflite_flutter) can't read that, and fail with "Input tensor N lacks data".

This rewrites the model so every buffer's bytes live inside `Buffer.data`
(16-byte aligned, like the official converter). The graph and weights are
unchanged. Any trailing data after the model (e.g. the Ultralytics metadata
zip with class names) is appended again unchanged.

Usage (needs: pip install ai-edge-litert numpy flatbuffers):
    python3 tools/tflite_inline_buffers.py IN.tflite OUT.tflite [--verify]

--verify runs both models with LiteRT on the same random input and checks
that the outputs are identical.
"""

import argparse
import sys

import flatbuffers
import numpy as np
from ai_edge_litert import schema_py_generated as schema

_ALIGNMENT = 16


def _pack_buffer_aligned(self, builder):
    """BufferT.Pack with 16-byte aligned data (the generated code aligns to 1)."""
    data = None
    if self.data is not None and len(self.data) > 0:
        arr = np.asarray(self.data, dtype=np.uint8)
        n = arr.size
        builder.StartVector(1, n, _ALIGNMENT)
        builder.head = builder.head - n
        builder.Bytes[builder.head:builder.head + n] = arr.tobytes()
        builder.vectorNumElems = n
        data = builder.EndVector()
    schema.BufferStart(builder)
    if data is not None:
        schema.BufferAddData(builder, data)
    if self.offset:
        schema.BufferAddOffset(builder, self.offset)
    if self.size:
        schema.BufferAddSize(builder, self.size)
    return schema.BufferEnd(builder)


def inline_buffers(src: bytes) -> tuple[bytes, int]:
    model = schema.ModelT.InitFromPackedBuf(bytearray(src), 0)
    inlined = 0
    trailing_start = 0
    for buf in model.buffers:
        if buf.offset and buf.offset > 1:
            end = buf.offset + buf.size
            if end > len(src):
                raise ValueError(f"buffer offset {buf.offset}+{buf.size} past end of file")
            buf.data = np.frombuffer(src, dtype=np.uint8, count=buf.size, offset=buf.offset)
            buf.offset = 0
            buf.size = 0
            inlined += 1
            trailing_start = max(trailing_start, end)

    schema.BufferT.Pack = _pack_buffer_aligned
    builder = flatbuffers.Builder(len(src) + 4096)
    builder.Finish(model.Pack(builder), file_identifier=b"TFL3")
    out = bytes(builder.Output())

    # Re-attach trailing data (Ultralytics metadata zip) if any
    zip_start = src.rfind(b"PK\x03\x04")
    if zip_start >= max(trailing_start, 1):
        out += src[zip_start:]
    return out, inlined


def external_buffer_count(data: bytes) -> int:
    model = schema.Model.GetRootAs(data, 0)
    count = 0
    for i in range(model.BuffersLength()):
        if model.Buffers(i).Offset() > 1:
            count += 1
    return count


def verify(path_a: str, path_b: str) -> None:
    from ai_edge_litert.interpreter import Interpreter

    outputs = []
    rng = np.random.default_rng(0)
    sample = None
    for path in (path_a, path_b):
        interp = Interpreter(model_path=path)
        interp.allocate_tensors()
        inp = interp.get_input_details()[0]
        if sample is None:
            sample = rng.random(inp["shape"], dtype=np.float32)
        interp.set_tensor(inp["index"], sample)
        interp.invoke()
        outputs.append(interp.get_tensor(interp.get_output_details()[0]["index"]).copy())
    diff = float(np.max(np.abs(outputs[0] - outputs[1])))
    print(f"verify: output shape {outputs[0].shape}, max |diff| = {diff}")
    if diff != 0.0:
        sys.exit("verify FAILED: outputs differ")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("src")
    parser.add_argument("dst")
    parser.add_argument("--verify", action="store_true")
    args = parser.parse_args()

    src = open(args.src, "rb").read()
    print(f"{args.src}: {len(src)} bytes, {external_buffer_count(src)} external buffers")
    out, inlined = inline_buffers(src)
    if inlined == 0:
        print("No external buffers — copying the model unchanged.")
        out = src
    with open(args.dst, "wb") as f:
        f.write(out)
    print(f"{args.dst}: {len(out)} bytes, inlined {inlined} buffers, "
          f"{external_buffer_count(out)} external buffers remain")
    if args.verify:
        verify(args.src, args.dst)


if __name__ == "__main__":
    main()
