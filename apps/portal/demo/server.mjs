import { createServer } from 'node:http';
import { readFile, mkdir } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import { existsSync } from 'node:fs';
import { extname, resolve, sep } from 'node:path';
import { latihan, dokumen } from './db.mjs';

const base = fileURLToPath(new URL('../', import.meta.url));
const prefix = '/bank-sampah/';
const mime = {
  '.html': 'text/html; charset=utf-8',
  '.mjs': 'text/javascript',
  '.js': 'text/javascript',
  '.css': 'text/css',
  '.json': 'application/json',
  '.svg': 'image/svg+xml',
  '.webp': 'image/webp',
  '.ttf': 'font/ttf',
  '.otf': 'font/otf',
  '.woff': 'font/woff',
  '.bin': 'application/octet-stream',
  '.woff2': 'font/woff2',
  '.wasm': 'application/wasm',
  '.png': 'image/png',
};
export async function serve({ port = 0, folder } = {}) {
  if (folder) await mkdir(folder, { recursive: true });
  const { db, rpc } = await latihan({ folder, lengkap: true });
  const server = createServer(async (req, res) => {
    const respond = (code, body, type = 'application/json') => {
      res.writeHead(code, {
        'Content-Type': type,
        'Cache-Control': 'no-store',
        'X-Content-Type-Options': 'nosniff',
        'Referrer-Policy': 'no-referrer',
        'Cross-Origin-Resource-Policy': 'same-origin',
        'X-Frame-Options': 'DENY',
      });
      res.end(type === 'application/json' && !Buffer.isBuffer(body) ? JSON.stringify(body) : body);
    };
    const local = '127.0.0.1:' + server.address().port;
    if (req.headers.host !== local || (req.headers.origin && req.headers.origin !== 'http://' + local))
      return respond(403, {});
    const path = new URL(req.url, 'http://' + local).pathname;
    if (path === '/' || path === '/bank-sampah' || path === prefix + 'layanan') {
      res.writeHead(302, { Location: prefix + 'layanan/' });
      return res.end();
    }
    if (!path.startsWith(prefix)) return respond(404, {});
    const route = path.slice(prefix.length);
    try {
      if (route === 'rpc') {
        if (req.method !== 'POST' || req.headers['content-type'] !== 'application/json')
          return respond(405, {});
        const chunks = [];
        let size = 0;
        for await (const part of req) {
          size += part.length;
          if (size > 200000) return respond(413, {});
          chunks.push(part);
        }
        const { who, name, args } = JSON.parse(Buffer.concat(chunks).toString());
        if (name === 'contoh_arsip' && who === 'rw') return respond(200, dokumen);
        return respond(200, await rpc(who, name, args));
      }
      if (route === 'config.json')
        return respond(200, {
          mode: 'demo',
          latihan: true,
          jenisArsip: dokumen.baris.map((b) => b.jenis),
        });
      if (route === 'layanan/exceljs.min.js')
        return respond(
          200,
          await readFile(resolve(base, 'node_modules/exceljs/dist/exceljs.min.js')),
          mime['.js'],
        );
      const file = route.endsWith('/') || !route ? route + 'index.html' : route;
      const source = /^(layanan\/|assets\/|index\.html$|portal\.css$|publik\.mjs$)/.test(file);
      const root = source ? base : resolve(base, 'target/rw/demo/bank-sampah');
      const full = resolve(root, file);
      if (!full.startsWith(resolve(root) + sep) || !mime[extname(file)] || file.includes('\\'))
        return respond(404, {});
      let content = await readFile(full);
      if (
        file === 'index.html' &&
        existsSync(resolve(base, 'target/rw/demo/bank-sampah/aplikasi/index.html'))
      )
        content = content
          .toString()
          .replace(
            '<!-- secondary-action -->',
            '<a class="button outline" href="aplikasi/">Buka aplikasi web</a>',
          );
      return respond(200, content, mime[extname(file)]);
    } catch (e) {
      if (e.code === 'ENOENT') return respond(404, { message: 'Berkas belum dibangun.' });
      const known = /^PT(400|403|404|409)$/.test(e.code);
      if (!known) console.error(e.message, e.where || '');
      respond(known ? Number(e.code.slice(2)) : 400, {
        message: known ? e.message : 'Periksa isian dan coba lagi.',
      });
    }
  });
  await new Promise((ok, fail) => server.once('error', fail).listen(port, '127.0.0.1', ok));
  return {
    url: 'http://127.0.0.1:' + server.address().port + prefix,
    close: async () => {
      server.close();
      await db.close();
    },
  };
}
if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const { url } = await serve({ port: 8211, folder: resolve(base, '.latihan/rw11') });
  console.log('Latihan lokal • ' + url + 'layanan/');
}
