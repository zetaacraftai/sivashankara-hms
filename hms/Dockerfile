# Build from the project root:  docker compose up -d --build
FROM node:20-alpine AS app
WORKDIR /app/hms/frontend
COPY hms/frontend/package*.json ./
RUN npm ci
COPY hms/frontend/ ./
RUN npm run build

FROM node:20-alpine
WORKDIR /app/hms/backend
COPY hms/backend/package*.json ./
RUN npm ci --omit=dev
COPY hms/backend/ ./
COPY --from=app /app/hms/frontend/dist /app/hms/frontend/dist
COPY website/ /app/website/
COPY database/ /app/database/
ENV PORT=4000 HMS_DIST=/app/hms/frontend/dist WEBSITE_DIR=/app/website
EXPOSE 4000
# SAMPLE_DATA=1 (default): load the sample hospital into an empty database; 0: master data only
CMD ["sh", "-c", "if [ \"${SAMPLE_DATA:-1}\" = 1 ]; then node db/init.js sample; else node db/init.js fresh; fi && node src/server.js"]
