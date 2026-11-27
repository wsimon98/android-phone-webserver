// WEBSERVER/node-demo/server.js
// A folder with package.json is a Node site. It is copied into Termux's home and started
// with `npm start`. It MUST listen on process.env.PORT.
const http = require("http");
const port = Number(process.env.PORT) || 3000;
const host = process.env.HOST || "127.0.0.1";

http.createServer((req, res) => {
  res.writeHead(200, { "Content-Type": "text/html; charset=utf-8" });
  res.end(`<h1>Node ${process.version} is working</h1><p>You asked for ${req.url}</p>`);
}).listen(port, host, () => console.log(`listening on ${host}:${port}`));
