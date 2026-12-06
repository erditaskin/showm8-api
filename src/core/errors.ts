import { z } from "zod";

export const errorEnvelope = z.object({ error: z.object({ code: z.string(), requestId: z.string() }) });
