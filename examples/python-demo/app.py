# WEBSERVER/python-demo/app.py
# A folder with app.py is a Python site. Because this file contains "Flask(", it runs
# under gunicorn. Save a change and it restarts by itself within ~20 seconds.
from flask import Flask

app = Flask(__name__)


@app.route("/")
def home():
    return "<h1>Python (Flask) is working</h1><p>Edit app.py and reload.</p>"
