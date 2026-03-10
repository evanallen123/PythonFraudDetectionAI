# Portfolio Integration

## Architecture

```
React Portfolio Site (CloudFront + S3)
    │
    │  CORS: allowed origin = https://<your-cloudfront-domain>
    │
    │  POST /demo       { count: 100 }
    │  POST /predict    { transaction payload }
    ▼
AWS App Runner (FastAPI container)
    │
    │  Loads model artifact at container startup
    ▼
Random Forest model (models/fraud_model.joblib)
    │
    ▼
JSON response
```

## Why App Runner (not Lambda)
The model artifact (~50–200MB) is loaded once at container startup and kept in memory. Lambda cold starts with a large model are slow and would hurt the demo experience. App Runner keeps the container warm and deploys directly from a Docker image via `apprunner.yaml`.

## API Endpoints

### `POST /demo`
Generates synthetic PaySim-like transactions, scores each one, returns results.

**Request:**
```json
{ "count": 100 }
```

**Response:**
```json
{
  "transactions": [
    {
      "type": "TRANSFER",
      "amount": 45321.50,
      "hour": 14,
      "balanceDiff": 0.0,
      "fraud_probability": 0.87,
      "ml_flagged": true,
      "rule_flagged": false
    }
  ],
  "summary": {
    "total": 100,
    "ml_flagged_count": 4,
    "rule_flagged_count": 1,
    "overlap": 1
  }
}
```

### `POST /predict`
Scores a single transaction. Used for individual inspection in the demo table.

**Request:**
```json
{
  "type": "TRANSFER",
  "amount": 250000,
  "oldbalanceOrg": 250000,
  "newbalanceOrig": 0,
  "oldbalanceDest": 0,
  "newbalanceDest": 0,
  "step": 14
}
```

**Response:**
```json
{
  "fraud_probability": 0.94,
  "ml_flagged": true,
  "rule_flagged": true,
  "features_used": { ... }
}
```

## CORS Configuration
Restrict to your CloudFront domain in `main.py`:
```python
from fastapi.middleware.cors import CORSMiddleware

app.add_middleware(
    CORSMiddleware,
    allow_origins=["https://<your-cloudfront-domain>"],
    allow_methods=["POST"],
    allow_headers=["Content-Type"],
)
```

## React Demo Component UX Flow
1. Slider: "Generate N transactions" (10–500)
2. "Run Analysis" button → `POST /demo`
3. Loading state while awaiting response
4. Results layout:
   - **Summary bar**: X transactions | Y flagged by ML | Z flagged by rule
   - **Side-by-side chart**: ML flags vs. rule flags (bar or Venn)
   - **Transaction table**: sortable, with fraud probability column, color-coded rows

Keeping the generated data server-side (rather than having users input raw fields) removes friction and guarantees the demo always produces interesting results with a realistic fraud/legit mix.

## Deployment

### Docker
```dockerfile
FROM python:3.11-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY models/ models/
COPY src/api/ src/api/
CMD ["uvicorn", "src.api.main:app", "--host", "0.0.0.0", "--port", "8080"]
```

### apprunner.yaml
```yaml
version: 1.0
runtime: python311
build:
  commands:
    build:
      - pip install -r requirements.txt
run:
  command: uvicorn src.api.main:app --host 0.0.0.0 --port 8080
  network:
    port: 8080
```

## Transaction Generator (`src/api/generator.py`)
Must mirror PaySim distributions to produce realistic-looking output:
- Mix of TRANSFER and CASH-OUT only (fraud-eligible types)
- Amount distribution: log-normal, matching PaySim mean/std
- Guarantee at least ~1% fraud in generated batch (seeded fraud cases)
- For fraud cases: set `newbalanceOrig = 0`, `balanceDiff ≈ 0` (hallmark PaySim fraud pattern)

## Cost Estimate (App Runner)
- Free tier: 2M requests/month, 100 compute hours
- Portfolio traffic will stay well within free tier
- Scale-to-zero supported: no cost when idle
