"""POST /v1/advice: consejos generales por reglas, sin cuenta y sin enviar nada a terceros.

Para recomendaciones personalizadas con Gemini, usar POST /v1/perfiles/{id}/recomendaciones,
que exige cuenta y consentimiento.
"""

from fastapi import APIRouter

from app.schemas.advice import AdviceOut, AdviceRequest
from app.services.advisor import build_advice

router = APIRouter(prefix="/v1", tags=["consejos"])


# Qué hace: genera consejos generales a partir de factores, usando solo reglas locales.
# Devuelve: un AdviceOut con fuente "reglas", los consejos y el aviso combinado.
@router.post("/advice", response_model=AdviceOut)
def advice(request: AdviceRequest) -> AdviceOut:
    return build_advice(request, api_key=None)
