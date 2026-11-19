import 'dotenv/config';
import net from 'node:net';
import tls from 'node:tls';

const url = new URL(process.env.DATABASE_URL);
const host = url.hostname;
const port = Number(url.port || 5432);

const socket = net.connect({ host, port });
socket.setTimeout(10000);

socket.once('connect', () => {
  const request = Buffer.alloc(8);
  request.writeInt32BE(8, 0);
  request.writeInt32BE(80877103, 4);
  socket.write(request);
});

socket.once('data', (response) => {
  if (response.toString() !== 'S') {
    console.log('May chu khong chap nhan SSLRequest:', response.toString());
    socket.destroy();
    return;
  }

  const secure = tls.connect({
    socket,
    servername: host,
    rejectUnauthorized: false
  });

  secure.once('secureConnect', () => {
    console.log('TLS authorized:', secure.authorized);
    console.log('TLS error:', secure.authorizationError);

    let cert = secure.getPeerCertificate(true);
    let level = 0;
    const fingerprints = new Set();

    while (cert?.subject && level < 10) {
      if (fingerprints.has(cert.fingerprint256)) break;
      fingerprints.add(cert.fingerprint256);

      console.log(`\nCHUNG CHI ${level + 1}`);
      console.log('Subject:', cert.subject);
      console.log('Issuer:', cert.issuer);
      console.log('Valid to:', cert.valid_to);
      console.log('Fingerprint:', cert.fingerprint256);

      if (!cert.issuerCertificate ||
          cert.issuerCertificate === cert) break;

      cert = cert.issuerCertificate;
      level++;
    }

    secure.end();
  });

  secure.on('error', e => {
    console.log('TLS error:', e.code, e.message);
  });
});

socket.on('error', e => {
  console.log('Network error:', e.code, e.message);
});

socket.on('timeout', () => {
  console.log('Connection timeout');
  socket.destroy();
});
