# ML Cloud Functions (Python) — optional

Production uses the **Node** function `functions/fetchDailyPredictions.js` (deployed with `aggregateDailySales`).

This folder is an alternate Python scheduler implementation. Deploy only if you maintain a matching `functions_ml/venv` (see Firebase Python docs).

Primary deploy:

```bash
firebase deploy --only functions:fetchDailyPredictions
```
