import nodemailer from "nodemailer";

const url = process.env.SHOWM8_SMTP_URL;
const sender = process.env.SHOWM8_MAIL_FROM;

if (!url || !sender) {
  console.error("SMTP is awaiting provider credentials and a verified sender.");
  process.exit(2);
}

try {
  const endpoint = new URL(url);
  if (endpoint.protocol !== "smtps:" || !endpoint.username || !endpoint.password) {
    throw new Error("invalid SMTP configuration");
  }
  const transport = nodemailer.createTransport({
    host: endpoint.hostname,
    port: Number(endpoint.port || 465),
    secure: true,
    auth: {
      user: decodeURIComponent(endpoint.username),
      pass: decodeURIComponent(endpoint.password),
    },
    connectionTimeout: 10_000,
    greetingTimeout: 10_000,
    socketTimeout: 10_000,
  });
  await transport.verify();
  console.log("SMTP TLS and authentication verified. No email sent.");
} catch {
  console.error("SMTP verification failed. Check the TLS endpoint and credentials.");
  process.exitCode = 1;
}
