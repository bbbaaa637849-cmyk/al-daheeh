from typing import Annotated

from fastapi import APIRouter, Depends

from app.api.dependencies import get_calculator_service, get_current_principal
from app.modules.auth.entities import Principal
from app.modules.calculator.schemas import (
    LinearSystemSolveRequest,
    LinearSystemSolveResponse,
    PolynomialSolveRequest,
    PolynomialSolveResponse,
)
from app.modules.calculator.service import CalculatorService

router = APIRouter(prefix="/calculator", tags=["calculator"])


@router.post("/polynomials/solve", response_model=PolynomialSolveResponse)
def solve_polynomial(
    body: PolynomialSolveRequest,
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CalculatorService, Depends(get_calculator_service)],
) -> PolynomialSolveResponse:
    return service.solve_polynomial(body)


@router.post("/linear-systems/solve", response_model=LinearSystemSolveResponse)
def solve_linear_system(
    body: LinearSystemSolveRequest,
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CalculatorService, Depends(get_calculator_service)],
) -> LinearSystemSolveResponse:
    return service.solve_linear_system(body)
