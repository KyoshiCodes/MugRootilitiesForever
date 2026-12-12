"""MRF Music serves three static assets to a browser on this computer."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import webbrowser

HOST = ('127.0.0.1', 18746)
FILES = {'/': ('index.html', 'text/html'), '/player.js': ('player.js', 'text/javascript'),
         '/style.css': ('style.css', 'text/css')}


class Player(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.headers.get('Host') != '%s:%s' % HOST or self.path not in FILES:
            return self.send_error(404)
        name, mime = FILES[self.path]
        data = Path(__file__).with_name(name).read_bytes()
        self.send_response(200)
        self.send_header('Content-Type', mime + '; charset=utf-8')
        self.send_header('Content-Length', str(len(data)))
        self.send_header('Content-Security-Policy', "default-src 'self'; frame-src https://www.youtube-nocookie.com; frame-ancestors 'none'; base-uri 'none'; form-action 'none'")
        self.send_header('Referrer-Policy', 'strict-origin-when-cross-origin')
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(data)


if __name__ == '__main__':
    with ThreadingHTTPServer(HOST, Player) as server:
        url = "http://%s:%s/" % HOST
        print("MRF Music at", url, " | Close the browser tab to stop playback. Ctrl+C stops this server.")
        webbrowser.open(url)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
