FROM node:18-alpine

# Install dependencies
RUN apk add --no-cache curl zstd

# Download and extract Ollama
RUN curl -fsSL https://ollama.com/download/ollama-linux-amd64.tar.zst -o /tmp/ollama.tar.zst && \
    tar --zstd -xf /tmp/ollama.tar.zst -C /usr && \
    rm /tmp/ollama.tar.zst

WORKDIR /app

# Copy package files and install dependencies
COPY package*.json ./
RUN npm install --production

# Copy application code
COPY server.js ./
COPY public/ ./public/

# Pull models at build time
RUN /usr/bin/ollama pull phi3:mini && /usr/bin/ollama pull gemma:2b

# Create start script
RUN echo '#!/bin/sh\n/usr/bin/ollama serve &\nsleep 2\nnode server.js' > /app/start.sh && chmod +x /app/start.sh

# Expose both ports
EXPOSE 3000 11434

CMD ["/app/start.sh"]
