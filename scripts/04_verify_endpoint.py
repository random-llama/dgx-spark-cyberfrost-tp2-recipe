#!/usr/bin/env python3
"""Quick verification script for Cyber-Frost-35B TP=2 on port :8000."""
import base64, json, struct, sys, time, urllib.request, zlib

BASE_URL = sys.argv[1] if len(sys.argv) > 1 else "http://127.0.0.1:8000/v1"


def get_json(path: str) -> dict:
    with urllib.request.urlopen(f"{BASE_URL}{path}", timeout=15) as r:
        return json.loads(r.read().decode("utf-8"))


def post_chat(payload: dict) -> tuple[dict, float]:
    req = urllib.request.Request(
        f"{BASE_URL}/chat/completions",
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    t0 = time.monotonic()
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.loads(r.read().decode("utf-8")), time.monotonic() - t0


def make_red_png() -> str:
    w, h = 64, 64
    raw = b"".join(b"\x00" + b"\xff\x00\x00" * w for _ in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)
    png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", ihdr) + chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
    return base64.b64encode(png).decode("ascii")


def main() -> None:
    models = get_json("/models")
    row = models["data"][0]
    model_id = row["id"]
    ctx = row.get("context_length") or row.get("max_model_len")
    print(f"Model: {model_id} | Context: {ctx}")

    d1, dt1 = post_chat({
        "model": model_id,
        "messages": [{"role": "user", "content": "Reply with exactly the single word READY."}],
        "max_tokens": 16,
        "temperature": 0,
        "chat_template_kwargs": {"enable_thinking": False},
    })
    c1 = d1["choices"][0]["message"]["content"].strip()
    print(f"Text check ({dt1:.2f}s): {c1!r}")
    assert "READY" in c1.upper()

    d2, dt2 = post_chat({
        "model": model_id,
        "messages": [{
            "role": "user",
            "content": [
                {"type": "text", "text": "What solid color is this image? Reply in one word."},
                {"type": "image_url", "image_url": {"url": f"data:image/png;base64,{make_red_png()}"}},
            ],
        }],
        "max_tokens": 32,
        "temperature": 0,
        "chat_template_kwargs": {"enable_thinking": False},
    })
    c2 = d2["choices"][0]["message"]["content"].strip()
    print(f"Vision check ({dt2:.2f}s): {c2!r}")
    assert "red" in c2.lower()
    print("ALL VERIFICATION CHECKS PASS.")


if __name__ == "__main__":
    main()
