FROM --platform=$BUILDPLATFORM node:24-alpine AS deps
WORKDIR /app
RUN corepack enable
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
RUN pnpm install --frozen-lockfile

FROM deps AS build
COPY tsconfig.json ./
COPY src ./src
RUN pnpm build && pnpm prune --prod \
    && test -z "$(find node_modules -name '*.node' -print -quit)"

FROM node:24-alpine AS runtime
WORKDIR /app
ENV NODE_ENV=production
RUN apk add --no-cache bash curl file libwebp-tools
COPY --from=build /app/node_modules ./node_modules
COPY --from=build /app/dist ./dist
COPY package.json ./
COPY migrations ./migrations
COPY seed ./seed
COPY deploy/r2-put-webp.sh ./deploy/r2-put-webp.sh
USER node
EXPOSE 4000
CMD ["node", "dist/server.js"]
