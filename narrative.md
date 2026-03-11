# Project Narrative
> Source material for the portfolio page. Write in your own voice — this is the story, not the copy.

---

## The Hook

Every payments system has a fraud problem. The question isn't whether fraud is happening — it's whether you're catching it without destroying the experience for the 99.9% of customers who are doing nothing wrong.

This project started from a simple observation: most fraud detection in production still runs on hand-written rules. A threshold here, a velocity check there. Engineers add rules when something slips through, and patch rules when they create too much noise. Over time the ruleset becomes a mess nobody fully understands, and fraud evolves around it.

I wanted to build something better — and more importantly, prove it was better with data.

---

## The Dataset

I used PaySim, a synthetic dataset of 6.3 million mobile money transactions built by researchers to simulate real payment behavior over 30 days. It's not real data, but it's realistic enough to build and evaluate a fraud detection model against — and it comes with a ground truth label for every transaction.

The fraud rate is 0.13%. For every fraudulent transaction, there are roughly 774 legitimate ones. That extreme imbalance is the central challenge of the entire project — and it's exactly what you'd see in production.

---

## The First Insight

The first thing I did was look at where fraud actually occurs in the data. The answer was immediately useful: **fraud is exclusively on two transaction types — TRANSFER and CASH-OUT**.

CASH-IN, DEBIT, and PAYMENT have zero fraud cases. This isn't just interesting trivia — it means we can discard 60% of the dataset before modeling, reducing noise and training time without losing a single signal. It also means any production system that applies fraud checks uniformly across all transaction types is wasting compute and analyst time on transactions that are structurally incapable of being fraudulent in this context.

This kind of insight — finding it in the data rather than assuming it — is the difference between an analyst and an engineer.

---

## The Baseline Problem

The dataset includes a pre-built rule: flag any transfer over 200,000. This is `isFlaggedFraud`. I evaluated it as a classifier.

It caught **16 out of 8,213 fraud cases**. That's a recall of 0.19%. The rule missed 99.8% of all fraud.

To be fair, this is a placeholder rule built into the simulator — no real payments team would ship a single threshold and call it a fraud system. So I built a more realistic rule set using the signals actually available in the data:

- **Account drain rule**: the sender's balance goes to zero in a single transaction
- **Balance mismatch rule**: the transaction math doesn't add up — the before/after balances are inconsistent with the amount moved
- **Large relative transfer rule**: more than 80% of the account balance is moved in one transaction

These are the kinds of rules a real fraud team would write. The result? **98.5% recall** — but at the cost of **5,043,225 false positives**. The rule set was flagging nearly 80% of all transactions as suspicious.

This is the core tension in rule-based fraud detection: you can tune for recall (catch everything, drown your analysts) or for precision (bother nobody, miss most fraud). Rules are a dial. Machine learning is a map.

---

## What the Model Needs to Do

The ML model has a clear target: beat both baselines simultaneously.

- Better recall than the naive rule (anything above 0.2% is a win)
- Better precision than the realistic rules (anything above 0.16% is a win)
- An F1 score that reflects genuine balance between the two

In production terms: catch a high percentage of fraud while keeping the false positive queue manageable for human reviewers. A fraud analyst can only review so many cases per day — every false positive is wasted time and a potential customer service complaint.

---

## Why This Project, Why Now

I've spent years building backend systems for payments infrastructure. I know what the data looks like, I know what the stakes are, and I know what "manageable false positive queue" means in practice — it means real people making real decisions under real time pressure.

This project is my first serious foray into the ML side of that world. I'm not coming at it as a data scientist who learned about payments. I'm coming at it as a payments engineer who learned about ML. That's a different perspective, and I think it shows in how I framed the problem — starting with the business constraint (the false positive cost) rather than the leaderboard metric.

---

## The Model Results

After feature engineering — balance differentials, account drain flags, relative transfer size, hour of day, transaction type — a Random Forest trained with `class_weight='balanced'` produced the following on the held-out test set (20% of 2.77M filtered rows):

| | Classifier A (naive rule) | Classifier B (Random Forest) |
|---|---|---|
| **True Positives** | 3 | 1,637 |
| **False Negatives** | 1,640 | 6 |
| **False Positives** | 0 | 0 |
| **Recall** | 0.18% | 99.6% |

The naive rule caught 3 out of 1,643 fraud cases in the test set. The Random Forest caught 1,637 — missing only 6 — with zero false positives. That's a 546x improvement in fraud caught, at no additional cost to legitimate customers.

The zero false positives are notable: the model learned to be precise, not just aggressive. In production terms, that means no innocent customers blocked, and no analyst time wasted on noise.

The key features driving this were the balance discrepancy signals — when a sender's balance before and after a transaction doesn't reconcile with the amount moved, the model flags it. Fraudsters manipulate destination accounts in ways that leave a mathematical fingerprint.

---

## What's Still Being Built

- API: a FastAPI endpoint wrapping the trained model, deployable on AWS App Runner
- Portfolio demo: a live interface where you can generate synthetic transactions and watch the model score them in real time

---

## The Sentence Version

*Backend engineer with payments experience builds a fraud detection model that outperforms hand-written rules on both recall and precision — then deploys it as a live API.*
