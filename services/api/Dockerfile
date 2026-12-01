FROM node:22-bookworm-slim AS build
WORKDIR /app
COPY package*.json ./
COPY services/api/package.json services/api/
COPY apps/admin/package.json apps/admin/
RUN npm ci -w services/api --include-workspace-root=false
COPY services/api services/api
RUN npm run build -w services/api && npm prune --omit=dev -w services/api
FROM node:22-bookworm-slim
WORKDIR /app
ENV NODE_ENV=production BIND_ADDRESS=0.0.0.0
COPY --from=build /app/node_modules node_modules
COPY --from=build /app/services/api/dist services/api/dist
COPY services/api/package.json services/api/
COPY database/migrations database/migrations
COPY database/seed database/seed
COPY assets/catalogue.json assets/
USER node
EXPOSE 4100
CMD ["node","services/api/dist/start.js"]
