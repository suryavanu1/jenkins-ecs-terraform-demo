FROM node:18-slim
WORKDIR /workspace
COPY package*.json ./
RUN npm ci --only=production
COPY app ./app
ENV PORT=80
EXPOSE 80
CMD ["npm", "start"]
