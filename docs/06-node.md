# 6. Node apps

Install: `bash install.sh --node` (installs the LTS version of Node.js and npm).

A site folder with a **`package.json`** is a Node app.

## How it runs

1. The folder is copied to `~/apps/<site>` inside Termux. This is necessary: `npm install`
   creates symlinks, and Android's shared storage (where `WEBSERVER` is) does not support
   symlinks. Edit your files in `WEBSERVER` as usual; the copy is updated automatically.
2. `npm install --omit=dev` runs there the first time and whenever `package.json` or
   `package-lock.json` changes.
3. It starts with `npm start` if `package.json` has a `start` script, otherwise
   `node server.js` (or `index.js`, or `app.js`).
4. Your app **must** listen on `process.env.PORT` (and preferably `process.env.HOST`,
   which is `127.0.0.1`). nginx passes the site's public port through to it, websockets
   included.

```js
const express = require("express");
const app = express();
app.get("/", (req, res) => res.send("hello"));
app.listen(process.env.PORT, process.env.HOST);
```

See `examples/node-demo` for a version with no dependencies.

Environment: `PORT`, `HOST=127.0.0.1`, `NODE_ENV=production`, and `SITE_PRIVATE`
(the path of the site's `private/` folder, which is **not** copied to `~/apps`).

## Editing

Save a change and the app restarts within about 20 seconds. Changes in `node_modules/`,
`.git/`, `private/`, and `*.db`, `*.sqlite`, `*.log` files don't restart it.

## Things that differ from a PC

* Don't put `node_modules` in the `WEBSERVER` folder yourself; it is ignored and only
  slows down copying. If you copied a project from a PC, delete its `node_modules`.
* Packages with native code (`sharp`, `bcrypt`, `sqlite3`, ...) compile during
  `npm install`. Install the build tools once: `pkg install build-essential python`.
  Some still fail on Android; then use a pure-JavaScript alternative, for example
  `bcryptjs` instead of `bcrypt`, or `sql.js` instead of `sqlite3`.
* Front-end build steps (React, Vue, Vite, ...): build on your PC and drop the built
  `dist/` folder into `WEBSERVER` as a plain site. That is faster and far more reliable
  than building on the phone.

## When it doesn't start

`webctl logs <site>` shows npm's and your app's output.

Next: [7. Cloudflare tunnel](07-cloudflare-tunnel.md)
