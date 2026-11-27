# 5. Python apps

Install: `bash install.sh --python` (installs Python, pip, Flask and gunicorn).

A site folder with an **`app.py`** is a Python app. nginx listens on the site's port and
passes every request to your app, which runs on `127.0.0.1:<site port + 20000>`, reachable
only from the phone itself.

## Two kinds, detected automatically

* **Flask (or any WSGI app)**: if `app.py` contains `Flask(`, it runs as
  `gunicorn -w 2 app:app`, so `app.py` must define a variable called `app`.
  See `examples/python-demo`.
* **Anything else**: runs as `python3 app.py`. Your script must listen on the address in
  the `HOST` and `PORT` environment variables:

  ```python
  import os
  from http.server import HTTPServer, SimpleHTTPRequestHandler
  HTTPServer((os.environ["HOST"], int(os.environ["PORT"])), SimpleHTTPRequestHandler).serve_forever()
  ```

  FastAPI works this way too: `uvicorn.run(app, host=os.environ["HOST"], port=int(os.environ["PORT"]))`.

## Packages

Put a `requirements.txt` in the folder. It is installed with `pip` the first time and
again whenever the file changes. Packages are shared by all your Python sites.

Some packages need compiling and are slow or fail with pip on a phone. Termux ships many
of them ready-made; install those with `pkg` instead, for example:
`pkg install python-numpy python-pillow python-cryptography`.

## Editing

Save a change to any file in the folder and the app restarts within about 20 seconds.
Changes inside `private/`, `__pycache__/`, and `*.db`, `*.sqlite`, `*.log` files do
**not** restart it, so keep files your app writes there.

## When it doesn't start

```
webctl logs <site>
```

shows the app's own output (the Python error, usually). The most common causes:
a missing package (add it to `requirements.txt`), the app listening on a fixed port
instead of `PORT`, or a Flask app object not called `app`.

## Databases from Python

* SQLite: built in. Keep the database file in Termux's home, not in `WEBSERVER` (Android's
  shared storage has no file locking; see [traps](11-traps-and-troubleshooting.md)).
  For example `os.path.expanduser("~/data/mysite.sqlite")` (create `~/data` first).
* MariaDB: `pip install pymysql` and connect with
  `unix_socket="/data/data/com.termux/files/usr/var/run/mysqld.sock"`.

Next: [6. Node](06-node.md)
