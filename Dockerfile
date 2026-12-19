# Public launcher for a PRIVATE source repository.
# No product source lives here. At build time this clones
# apollofitweb/apollo-web using the Render Secret File "github_token.txt"
# (never committed to this repository). The token only exists in the build
# stage and is not copied into the final runtime image.

FROM node:20-slim AS build
ENV PNPM_HOME=/pnpm
ENV PATH=$PNPM_HOME:$PATH
RUN corepack enable && corepack prepare pnpm@9 --activate \
    && apt-get update -y \
    && apt-get install -y --no-install-recommends openssl git ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY github_token.txt /tmp/github_token.txt
# O branch é um ARG para que a instrução mude quando o clone precisar ser
# refeito: sem isso o Render reaproveita a camada cacheada e publica o develop
# antigo mesmo depois de um deploy marcado como concluído.
ARG SOURCE_BRANCH=develop
RUN TOKEN="$(cat /tmp/github_token.txt)" \
    && git clone --depth 1 --branch "$SOURCE_BRANCH" "https://x-access-token:${TOKEN}@github.com/apollofitweb/apollo-web.git" /app \
    && rm -f /tmp/github_token.txt
RUN pnpm install --frozen-lockfile
RUN pnpm --filter api exec prisma generate
RUN pnpm --filter api run build

FROM node:20-slim AS runtime
ENV NODE_ENV=production
ENV PNPM_HOME=/pnpm
ENV PATH=$PNPM_HOME:$PATH
RUN corepack enable && corepack prepare pnpm@9 --activate \
    && apt-get update -y \
    && apt-get install -y --no-install-recommends openssl \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /app/package.json /app/pnpm-lock.yaml /app/pnpm-workspace.yaml ./
COPY --from=build /app/apps/api/package.json ./apps/api/package.json
COPY --from=build /app/apps/api/prisma ./apps/api/prisma
RUN pnpm install --prod --frozen-lockfile --ignore-scripts
RUN pnpm --filter api exec prisma generate
COPY --from=build /app/apps/api/dist ./apps/api/dist
WORKDIR /app/apps/api
EXPOSE 3333
CMD ["sh", "-c", "pnpm exec prisma migrate deploy && node dist/server.js"]
