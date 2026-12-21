from __future__ import annotations

import re
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

_RATIONAL_PATTERN = re.compile(r"-?(?:0|[1-9][0-9]*)(?:/[1-9][0-9]*)?")
_VARIABLE_PATTERN = re.compile(r"[A-Za-z][A-Za-z0-9_]{0,15}")


def _rational(value: str) -> str:
    cleaned = value.strip()
    if len(cleaned) > 80 or _RATIONAL_PATTERN.fullmatch(cleaned) is None:
        raise ValueError("Use an integer or fraction such as -3/4.")
    return cleaned


class SymbolicValue(BaseModel):
    model_config = ConfigDict(extra="forbid")

    exact: str
    real: float
    imaginary: float


class PolynomialSolveRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    coefficients: Annotated[list[str], Field(min_length=2, max_length=6)]
    variable: str = "x"

    @field_validator("coefficients")
    @classmethod
    def validate_coefficients(cls, values: list[str]) -> list[str]:
        return [_rational(value) for value in values]

    @field_validator("variable")
    @classmethod
    def validate_variable(cls, value: str) -> str:
        cleaned = value.strip()
        if _VARIABLE_PATTERN.fullmatch(cleaned) is None:
            raise ValueError("Use a short Latin variable name.")
        return cleaned


class PolynomialSolveResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    variable: str
    degree: int
    solutions: list[SymbolicValue]


class LinearSystemSolveRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    coefficients: Annotated[list[list[str]], Field(min_length=1, max_length=6)]
    constants: Annotated[list[str], Field(min_length=1, max_length=6)]
    variables: Annotated[list[str], Field(min_length=1, max_length=6)]

    @field_validator("coefficients")
    @classmethod
    def validate_matrix(cls, rows: list[list[str]]) -> list[list[str]]:
        return [[_rational(value) for value in row] for row in rows]

    @field_validator("constants")
    @classmethod
    def validate_constants(cls, values: list[str]) -> list[str]:
        return [_rational(value) for value in values]

    @field_validator("variables")
    @classmethod
    def validate_variables(cls, values: list[str]) -> list[str]:
        cleaned = [value.strip() for value in values]
        if len(set(cleaned)) != len(cleaned) or any(
            _VARIABLE_PATTERN.fullmatch(value) is None for value in cleaned
        ):
            raise ValueError("Variables must be unique short Latin names.")
        return cleaned

    @model_validator(mode="after")
    def validate_dimensions(self) -> LinearSystemSolveRequest:
        size = len(self.coefficients)
        if (
            len(self.constants) != size
            or len(self.variables) != size
            or any(len(row) != size for row in self.coefficients)
        ):
            raise ValueError("The coefficient matrix must be square and match all vectors.")
        return self


class NamedSymbolicValue(BaseModel):
    model_config = ConfigDict(extra="forbid")

    variable: str
    value: SymbolicValue


class LinearSystemSolveResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    solutions: list[NamedSymbolicValue]
