FROM node:18-slim
WORKDIR /workspace
COPY package*.json ./
RUN npm install --omit=dev

COPY app ./app
ENV PORT=80
EXPOSE 80
CMD ["npm", "start"]
