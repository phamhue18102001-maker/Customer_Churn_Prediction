import math

import numpy as np
import pandas as pd

from backend.model_service import ChurnModelService


def base_input():
    return {
        "CreditScore": 620,
        "Gender": "Male",
        "Age": 38,
        "Balance": 75000.0,
        "NumOfProducts": 1,
        "HasCrCard": 1,
        "IsActiveMember": 0,
        "EstimatedSalary": 60000.0,
        "tenure_months": 18.0,
        "days_since_last_login": 45,
        "days_since_last_txn": 52,
        "login_count_3m": 6.5,
        "login_count_1m": 2.0,
        "txn_count_3m": 5.2,
        "txn_count_1m": 1.0,
        "avg_txn_amount_3m": 350.0,
        "std_txn_amount_3m": 120.0,
        "balance_change_pct": -0.12,
        "complaint_count": 1,
    }


def test_feature_engineering_contract():
    service = ChurnModelService.__new__(ChurnModelService)
    service.threshold = 0.3524
    frame = service._feature_engineering(base_input())

    assert frame.shape == (1, 25)
    assert set(service.FEATURE_COLUMNS).issubset(set(frame.columns))
    assert frame["login_trend_pct"].iloc[0] == -0.0625
    assert frame["txn_trend_pct"].iloc[0] == -0.3284
    assert frame["Gender_Male"].iloc[0] == 1


def test_feature_engineering_rejects_missing_raw_field():
    service = ChurnModelService.__new__(ChurnModelService)
    service.threshold = 0.3524
    data = base_input()
    del data["txn_count_1m"]

    try:
        service._feature_engineering(data)
    except KeyError as exc:
        assert "txn_count_1m" in str(exc)
    else:
        raise AssertionError("Missing feature should raise KeyError")
