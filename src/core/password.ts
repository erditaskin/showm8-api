import { randomBytes, scrypt, timingSafeEqual } from "node:crypto";

const options = { N: 32_768, r: 8, p: 1, maxmem: 64 * 1024 * 1024 };
const derive = (password: string, salt: Buffer) => new Promise<Buffer>((resolve, reject) => {
  scrypt(password, salt, 64, options, (error, key) => error ? reject(error) : resolve(key));
});

export const hashPassword = async (password: string) => {
  const salt = randomBytes(32);
  const key = await derive(password, salt);
  return `scrypt$${salt.toString("hex")}$${key.toString("hex")}`;
};

export const verifyPassword = async (password: string, stored?: string) => {
  const [, salt, key] = (stored ?? "").split("$");
  const actual = await derive(password, salt ? Buffer.from(salt, "hex") : Buffer.alloc(32));
  const expected = key ? Buffer.from(key, "hex") : Buffer.alloc(64);
  return expected.length === actual.length && timingSafeEqual(expected, actual) && Boolean(stored);
};
