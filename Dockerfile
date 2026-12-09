FROM node:18-alpine

# Install dependencies including Ollama
RUN apk add --no-cache curl zstd
RUN curl -fsSL https://ollama.ai/install.sh | sh

WORKDIR /app

# Copy package files and install dependencies
COPY package*.json ./
RUN npm install --production

# Copy application code
COPY server.js ./
COPY public/ ./public/

# Create start script
RUN echo '#!/bin/sh\nollama serve &\nsleep 2\nnode server.js' > /app/start.sh && chmod +x /app/start.sh

# Pull models at build time
RUN ollama pull phi3:mini && ollama pull gemma:2b

# Expose both ports - 3000 for Express, 11434 for Ollama
EXPOSE 3000 11434

# Use the start script
CMD ["/app/start.sh"]
