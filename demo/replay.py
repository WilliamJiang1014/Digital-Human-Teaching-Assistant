"""Portfolio demo. Run from the project root with python3 demo/replay.py."""
import json
import socket
import sys
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.request import Request, build_opener, ProxyHandler

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "speech"))
from text_processor import TextProcessor

CHUNKS = ("会议在贵州", "遵义举行。时间是", "一九三五年一月。")
EXPECTED = ["会议在贵州遵义举行。", "时间是一九三五年一月。"]


def sentences(chunks):
    """Illustrate the sentence handoff using scripted Chinese model output."""
    pending = ""
    for chunk in chunks:
        pending += chunk
        while "。" in pending:
            part, pending = pending.split("。", 1)
            if part.strip():
                yield part.strip() + "。"
    if pending.strip():
        yield pending.strip()


class ExampleAPI(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        if self.path != "/":
            return self.send_error(404)
        self.reply({"status": "ok"})

    def reply(self, obj):
        data = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_POST(self):
        if self.path not in ("/api/text", "/api/query"):
            return self.send_error(404)
        try:
            size = int(self.headers.get("Content-Length", "0"))
            if not 0 < size <= 8192:
                raise ValueError
            question = json.loads(self.rfile.read(size))["question"]
            if not isinstance(question, str) or not question.strip():
                raise ValueError
        except (KeyError, TypeError, ValueError):
            return self.send_error(400)
        if self.path == "/api/query" and self.server.sink:
            with socket.create_connection(self.server.sink, timeout=3) as conn:
                for line in sentences(CHUNKS):
                    conn.sendall((line + "\n").encode())
        self.reply({"status": "success", "answer": "[Mock] " + "".join(CHUNKS)})


def replay():
    parser = TextProcessor()
    pieces = ("请问", "遵义会议何时在哪里举行？")
    assert parser.add_text(pieces[0]) == []
    print("1  Buffered a fragment:", pieces[0])
    question, = parser.add_text(pieces[1])
    print("2  Ready for the API:", question)
    http = build_opener(ProxyHandler({}))
    with socket.create_server(("127.0.0.1", 0)) as sink, HTTPServer(("127.0.0.1", 0), ExampleAPI) as api:
        sink.settimeout(3)
        api.sink = sink.getsockname()
        thread = threading.Thread(target=api.serve_forever, daemon=True)
        thread.start()
        try:
            for path in ("/api/text", "/api/query"):
                request = Request("http://127.0.0.1:%d%s" % (api.server_port, path),
                                  json.dumps({"question": question}).encode(),
                                  {"Content-Type": "application/json"})
                with http.open(request, timeout=4) as response:
                    result = json.load(response)
                    assert result["answer"] == "[Mock] " + "".join(EXPECTED)
                print("   POST", path, result["status"])
            with sink.accept()[0] as client:
                client.settimeout(3)
                with client.makefile("r", encoding="utf-8") as stream:
                    records = [line.rstrip("\n") for line in stream]
                assert records == EXPECTED
                for i, text in enumerate(records, 1):
                    print("3  Mock renderer input", i, text)
        finally:
            api.shutdown()
            thread.join()
    print("PASS: original input buffer + mock HTTP and TCP handoff")


if __name__ == "__main__":
    if sys.argv[1:] == ["--serve"]:
        with HTTPServer(("127.0.0.1", 8300), ExampleAPI) as api:
            api.sink = None
            print("Local fixture on 127.0.0.1:8300. Fixed answer, no video. Ctrl+C to stop.")
            api.serve_forever()
    elif len(sys.argv) == 1:
        replay()
    else:
        raise SystemExit("Usage: python3 demo/replay.py [--serve]")
