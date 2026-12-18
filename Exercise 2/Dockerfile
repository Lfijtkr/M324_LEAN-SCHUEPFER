FROM node:22.18.0-slim
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev
COPY Index.js ./
USER node
CMD ["node", "Index.js"]