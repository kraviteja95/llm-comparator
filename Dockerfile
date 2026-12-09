FROM node:18-alpine

# Install Ollama
RUN apk add --no-cache curl zstd
RUN curl -fsSL https://ollama.ai/install.sh | sh

# Ensure ollama is on PATH
ENV PATH="/usr/local/bin:${PATH}"

WORKDIR /app

# Copy package files and install dependencies
COPY package*.json ./
RUN npm install --production

# Copy application code
COPY server.js ./
COPY public/ ./public/

# Pull models at build time
RUN /usr/local/bin/ollama pull phi3:mini && /usr/local/bin/ollama pull gemma:2b

# Create start script
RUN echo '#!/bin/sh\n/usr/local/bin/ollama serve &\nsleep 2\nnode server.js' > /app/start.sh && chmod +x /app/start.sh

# Expose both ports
EXPOSE 3000 11434

CMD ["/app/start.sh"]
