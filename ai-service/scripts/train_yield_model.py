from __future__ import annotations

import argparse
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path

import joblib
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.ensemble import RandomForestRegressor
from sklearn.impute import SimpleImputer
from sklearn.metrics import mean_absolute_error, r2_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import OneHotEncoder

FEATURES = ["crop_type", "farm_area_ha", "soil_type", "soil_ph", "temperature_c",
            "humidity_pct", "rainfall_mm", "irrigation_count", "fertilizer_n",
            "fertilizer_p", "fertilizer_k", "historical_yield_tons_per_ha"]
TARGET = "yield_tons_per_hectare"
CATEGORICAL = ["crop_type", "soil_type"]
NUMERIC = [name for name in FEATURES if name not in CATEGORICAL]


def main() -> None:
    parser = argparse.ArgumentParser(description="Train a FarmMind crop yield regression model from real labeled data.")
    parser.add_argument("csv", type=Path, help="CSV with the documented feature columns and yield_tons_per_hectare target")
    parser.add_argument("--output", type=Path, default=Path("ml_models/yield_model.joblib"))
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()
    source = args.csv.read_bytes()
    frame = pd.read_csv(args.csv)
    missing = sorted(set(FEATURES + [TARGET]) - set(frame.columns))
    if missing:
        raise SystemExit("Training CSV is missing required fields: " + ", ".join(missing))
    frame = frame[FEATURES + [TARGET]].copy()
    frame[TARGET] = pd.to_numeric(frame[TARGET], errors="coerce")
    frame = frame.dropna(subset=[TARGET])
    if len(frame) < 30:
        raise SystemExit("At least 30 labeled rows are required; provide a larger real dataset.")
    if (frame[TARGET] < 0).any():
        raise SystemExit("Yield targets must be non-negative tons per hectare.")
    x_train, x_test, y_train, y_test = train_test_split(
        frame[FEATURES], frame[TARGET], test_size=0.2, random_state=args.seed
    )
    preprocessor = ColumnTransformer([
        ("numeric", Pipeline([("imputer", SimpleImputer(strategy="median"))]), NUMERIC),
        ("categorical", Pipeline([("imputer", SimpleImputer(strategy="most_frequent")),
                                  ("onehot", OneHotEncoder(handle_unknown="ignore"))]), CATEGORICAL),
    ])
    pipeline = Pipeline([("preprocess", preprocessor),
                         ("model", RandomForestRegressor(n_estimators=300, min_samples_leaf=2,
                                                         random_state=args.seed, n_jobs=-1))])
    pipeline.fit(x_train, y_train)
    predictions = pipeline.predict(x_test)
    metrics = {"test_rows": int(len(y_test)), "mae_tons_per_hectare": float(mean_absolute_error(y_test, predictions)),
               "r2": float(r2_score(y_test, predictions))}
    bundle = {"pipeline": pipeline, "features": FEATURES, "target": TARGET, "metrics": metrics,
              "dataset_sha256": hashlib.sha256(source).hexdigest(),
              "trained_at_utc": datetime.now(timezone.utc).isoformat(),
              "training_rows": int(len(frame))}
    args.output.parent.mkdir(parents=True, exist_ok=True)
    joblib.dump(bundle, args.output)
    print(json.dumps({"artifact": str(args.output), **metrics, "training_rows": len(frame)}, indent=2))


if __name__ == "__main__":
    main()
