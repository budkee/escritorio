# syntax=docker/dockerfile:1
#
# Base flexível (Debian ou Ubuntu):
#   --build-arg BASE_IMAGE=node:20-bookworm-slim   (padrão, Debian com Node pronto)
#   --build-arg BASE_IMAGE=ubuntu:24.04            (Ubuntu, Node instalado via NodeSource)
#   --build-arg BASE_IMAGE=debian:12-slim          (Debian puro, Node via NodeSource)
ARG BASE_IMAGE=node:20-bookworm-slim

FROM ${BASE_IMAGE} AS base

# Só é usado quando a imagem base ainda não tem o Node.js
ARG NODE_MAJOR=20
ARG DEBIAN_FRONTEND=noninteractive

ENV NEXT_TELEMETRY_DISABLED=1
WORKDIR /app

RUN apt-get update \
 && apt-get install -y --no-install-recommends openssl ca-certificates \
 && if ! command -v node >/dev/null 2>&1; then \
      apt-get install -y --no-install-recommends curl gnupg \
      && curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR}.x" | bash - \
      && apt-get install -y --no-install-recommends nodejs; \
    fi \
 && (getent passwd node >/dev/null || useradd --create-home --uid 1001 --shell /bin/bash node) \
 && rm -rf /var/lib/apt/lists/*

FROM base AS dependencies

ENV HUSKY=0
ENV PRISMA_CLIENT_ENGINE_TYPE=library

COPY package.json package-lock.json ./
COPY prisma ./prisma

RUN npm ci --include=dev --legacy-peer-deps --no-audit --no-fund

FROM base AS builder

ENV NODE_ENV=production
ENV HUSKY=0
ENV PRISMA_CLIENT_ENGINE_TYPE=library

COPY --from=dependencies /app/node_modules ./node_modules
COPY . .

RUN npx prisma generate && npm run build

FROM base AS runner

ENV NODE_ENV=production
ENV PORT=3000
ENV HOSTNAME=0.0.0.0
ENV PRISMA_CLIENT_ENGINE_TYPE=library

COPY --from=builder --chown=node:node /app/public ./public

RUN mkdir .next && chown node:node .next

COPY --from=builder --chown=node:node /app/.next/standalone ./
COPY --from=builder --chown=node:node /app/.next/static ./.next/static
COPY --from=builder --chown=node:node /app/node_modules ./node_modules
COPY --from=builder --chown=node:node /app/prisma ./prisma

USER node

EXPOSE 3000

CMD ["node", "server.js"]