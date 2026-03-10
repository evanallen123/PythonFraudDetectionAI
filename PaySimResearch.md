# PaySim Dataset Research

## What is PaySim?
A synthetic dataset simulating 30 days of mobile money transactions, originally modeled on real financial logs from an African mobile payments service. Fraud behavior is intentionally injected — not observed — making it clean and well-labeled.

- **Source:** Kaggle — "Synthetic Financial Datasets For Fraud Detection"
- **Size:** ~6.3M rows, ~8,200 fraud cases
- **Fraud rate:** 0.13% — severely imbalanced, realistic for production fraud systems

## Schema (11 columns)
| Column | Description |
|---|---|
| `step` | Hour of simulation (1–744, representing 30 days) |
| `type` | CASH-IN, CASH-OUT, DEBIT, PAYMENT, TRANSFER |
| `amount` | Transaction amount |
| `nameOrig` | Sender account ID |
| `nameDest` | Receiver account ID |
| `oldbalanceOrg` | Sender balance before transaction |
| `newbalanceOrig` | Sender balance after transaction |
| `oldbalanceDest` | Receiver balance before transaction |
| `newbalanceDest` | Receiver balance after transaction |
| `isFlaggedFraud` | Naive rule flag: 1 if TRANSFER amount > 200,000 |
| `isFraud` | Ground truth fraud label (target variable) |

## Key Insight: Fraud Only Occurs on Two Transaction Types
Fraud in PaySim is exclusively on `TRANSFER` and `CASH-OUT` transactions. Highlighting this in the notebook EDA demonstrates real analytical thinking — filtering to these types before modeling is a valid and explainable preprocessing decision.

## Engineered Features to Build
- **`balanceDiff`** — `(oldbalanceOrg - newbalanceOrig) - amount` — flags when the books don't add up (strong fraud signal)
- **`balanceDestDiff`** — `newbalanceDest - oldbalanceDest - amount` — same check on receiver side
- **`isLargeTransfer`** — binary flag for transfers above a threshold
- **`hour`** — extracted from `step % 24` — fraud may cluster at unusual hours

## Beating the Naive Rule-Based System

### The Baseline Classifier
`isFlaggedFraud` is already in the dataset — it's a real business rule (flag if transfer > 200,000). Treat it as **Classifier A** and the trained ML model as **Classifier B**, evaluated on the same test set.

### Evaluation Comparison (to produce in Phase 4)
| Metric | Rule-based (`isFlaggedFraud`) | ML Model |
|---|---|---|
| Precision | TBD | TBD |
| Recall | TBD | TBD |
| F1 | TBD | TBD |
| AUC-ROC | TBD | TBD |
| False Positives (test set) | TBD | TBD |

### Why the Rule Will Lose
- Most fraudulent transfers are under 200k — the rule misses them (low recall)
- CASH-OUT fraud is ignored entirely by the rule
- The rule will generate excessive false positives on large legitimate transfers

### Three Ways to Demonstrate the Win
1. **Confusion matrix side-by-side** — visual, easy to embed in README
2. **Precision-Recall curve** — plot both classifiers on the same axes; AUC tells the story
3. **Business impact simulation** — "at our operating threshold, the rule generates X false positives/day; our model generates Y" — calculated from test set proportions

The third is the most compelling to a payments hiring manager: it shows you understand ML in production is a cost/benefit tradeoff, not just a leaderboard score.

## Limitations to Acknowledge in README
- Fully synthetic — patterns may be cleaner than real-world fraud
- Models only one fraud pattern: account takeover → TRANSFER → CASH-OUT
- Banks modeled as passive entities; no bank-side fraud behavior
- Kaggle version is 1/4 scale of original simulation (~24M rows)
