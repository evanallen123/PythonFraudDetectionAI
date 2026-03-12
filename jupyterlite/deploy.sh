#!/bin/bash
set -e

BUCKET="evanallen-portfolio"
CF_DIST="E3H7JJ3274ALKP"
export PATH="/opt/homebrew/bin:$PATH"

echo "Building JupyterLite..."
rm -rf dist
/Users/evanallen/Library/Python/3.9/bin/jupyter-lite build --output-dir dist

echo "Syncing to S3..."
aws s3 sync dist/ s3://$BUCKET/jupyter/ --delete
# Notebook should never be served stale
aws s3 cp dist/files/fraud_demo.ipynb s3://$BUCKET/jupyter/files/fraud_demo.ipynb \
  --cache-control "no-cache, no-store, must-revalidate"

echo "Uploading models..."
aws s3 cp ../models/random_forest.joblib s3://$BUCKET/models/random_forest.joblib
aws s3 cp ../models/feature_columns.joblib s3://$BUCKET/models/feature_columns.joblib

echo "Invalidating CloudFront..."
aws cloudfront create-invalidation --distribution-id $CF_DIST \
  --paths "/jupyter/*" "/models/*" \
  --query 'Invalidation.Id' --output text

echo "Done. Live at https://d41g8biclf7k7.cloudfront.net/jupyter/lab/index.html"
