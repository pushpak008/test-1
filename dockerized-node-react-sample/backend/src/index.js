const express = require('express');
const app = express();
const port = process.env.PORT || 3000;

app.use(express.json());

app.get('/api/hello', (req, res) => {
  res.json({ message: 'Hello from backend' });
});

app.get('/api/time', (req, res) => {
  res.json({ time: new Date().toISOString() });
});

app.get('/health', (req, res) => res.send('ok'));

app.listen(port, '0.0.0.0', () => {
  console.log(`Backend listening on ${port}`);
});
