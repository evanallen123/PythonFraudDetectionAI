# FraudDetectionAI — Claude Code Project Guide

## Project Overview
A payments fraud detection ML project built in Python. The goal is a portfolio-quality artifact demonstrating a backend engineer with payment systems experience building a fraud detection model.

**Target outcome (v1):**
- Trained fraud detection model with documented accuracy metrics
- Callable FastAPI endpoint (input: transaction data → output: fraud probability/flag)
- Jupyter notebook telling the data story
- Clean GitHub repo with README explaining the *why*, not just the *what*

## Tech Stack
| Layer | Library |
|---|---|
| Data manipulation | Pandas, NumPy |
| Visualization | Matplotlib, Seaborn |
| Modeling | scikit-learn |
| Serving | FastAPI |
| Notebooks | Jupyter |
| Environment | Python venv or conda |

## Project Phases

### Phase 1 — Environment Setup
- Python virtual environment, Jupyter notebooks
- Key Python concepts for Java devs: list comprehensions, decorators, `*args/**kwargs`, context managers

### Phase 2 — Data Acquisition & Exploration
- **Dataset: PaySim** (Kaggle — "Synthetic Financial Datasets For Fraud Detection") → see [PaySimResearch.md](PaySimResearch.md)
- Download CSV and place in `data/raw/`
- Load with Pandas, inspect shape/nulls/dtypes
- Key EDA finding to surface: **fraud only occurs on `TRANSFER` and `CASH-OUT` types** — document this in the notebook
- Visualize fraud vs. legitimate distributions by transaction type, amount, and hour
- Establish baseline: evaluate `isFlaggedFraud` (the naive rule) as Classifier A — record its precision, recall, F1

### Phase 3 — Feature Engineering
- Filter to `TRANSFER` and `CASH-OUT` rows only (fraud is exclusive to these types)
- Encode `type` as categorical (one-hot or ordinal)
- Engineer key features:
  - `balanceDiff` = `(oldbalanceOrg - newbalanceOrig) - amount`
  - `balanceDestDiff` = `newbalanceDest - oldbalanceDest - amount`
  - `hour` = `step % 24`
  - `isLargeTransfer` = binary threshold flag
- Handle class imbalance: SMOTE or `class_weight='balanced'`
- Train/test split (stratified to preserve 0.13% fraud rate)

### Phase 4 — Model Training & Evaluation
- Start with Random Forest (`class_weight='balanced'`) via scikit-learn
- Evaluate as Classifier B against the naive rule baseline (Classifier A)
- Key metrics: **precision, recall, F1, AUC-ROC** — never use raw accuracy
- Produce side-by-side comparison: confusion matrix, Precision-Recall curve
- Business impact simulation: false positives/day at chosen operating threshold
- Iterate: try XGBoost, tune hyperparameters

### Phase 5 — FastAPI Serving Layer
- Wrap trained model in a FastAPI endpoint
- Input: transaction payload matching PaySim schema → Output: fraud probability + flag
- Validate input with Pydantic model — reject transaction types that can't be fraud (`CASH-IN`, `DEBIT`, `PAYMENT`)

### Phase 6 — Polish
- README with architecture diagram and sample outputs
- Jupyter notebook with narrative
- GitHub with meaningful commit history

### Phase 7 — Portfolio Integration
- See [PortfolioIntegration.md](PortfolioIntegration.md) for full architecture details
- Add `POST /demo` endpoint: accepts `{ count: N }`, generates synthetic transactions, returns scored results
- Add `POST /predict` endpoint: scores a single transaction payload
- Add CORS middleware scoped to CloudFront domain
- Write `src/api/generator.py`: synthetic PaySim-like transaction generator (mirrors real distributions, guarantees fraud/legit mix)
- Write `Dockerfile` for App Runner deployment
- Deploy to AWS App Runner
- Build React demo component in portfolio site: slider → generate → results table + side-by-side rule vs. model comparison chart

## Directory Structure (planned)
```
FraudDetectionAI/
├── data/               # Raw and processed datasets (gitignored if large)
├── notebooks/          # Jupyter notebooks for EDA and modeling
├── src/
│   ├── features/       # Feature engineering
│   ├── models/         # Model training and evaluation
│   └── api/            # FastAPI app
│       ├── main.py     # App entrypoint, CORS config
│       ├── predict.py  # POST /predict — single transaction
│       ├── demo.py     # POST /demo — bulk synthetic scoring
│       └── generator.py # Synthetic transaction generator
├── tests/
├── models/             # Saved model artifacts (.pkl / .joblib)
├── Dockerfile
├── apprunner.yaml
├── requirements.txt
├── README.md
├── CLAUDE.md
├── PaySimResearch.md
└── PortfolioIntegration.md
```

## Key Conventions
- Use `joblib` to serialize/deserialize trained models
- Keep notebooks narrative (markdown cells explaining decisions, not just code)
- Imbalanced classes are expected in fraud data — handle with SMOTE or `class_weight='balanced'`
- All API inputs should be validated with Pydantic models (FastAPI default)

## Context: Developer Background
- Experienced backend/payments engineer, coming from Java
- New to Python ML ecosystem — prefer idiomatic Python, not Java-style OOP everywhere
- Job searching in parallel — code quality and storytelling matter for portfolio

## Current Phase
> Update this as the project progresses.

**Completed:** Phase 1 (Environment Setup), Phase 2 (EDA), Phase 3 (Feature Engineering), Phase 4 (Model Training & Evaluation)

**Active:** Phase 5 — FastAPI Serving Layer

## Phase 4 Results (Random Forest on test set)
- Test set: 554,082 rows | 1,643 fraud cases (0.2965%)
- Features used: `amount`, `oldbalanceOrg`, `newbalanceOrig`, `oldbalanceDest`, `newbalanceDest`, `balanceDiffOrig`, `balanceDiffDest`, `relativeAmount`, `isAccountDrained`, `hour`, `isTRANSFER`
- **Classifier A (isFlaggedFraud naive rule):** TP=3, FN=1640, FP=0 — 0.18% recall
- **Classifier B (Random Forest):** TP=1637, FN=6, FP=0 — 99.6% recall
- Model saved to `models/random_forest.joblib`
