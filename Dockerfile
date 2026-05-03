# Stage 1: Builder (install all deps, including devDeps)
FROM node:17-alpine AS builder

WORKDIR /app

# Copy package files (both package.json and package-lock.json if present)
COPY package*.json ./

# Install all dependencies (devDeps needed for build/test steps)
# npm ci uses exact versions from package-lock.json for reproducible builds
RUN npm ci

# Copy source code
COPY . .

# Optional: Run tests or linting here if needed
# RUN npm run test
# RUN npm run lint


# Stage 2: Runtime (only production deps)
FROM node:17-alpine

WORKDIR /app

# Create logs directory for Winston logging
RUN mkdir -p /app/logs

# Copy package files from local directory (not from builder stage)
# because we'll install production-only deps fresh
COPY package*.json ./

# Install only production dependencies to keep image small
# --only=production excludes devDeps (eslint, nodemon, etc.)
RUN npm ci --only=production

# Copy source code directly (no build artifacts needed for this Express app)
COPY . .

# Expose the port the app listens on
EXPOSE 8080

# Health check: HTTP GET to /health endpoint
# If the endpoint doesn't exist, the container will still start but health will be unknown
# Adjust the health endpoint path if your app uses a different one
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:8080/health', (r) => {if (r.statusCode !== 200) throw new Error(r.statusCode)})" || exit 1

# Start the application (matches main file in package.json)
CMD ["node", "server.js"]
