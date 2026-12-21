from __future__ import annotations

from typing import Any, cast

from sympy import (
    EmptySet,
    Matrix,
    Poly,
    Rational,
    Symbol,
    linsolve,
    sstr,
)

from app.core.errors import InvalidRequestError
from app.modules.calculator.schemas import (
    LinearSystemSolveRequest,
    LinearSystemSolveResponse,
    NamedSymbolicValue,
    PolynomialSolveRequest,
    PolynomialSolveResponse,
    SymbolicValue,
)


class CalculatorService:
    def solve_polynomial(self, body: PolynomialSolveRequest) -> PolynomialSolveResponse:
        coefficients = [_exact(value) for value in body.coefficients]
        if coefficients[0] == 0:
            raise InvalidRequestError(
                code="invalid_polynomial",
                detail="The leading polynomial coefficient cannot be zero.",
            )
        variable = Symbol(body.variable)
        polynomial = Poly.from_list(coefficients, gens=variable)
        try:
            roots = polynomial.all_roots(radicals=True)
        except (NotImplementedError, ValueError) as error:
            raise InvalidRequestError(
                code="polynomial_not_supported",
                detail="The polynomial roots could not be represented safely.",
            ) from error
        return PolynomialSolveResponse(
            variable=body.variable,
            degree=int(polynomial.degree()),
            solutions=[_symbolic_value(root) for root in roots],
        )

    def solve_linear_system(self, body: LinearSystemSolveRequest) -> LinearSystemSolveResponse:
        coefficients = Matrix([[_exact(value) for value in row] for row in body.coefficients])
        constants = Matrix([_exact(value) for value in body.constants])
        variables = tuple(Symbol(name) for name in body.variables)
        solution_set = linsolve((coefficients, constants), variables)
        if solution_set == EmptySet:
            raise InvalidRequestError(
                code="equation_has_no_solution",
                detail="The linear system has no solution.",
            )
        solutions = list(solution_set)
        if len(solutions) != 1 or any(value.free_symbols for value in solutions[0]):
            raise InvalidRequestError(
                code="equation_not_unique",
                detail="The linear system does not have one unique solution.",
            )
        return LinearSystemSolveResponse(
            solutions=[
                NamedSymbolicValue(variable=name, value=_symbolic_value(value))
                for name, value in zip(body.variables, solutions[0], strict=True)
            ]
        )


def _exact(value: str) -> Any:
    numerator, separator, denominator = value.partition("/")
    return Rational(int(numerator), int(denominator) if separator else 1)


def _symbolic_value(value: Any) -> SymbolicValue:
    evaluated = value.evalf(16)
    real = cast(Any, evaluated.as_real_imag()[0])
    imaginary = cast(Any, evaluated.as_real_imag()[1])
    try:
        real_value = float(real)
        imaginary_value = float(imaginary)
    except (TypeError, ValueError) as error:
        raise InvalidRequestError(
            code="symbolic_result_not_numeric",
            detail="The symbolic result could not be approximated as a finite number.",
        ) from error
    return SymbolicValue(
        exact=str(sstr(value)),
        real=real_value,
        imaginary=imaginary_value,
    )
