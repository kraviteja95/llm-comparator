const express = require('express');
const axios = require('axios');
const app = express();
const PORT = 3000;

app.use(express.json());
app.use(express.static('public'));

// API to get available models
app.get('/models', async (req, res) => {
    try {
        const response = await axios.get('http://127.0.0.1:11434/api/tags');
        const models = response.data.models.map(m => m.name);
        res.json({ models });
    } catch (error) {
        res.status(500).json({ error: 'Could not reach Ollama' });
    }
});

// API to run a prompt through multiple models
app.post('/compare', async (req, res) => {
    const { prompt, models } = req.body;
    
    if (!prompt || !models || models.length < 2) {
        return res.status(400).json({ error: 'Provide a prompt and at least 2 models' });
    }

    // Send requests to all models in parallel
    const promises = models.map(async (modelName) => {
        const startTime = Date.now();
        try {
            const response = await axios.post('http://127.0.0.1:11434/api/generate', {
                model: modelName,
                prompt: prompt,
                stream: false
            });
            return {
                model: modelName,
                response: response.data.response,
                time: Date.now() - startTime
            };
        } catch (error) {
            return {
                model: modelName,
                response: 'Error: ' + error.message,
                time: Date.now() - startTime
            };
        }
    });

    const results = await Promise.all(promises);
    res.json({ results });
});

app.listen(PORT, '0.0.0.0', () => {
    console.log(`Server running on port ${PORT}`);
});
