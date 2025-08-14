# Stage 1: install deps
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
#RUN npm ci
RUN npm install --production=false 
COPY . .

# Stage 2: production image
FROM node:18-alpine AS runner
WORKDIR /app
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
COPY --from=builder /app/package*.json ./
COPY --from=builder /app/node_modules ./node_modules
COPY --from=builder /app/src ./src
ENV NODE_ENV=production
ENV PORT=3000
USER appuser
EXPOSE 3000
CMD ["node", "src/index.js"]
