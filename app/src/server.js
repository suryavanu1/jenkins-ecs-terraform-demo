const express = require('express');
const app = express();

const PORT = process.env.PORT || 80;

app.get('/', (_req, res) => {
  res.send('Hello from Jenkins + Terraform + ECS (Fargate)!');
});

app.get('/health', (_req, res) => {
  res.status(200).json({ status: 'ok' });
});

app.listen(PORT, "0.0.0.0", () => console.log(`App listening on port ${PORT}`));

