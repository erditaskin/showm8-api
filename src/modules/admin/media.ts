import { execFile } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { promisify } from "node:util";

const run = promisify(execFile);
export const mediaTypes = ["image/jpeg", "image/png", "image/webp", "application/octet-stream"];
export const mediaLimit = 8 * 1024 * 1024;
export class InvalidImage extends Error {}

const supportedImage = (data: Buffer) =>
  data.subarray(0, 3).equals(Buffer.from([255, 216, 255])) ||
  data.subarray(0, 8).equals(Buffer.from("89504e470d0a1a0a", "hex")) ||
  (data.toString("ascii", 0, 4) === "RIFF" && data.toString("ascii", 8, 12) === "WEBP");

export const publishImage = async (data: Buffer, path: string, sizes: readonly (readonly [number, number])[]) => {
  if (!Buffer.isBuffer(data) || !supportedImage(data)) throw new InvalidImage();
  const dir = await mkdtemp(join(tmpdir(), "showm8-image-"));
  try {
    const input = join(dir, "input");
    const original = join(dir, "original.webp");
    await writeFile(input, data);
    const encode = (output: string, resize: string[]) => run("sh",
      ["-c", 'ulimit -v 350000; exec cwebp "$@"', "cwebp", "-quiet", "-q", "82", "-metadata", "none",
        ...resize, input, "-o", output], { timeout: 12_000 });
    try {
      await encode(original, []);
    } catch {
      throw new InvalidImage();
    }
    const { stdout } = await run("webpinfo", [original], { timeout: 3000 });
    const width = Number(stdout.match(/^\s+Width:\s+(\d+)/m)?.[1]);
    const height = Number(stdout.match(/^\s+Height:\s+(\d+)/m)?.[1]);
    if (!width || !height) throw new InvalidImage();

    const urls: string[] = [];
    for (const [maxWidth, maxHeight] of sizes) {
      const output = width > maxWidth || height > maxHeight ? join(dir, "resized.webp") : original;
      if (output !== original) {
        const limitWidth = width * maxHeight >= height * maxWidth;
        await encode(output, ["-resize", limitWidth ? String(maxWidth) : "0", limitWidth ? "0" : String(maxHeight)]);
      }
      const version = createHash("sha256").update(await readFile(output)).digest("hex").slice(0, 24);
      const uploaded = await run("bash", ["/app/deploy/r2-put-webp.sh", output, `catalog/${path}/${version}.webp`], { timeout: 32_000 });
      urls.push(uploaded.stdout.trim());
    }
    return urls;
  } finally {
    await rm(dir, { recursive: true, force: true });
  }
};
