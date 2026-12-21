from __future__ import annotations

import httpx


async def _student_headers(client: httpx.AsyncClient) -> dict[str, str]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": "calculator.student@example.com",
            "display_name": "Calculator Student",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "en",
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    token = response.json()["tokens"]["access_token"]
    return {"Authorization": f"Bearer {token}"}


async def test_calculator_endpoints_require_authentication(
    client: httpx.AsyncClient,
) -> None:
    response = await client.post(
        "/api/v1/calculator/polynomials/solve",
        json={"coefficients": ["1", "-5", "6"], "variable": "x"},
    )

    assert response.status_code == 401
    assert response.json()["code"] == "unauthorized"


async def test_solves_polynomials_with_exact_and_numeric_results(
    client: httpx.AsyncClient,
) -> None:
    headers = await _student_headers(client)

    quadratic = await client.post(
        "/api/v1/calculator/polynomials/solve",
        headers=headers,
        json={"coefficients": ["1", "-5", "6"], "variable": "x"},
    )
    complex_roots = await client.post(
        "/api/v1/calculator/polynomials/solve",
        headers=headers,
        json={"coefficients": ["1", "0", "1"], "variable": "z"},
    )

    assert quadratic.status_code == 200, quadratic.text
    assert quadratic.json() == {
        "variable": "x",
        "degree": 2,
        "solutions": [
            {"exact": "2", "real": 2.0, "imaginary": 0.0},
            {"exact": "3", "real": 3.0, "imaginary": 0.0},
        ],
    }
    assert complex_roots.status_code == 200, complex_roots.text
    roots = complex_roots.json()["solutions"]
    assert {root["exact"] for root in roots} == {"-I", "I"}
    assert sorted(root["imaginary"] for root in roots) == [-1.0, 1.0]


async def test_rejects_invalid_polynomial_payloads(client: httpx.AsyncClient) -> None:
    headers = await _student_headers(client)

    leading_zero = await client.post(
        "/api/v1/calculator/polynomials/solve",
        headers=headers,
        json={"coefficients": ["0", "1"], "variable": "x"},
    )
    expression_injection = await client.post(
        "/api/v1/calculator/polynomials/solve",
        headers=headers,
        json={"coefficients": ["1", "__import__('os')"], "variable": "x"},
    )
    arbitrary_expression = await client.post(
        "/api/v1/calculator/polynomials/solve",
        headers=headers,
        json={"coefficients": ["1", "2"], "expression": "open('secret')"},
    )

    assert leading_zero.status_code == 422
    assert leading_zero.json()["code"] == "invalid_polynomial"
    assert expression_injection.status_code == 422
    assert expression_injection.json()["code"] == "validation_error"
    assert arbitrary_expression.status_code == 422
    assert arbitrary_expression.json()["code"] == "validation_error"


async def test_solves_a_unique_exact_linear_system(client: httpx.AsyncClient) -> None:
    headers = await _student_headers(client)

    response = await client.post(
        "/api/v1/calculator/linear-systems/solve",
        headers=headers,
        json={
            "coefficients": [["2", "1"], ["1", "-1"]],
            "constants": ["5", "1"],
            "variables": ["x", "y"],
        },
    )

    assert response.status_code == 200, response.text
    assert response.json() == {
        "solutions": [
            {
                "variable": "x",
                "value": {"exact": "2", "real": 2.0, "imaginary": 0.0},
            },
            {
                "variable": "y",
                "value": {"exact": "1", "real": 1.0, "imaginary": 0.0},
            },
        ]
    }


async def test_distinguishes_non_unique_and_inconsistent_systems(
    client: httpx.AsyncClient,
) -> None:
    headers = await _student_headers(client)
    base = {
        "coefficients": [["1", "1"], ["2", "2"]],
        "variables": ["x", "y"],
    }

    non_unique = await client.post(
        "/api/v1/calculator/linear-systems/solve",
        headers=headers,
        json={**base, "constants": ["2", "4"]},
    )
    inconsistent = await client.post(
        "/api/v1/calculator/linear-systems/solve",
        headers=headers,
        json={**base, "constants": ["2", "5"]},
    )
    invalid_dimensions = await client.post(
        "/api/v1/calculator/linear-systems/solve",
        headers=headers,
        json={
            "coefficients": [["1", "2"]],
            "constants": ["3"],
            "variables": ["x"],
        },
    )

    assert non_unique.status_code == 422
    assert non_unique.json()["code"] == "equation_not_unique"
    assert inconsistent.status_code == 422
    assert inconsistent.json()["code"] == "equation_has_no_solution"
    assert invalid_dimensions.status_code == 422
    assert invalid_dimensions.json()["code"] == "validation_error"
