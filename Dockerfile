FROM node:18-alpine

# Install Ollama
RUN apk add --no-cache curl
RUN curl -fsSL https://ollama.ai/install.sh | sh

WORKDIR /app

# Copy package files and install dependencies
COPY package*.json ./
RUN npm install --production

# Copy application code
COPY server.js ./
COPY public/ ./public/

# Pull models at build time
RUN ollama pull phi3:mini && ollama pull gemma:2b

# Expose both ports - 3000 for Express, 11434 for Ollama
EXPOSE 3000 11434

# Start both Ollama and the Node server
CMD ollama serve & node server.js
