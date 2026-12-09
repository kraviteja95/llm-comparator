# LLM Comparator — DigitalOcean Technical Assessment

> A proof-of-concept experience that helps users overcome **Model FOMO** by invoking multiple LLMs for a single prompt and displaying a combined, side-by-side comparison view.

---

## Table of Contents

- [1. Problem Statement](#1-problem-statement)
  - [Context](#context)
  - [The Challenge](#the-challenge)
  - [Goal](#goal)
- [2. Solution Overview](#2-solution-overview)
  - [What It Does](#what-it-does)
  - [Tech Stack](#tech-stack)
  - [Architecture Diagram](#architecture-diagram)
  - [Architecture Overview](#architecture-overview)
  - [User Flow](#11-user-flow)
- [3. Architecture](#3-architecture)
  - [Components](#components)
  - [Frontend](#211-frontend-publicindexhtml-publicstylecss-publicappjs)
  - [Backend](#212-backend-serverjs)
  - [Inference Layer (Ollama)](#213-inference-layer-ollama)
- [4. Design Decisions & Trade-offs](#4-design-decisions--trade-offs)
  - [Why Ollama over Gradient AI API?](#31-why-ollama-over-gradient-ai-api)
  - [Why Node.js / Express?](#32-why-nodejs--express)
  - [Why Vanilla JS (No Framework)?](#33-why-vanilla-js-no-framework)
  - [Why Side-by-Side Comparison?](#34-why-side-by-side-comparison)
  - [Why CPU-Only Inference?](#35-why-cpu-only-inference)
  - [Why Pull Models at Build Time?](#36-why-pull-models-at-build-time)
- [5. How to Run](#5-how-to-run)
  - [Prerequisites](#prerequisites)
  - [Steps](#steps)
- [6. Limitations of This PoC](#6-limitations-of-this-poc)
- [7. Roadmap](#7-roadmap)
  - [Short-term (1–3 months)](#61-short-term-13-months)
  - [Mid-term (3–6 months)](#62-mid-term-36-months)
  - [Long-term (6–12+ months)](#63-long-term-612-months)
  - [Roadmap Visual Summary](#64-roadmap-visual-summary)
- [8. Appendix](#8-appendix)
  - [UI Results](#a-ui-results)
  - [DigitalOcean Resources Used](#b-digitalocean-resources-used)

---

## 1. Problem Statement

### Context

DigitalOcean hosts a wide variety of Large Language Models through its AI products (Gradient AI). Customers frequently face **Model FOMO** — anxiety about whether they chose the right model for a given prompt, budget, or use case.

### The Challenge

- Too many model choices create decision paralysis.
- No built-in way to compare models on the same prompt in real time.
- Users don't know which model delivers the best quality, speed, or cost for their specific task.

### Goal

Build a proof-of-concept experience that:
1. Allows a user to submit a single prompt.
2. Invokes multiple models to generate responses.
3. Displays a combined, side-by-side view for easy comparison.
4. Is built on DigitalOcean's AI infrastructure.

Additionally, propose a longer-term roadmap to expand this solution.

---

## 2. Solution Overview

### What It Does

The **LLM Comparator** is a web application that lets users:

- Enter a prompt in a single input field.
- Select one or more models from a model selector dropdown.
- See all model responses rendered side-by-side in a clean, readable interface.
- Optionally rate responses or provide feedback.

### Tech Stack

| Layer | Technology |
|---|---|
| Frontend | Vanilla HTML/CSS/JavaScript served by Express |
| Backend | Node.js + Express.js |
| LLM Inference | Ollama (running on DigitalOcean Droplet) |
| Inference API | Ollama REST API (`localhost:11434`) |
| Hosting | DigitalOcean Droplet (Ubuntu 24.04, 2 vCPU, 4 GB RAM) |

### Architecture Diagram

# LLM Comparator

## 1. Architecture Overview

```text
┌─────────────────────────────────────────────────────┐
│                    User Browser                      │
│                   (localhost:3000)                    │
└──────────────────────┬──────────────────────────────┘
                       │ HTTP requests
                       ▼
┌─────────────────────────────────────────────────────┐
│                 Express.js Server                    │
│                    (Port 3000)                        │
│                                                     │
│  • Serves frontend (HTML/CSS/JS)                    │
│  • Receives prompt + selected models                │
│  • Calls Ollama API in parallel                     │
│  • Aggregates & returns responses                   │
└──────────────────────┬──────────────────────────────┘
                       │ HTTP requests (port 11434)
                       ▼
┌─────────────────────────────────────────────────────┐
│                   Ollama Server                      │
│                    (Port 11434)                       │
│                                                     │
│  phi3:mini → response 1                             │
│  gemma:2b  → response 2                             │
│  (loaded at build time)                             │
└─────────────────────────────────────────────────────┘
```

### 1.1 User Flow

1. User opens the app → sees input field + model selector.
2. User types a prompt → selects models (e.g., `phi3:mini`, `gemma:2b`).
3. User clicks "Compare" → frontend sends `POST /api/compare`.
4. Backend forwards the prompt to each selected model via Ollama API.
5. Backend collects all responses → sends combined view.
6. User sees side-by-side responses → can rate or request re-generation.

---

## 2. Architecture

### 2.1 Components

#### 2.1.1 Frontend (`public/index.html`, `public/style.css`, `public/app.js`)

- A single-page application with a clean, responsive layout.
- Model selector dropdown populated from available Ollama models.
- "Compare" button triggers parallel API calls to the backend.
- Response cards displayed in a grid layout, one per model.

#### 2.1.2 Backend (`server.js`)

- Express.js server serving both static files and API endpoints.
- **`GET /api/models`** — Returns list of available Ollama models.
- **`POST /api/compare`** — Accepts `{ models: [...], prompt: "..." }`, calls Ollama for each model in parallel using `Promise.all`, and returns all responses.

#### 2.1.3 Inference Layer (Ollama)

- Ollama runs as a background service on the Droplet.
- Models (`phi3:mini`, `gemma:2b`) are pulled at build time.
- Ollama exposes a REST API on port `11434`.
- All inference runs on CPU (no GPU available on the Droplet).

---

## 3. Design Decisions & Trade-offs

### 3.1 Why Ollama over Gradient AI API?

| Factor | Ollama (chosen) | Gradient AI API |
|---|---|---|
| Setup speed | ✅ Fast — just `install.sh` | ⚠️ Requires API key, project setup |
| Cost | ✅ Free (open-source) | ⚠️ Pay-per-token |
| Offline capability | ✅ Models run locally | ❌ Requires internet |
| Model selection | ✅ Wide range of open-source models | ✅ Also wide range |
| Multi-model parallel calls | ✅ Easy with Ollama API | ⚠️ Requires multiple API calls |

**Decision:** Ollama was chosen for the PoC because it can be installed and running in minutes with zero cost. For production, Gradient AI would likely be used for managed scaling and broader model access.

### 3.2 Why Node.js / Express?

- **Familiarity & Speed:** Quick to prototype and deploy.
- **Async / Parallel:** `Promise.all` makes parallel model calls trivial.
- **Ecosystem:** Rich npm ecosystem for REST APIs.

**Trade-off:** Node.js is not ideal for GPU-bound workloads. For a production system, a Python/FastAPI backend with async GPU inference would be more performant.

### 3.3 Why Vanilla JS (No Framework)?

- **Minimal dependencies** → faster build, smaller footprint.
- **Quick to prototype** — no build step, no bundler.
- **Good enough for a PoC** — the focus is on multi-model comparison, not UI sophistication.

**Trade-off:** Not scalable for a large team or complex UI. React/Vue would be better for production.

### 3.4 Why Side-by-Side Comparison?

- **Lowest cognitive load** — users can immediately compare responses.
- **No ranking bias** — presenting models alphabetically or by quality avoids anchoring.
- **Simple to implement** — no complex ranking algorithms needed.

**Trade-off:** For many models, side-by-side becomes unwieldy. Pagination or tabbed views may be needed at scale.

### 3.5 Why CPU-Only Inference?

- The Droplet has no GPU (Shared AMD V5 with limited resources).
- Small models (`phi3:mini`, `gemma:2b`) run acceptably on CPU.
- **Avoids cost** of GPU instances for a PoC.

**Trade-off:** Performance is limited. Production should use GPU-enabled instances or Gradient AI's managed GPU infrastructure.

### 3.6 Why Pull Models at Build Time?

- **Faster cold starts** — no waiting for downloads on first request.
- **Predictable deployment** — models are baked into the environment.

**Trade-off:** Larger initial setup time. For a production system, on-demand model loading with caching would be more flexible.

---

## 4. How to Run

### Prerequisites

- DigitalOcean Droplet (Ubuntu 24.04, 2+ vCPU, 4+ GB RAM)
- Node.js 18+
- Ollama installed

### Steps

```bash
# 1. Ensure a new Droplet in DigitalOcean Cloud is running

# 2. Clone the repository
git clone https://github.com/kraviteja95/llm-comparator.git
cd llm-comparator

# 3. Install dependencies
npm install --production

# 4. Pull models
ollama pull phi3:mini
ollama pull gemma:2b

# 5. Start Ollama in the background
ollama serve &

# 6. Start the application
node server.js

# 7. Open in browser
# http://YOUR_DROPLET_PUBLIC_IP:3000
```

---

## 5. Limitations of This PoC

This was built as a proof-of-concept within a 3–4 hour time window. Key limitations include:

- No authentication or user accounts — anyone can access the app.
- No rate limiting — could be abused for excessive requests.
- No response streaming — users must wait for all models to finish before seeing any output.
- No model quality scoring — relies on human comparison, not automated evaluation.
- No caching — identical prompts are re-evaluated every time.
- Limited model selection — only the models pulled at build time are available.
- No mobile optimization — the CSS is basic and not fully responsive.
- No error handling for API failures — if Ollama crashes, the app fails silently.

---

## 6. Roadmap

### 6.1 Short-term (1–3 months)

| Feature | Description | Priority |
|---|---|---|
| Response Streaming | Stream responses token-by-token for each model as they arrive | 🔴 High |
| Model Quality Scoring | Add an automated scoring layer (e.g., GPT-4 as judge) to rank responses | 🔴 High |
| Prompt Templates | Pre-built templates for common use cases (summarization, translation, code generation) | 🟡 Medium |
| Basic Auth | Simple API key or OAuth authentication | 🟡 Medium |
| Usage Analytics | Track which models are selected most, average response times | 🟡 Medium |
| Model Tags & Categories | Tag models by size, speed, quality, license for easier filtering | 🟢 Low |

### 6.2 Mid-term (3–6 months)

| Feature | Description | Priority |
|---|---|---|
| A/B Testing for Prompts | Allow users to test the same prompt against models over time and track which performs best | 🔴 High |
| Custom Model Uploads | Upload and fine-tune custom models on Gradient AI for specific tasks | 🔴 High |
| Team Collaboration | Share prompt comparisons with team members, collaborative evaluation | 🟡 Medium |
| Cost Estimation | Show estimated cost per model invocation based on token usage | 🟡 Medium |
| Response Export | Export comparisons as PDF, Markdown, or JSON | 🟡 Medium |
| Model Performance Dashboard | Historical charts showing latency, quality, and cost trends per model | 🟢 Low |

### 6.3 Long-term (6–12+ months)

| Feature | Description | Priority |
|---|---|---|
| Model Recommendation Engine | ML-based system that learns from user ratings and recommends the best model for a given prompt type | 🔴 High |
| API-First Product | Expose the comparison engine as a REST API for other DigitalOcean customers to integrate | 🔴 High |
| Multi-Cloud Model Support | Not just DO-hosted models — also connect to OpenAI, Anthropic, Google via their APIs for unified comparison | 🟡 Medium |
| Enterprise SSO & RBAC | SAML/OAuth SSO, role-based access control for teams and enterprises | 🟡 Medium |
| Automated Benchmark Suite | Run models against standardized benchmarks (MMLU, GSM8K, etc.) and display results | 🟡 Medium |
| Real-time Monitoring & Alerts | Monitor model health, latency, and error rates with alerting | 🟢 Low |
| Mobile App | Native iOS/Android app for on-the-go model comparison | 🟢 Low |

### 6.4 Roadmap Visual Summary

```text
Month 0 (Now)     Month 1–3         Month 3–6           Month 6–12+
─────────────────┼─────────────────┼───────────────────┼─────────────────
✅ PoC deployed   │                  │                   │
                  │ 🔴 Streaming     │                   │
                  │ 🔴 Quality Score │                   │
                  │ 🟡 Auth          │                   │
                  │                  │ 🔴 A/B Testing    │
                  │                  │ 🔴 Custom Models  │
                  │                  │ 🟡 Team Collab    │
                  │                  │                   │ 🔴 Recommendation
                  │                  │                   │ 🔴 API-First
                  │                  │                   │ 🟡 Multi-Cloud
                  │                  │                   │ 🟡 Enterprise SSO
```

---

## 7. Appendix

### A. UI Results

Below are sample responses to the prompt: **"Explain quantum computing in simple terms."**

| Model | Latency (approx.) |
|---|---|
| **phi3:mini** | ~212802 ms (~212.802 secoonds) |
| **gemma:2b** | ~141531 ms (~141.531 seconds) |

**Observations:**

- **gemma:2b** It generated the response fast. Good response view with detailed matter.
- **phi3:mini** It took longer to generate the poem. Response view does not look good as gemma:2b.
- Both models handled the request well, demonstrating the value of side-by-side comparison for choosing the right model for your use case (speed vs. detail).

### B. DigitalOcean Resources Used

| Resource | Purpose |
|---|---|
| Droplet (Ubuntu 24.04, 2 vCPU, 4 GB RAM) | Hosting the application and Ollama |
