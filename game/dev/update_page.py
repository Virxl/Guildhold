# A download page on this PC for dev/test_updater.gd: update_page.py <port> <folder of a release>. Under /bad every .apk has one changed byte.
import http.server,os,sys
port,root=int(sys.argv[1]),sys.argv[2]
class H(http.server.BaseHTTPRequestHandler):
    def do_GET(s):
        p=os.path.join(root,os.path.basename(s.path))
        if not os.path.isfile(p): s.send_error(404); return
        b=bytearray(open(p,'rb').read())
        if s.path.startswith('/bad') and p.endswith('.apk'): b[5000]^=1
        s.send_response(200); s.send_header('Content-Length',str(len(b))); s.end_headers(); s.wfile.write(b)
    def log_message(s,*a): pass
http.server.ThreadingHTTPServer(('127.0.0.1',port),H).serve_forever()
