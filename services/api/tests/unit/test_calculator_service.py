from __future__ import annotations

import json
from pathlib import Path
from typing import Any

import pytest

from app.modules.calculator.schemas import LinearSystemSolveRequest, PolynomialSolveRequest
from app.modules.calculator.service import CalculatorService

FIXTURE_PATH = (
    Path(__file__).resolve().parents[4] / "contracts/fixtures/calculator_conformance.json"
)


@pytest.fixture(scope="module")
def fixture() -> dict[str, Any]:
    return json.loads(FIXTURE_PATH.read_text(encoding="utf-8"))


def test_polynomial_solver_matches_cross_engine_fixtures(fixture: dict[str, Any]) -> None:
    service = CalculatorService()
    for test_case in fixture["polynomials"]:
        result = service.solve_polynomial(
            PolynomialSolveRequest(
                coefficients=[str(value) for value in test_case["coefficients"]],
                variable="x",
            )
        )

        assert [value.real for value in result.solutions] == pytest.approx(test_case["real_roots"])
        assert [value.imaginary for value in result.solutions] == pytest.approx(
            [0] * len(test_case["real_roots"])
        )


def test_linear_solver_matches_cross_engine_fixtures(fixture: dict[str, Any]) -> None:
    service = CalculatorService()
    for test_case in fixture["linear_systems"]:
        size = len(test_case["constants"])
        result = service.solve_linear_system(
            LinearSystemSolveRequest(
                coefficients=[[str(value) for value in row] for row in test_case["coefficients"]],
                constants=[str(value) for value in test_case["constants"]],
                variables=[f"x{index + 1}" for index in range(size)],
            )
        )

        assert [item.value.real for item in result.solutions] == pytest.approx(
            test_case["solution"]
        )
